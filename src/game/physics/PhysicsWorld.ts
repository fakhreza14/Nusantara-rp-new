import RAPIER from '@dimforge/rapier3d-compat';
import type { StaticColliderBox } from '../types.ts';

export interface RayHitResult {
  distance: number;
  pointY: number;
  normalX: number;
  normalY: number;
  normalZ: number;
}

/**
 * Deterministic Rapier3D WASM physics world managing static city colliders,
 * Kinematic Character Controller (with crouch capsule resize & step-up),
 * and ground/suspension raycasts for IK foot placement and 4-wheel vehicles.
 */
export class PhysicsWorld {
  private world!: RAPIER.World;
  private charBody!: RAPIER.RigidBody;
  private charCollider!: RAPIER.Collider;
  private charController!: RAPIER.KinematicCharacterController;
  private ready = false;

  // Standing vs crouching capsule half-height & radius
  private readonly standRadius = 0.32;
  private readonly standHalfHeight = 0.56; // Total = 0.56*2 + 0.32*2 = 1.76m
  private readonly crouchHalfHeight = 0.28; // Total = 1.20m
  private isCurrentlyCrouched = false;

  async init(colliders: StaticColliderBox[], spawnX: number, spawnY: number, spawnZ: number): Promise<void> {
    this.isCurrentlyCrouched = false;
    await RAPIER.init();
    this.world = new RAPIER.World({ x: 0, y: -9.81, z: 0 });

    // Ground slab covering the entire 10,000m x 10,000m Nusantara world (Kota Besar, Hutan, Gurun)
    const groundBody = this.world.createRigidBody(RAPIER.RigidBodyDesc.fixed());
    const groundDesc = RAPIER.ColliderDesc.cuboid(5050, 0.5, 5050).setTranslation(0, -0.5, 0);
    this.world.createCollider(groundDesc, groundBody);

    // Static building/curb/furniture colliders
    for (const box of colliders) {
      const desc = RAPIER.ColliderDesc.cuboid(box.hx, box.hy, box.hz).setTranslation(box.x, box.y, box.z);
      if (box.rotY) {
        const q = {
          x: 0,
          y: Math.sin(box.rotY * 0.5),
          z: 0,
          w: Math.cos(box.rotY * 0.5),
        };
        desc.setRotation(q);
      }
      this.world.createCollider(desc, groundBody);
    }

    // Player Kinematic Position-Based Character
    const charHalfCenterY = this.standHalfHeight + this.standRadius;
    this.charBody = this.world.createRigidBody(
      RAPIER.RigidBodyDesc.kinematicPositionBased().setTranslation(
        spawnX,
        spawnY + charHalfCenterY,
        spawnZ,
      ),
    );
    this.charCollider = this.world.createCollider(
      RAPIER.ColliderDesc.capsule(this.standHalfHeight, this.standRadius),
      this.charBody,
    );

    this.charController = this.world.createCharacterController(0.04);
    this.charController.enableAutostep(0.32, 0.25, true);
    this.charController.enableSnapToGround(0.35);
    this.charController.setMaxSlopeClimbAngle((42 * Math.PI) / 180);
    this.charController.setMinSlopeSlideAngle((48 * Math.PI) / 180);

    this.ready = true;
  }

  isReady(): boolean {
    return this.ready;
  }

  setCrouch(crouched: boolean): boolean {
    if (!this.ready || this.isCurrentlyCrouched === crouched) return this.isCurrentlyCrouched;
    const pos = this.charBody.translation();
    if (!crouched) {
      // Check headroom clearance before standing up so head never clips through low ceilings
      const neededDelta = (this.standHalfHeight - this.crouchHalfHeight) * 2;
      const topOfCrouch = pos.y + this.crouchHalfHeight + this.standRadius;
      const ray = new RAPIER.Ray({ x: pos.x, y: topOfCrouch + 0.02, z: pos.z }, { x: 0, y: 1, z: 0 });
      const hit = this.world.castRay(ray, neededDelta + 0.06, true, undefined, undefined, this.charCollider);
      if (hit !== null) return true;
    }
    this.isCurrentlyCrouched = crouched;
    const targetHalf = crouched ? this.crouchHalfHeight : this.standHalfHeight;
    this.charCollider.setHalfHeight(targetHalf);
    const deltaY = crouched
      ? -(this.standHalfHeight - this.crouchHalfHeight)
      : this.standHalfHeight - this.crouchHalfHeight;
    const nextY = Math.max(targetHalf + this.standRadius, pos.y + deltaY);
    this.charBody.setTranslation({ x: pos.x, y: nextY, z: pos.z }, true);
    this.charBody.setNextKinematicTranslation({ x: pos.x, y: nextY, z: pos.z });
    return this.isCurrentlyCrouched;
  }

  teleportCharacter(feetX: number, feetY: number, feetZ: number): void {
    if (!this.ready) return;
    const half = this.isCurrentlyCrouched ? this.crouchHalfHeight : this.standHalfHeight;
    const cy = feetY + half + this.standRadius;
    this.charBody.setTranslation({ x: feetX, y: cy, z: feetZ }, true);
    this.charBody.setNextKinematicTranslation({ x: feetX, y: cy, z: feetZ });
  }

  moveCharacter(dx: number, dy: number, dz: number): {
    feetX: number;
    feetY: number;
    feetZ: number;
    grounded: boolean;
  } {
    if (!this.ready) {
      return { feetX: 0, feetY: 0, feetZ: 0, grounded: true };
    }
    this.charController.computeColliderMovement(this.charCollider, { x: dx, y: dy, z: dz });
    const corrected = this.charController.computedMovement();
    const grounded = this.charController.computedGrounded();
    const pos = this.charBody.translation();
    const half = this.isCurrentlyCrouched ? this.crouchHalfHeight : this.standHalfHeight;
    const minCenterY = half + this.standRadius;
    const next = {
      x: Math.max(-4880, Math.min(4880, pos.x + corrected.x)),
      y: Math.max(minCenterY, pos.y + corrected.y),
      z: Math.max(-4880, Math.min(4880, pos.z + corrected.z)),
    };
    this.charBody.setNextKinematicTranslation(next);
    this.world.step();

    return {
      feetX: next.x,
      feetY: Math.max(0, next.y - minCenterY),
      feetZ: next.z,
      grounded,
    };
  }

  /** Downward world raycast ignoring the player capsule (used by Foot IK & Vehicle Suspension). */
  raycastDown(x: number, y: number, z: number, maxDist = 3.5): RayHitResult | null {
    if (!this.ready) return null;
    const ray = new RAPIER.Ray({ x, y, z }, { x: 0, y: -1, z: 0 });
    const hit = this.world.castRayAndGetNormal(
      ray,
      maxDist,
      true,
      undefined,
      undefined,
      this.charCollider,
    );
    if (!hit) return null;
    const d = hit.timeOfImpact;
    return {
      distance: d,
      pointY: y - d,
      normalX: hit.normal.x,
      normalY: hit.normal.y,
      normalZ: hit.normal.z,
    };
  }

  /** Simple horizontal wall raycast for camera collision pull-in & obstacle checks. */
  raycastSegment(
    ox: number,
    oy: number,
    oz: number,
    dx: number,
    dy: number,
    dz: number,
    maxDist: number,
  ): number | null {
    if (!this.ready) return null;
    const len = Math.hypot(dx, dy, dz);
    if (len < 0.0001) return null;
    const ray = new RAPIER.Ray(
      { x: ox, y: oy, z: oz },
      { x: dx / len, y: dy / len, z: dz / len },
    );
    const hit = this.world.castRay(ray, maxDist, true, undefined, undefined, this.charCollider);
    return hit ? hit.timeOfImpact : null;
  }

  stepOnly(): void {
    if (this.ready) this.world.step();
  }

  dispose(): void {
    if (this.ready && this.world) {
      try {
        this.world.free();
      } catch {
        // ignore double-free
      }
    }
    this.ready = false;
  }
}
