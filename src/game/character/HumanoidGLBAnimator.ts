import * as THREE from 'three';

type BoneKey =
  | 'hips'
  | 'spine'
  | 'spine1'
  | 'spine2'
  | 'neck'
  | 'head'
  | 'leftArm'
  | 'leftForeArm'
  | 'leftHand'
  | 'rightArm'
  | 'rightForeArm'
  | 'rightHand'
  | 'leftUpLeg'
  | 'leftLeg'
  | 'leftFoot'
  | 'rightUpLeg'
  | 'rightLeg'
  | 'rightFoot';

export interface HumanoidPose {
  hipDeltaY: number;
  spineX: number;
  spineY: number;
  spineZ: number;
  headX: number;
  headY: number;
  lArmX: number;
  lArmZ: number;
  rArmX: number;
  rArmZ: number;
  lElbowX: number;
  rElbowX: number;
  lHandZ?: number;
  rHandZ?: number;
  lHipX: number;
  lHipZ: number;
  rHipX: number;
  rHipZ: number;
  lKneeX: number;
  rKneeX: number;
  lFootX: number;
  rFootX: number;
}

interface BoneRecord {
  bone: THREE.Object3D;
  restLocalQuat: THREE.Quaternion;
  restRootQuat: THREE.Quaternion;
}

const BONE_PATTERNS: [BoneKey, RegExp][] = [
  ['hips', /(?:^|[:_])hips(?:_\d+)?$/i],
  ['spine', /(?:^|[:_])spine(?:_\d+)?$/i],
  ['spine1', /(?:^|[:_])spine1(?:_\d+)?$/i],
  ['spine2', /(?:^|[:_])spine2(?:_\d+)?$/i],
  ['neck', /(?:^|[:_])neck(?:_\d+)?$/i],
  ['head', /(?:^|[:_])head(?:_\d+)?$/i],
  ['leftArm', /(?:^|[:_])left(?:upper)?arm(?:_\d+)?$/i],
  ['leftForeArm', /(?:^|[:_])leftforearm(?:_\d+)?$/i],
  ['leftHand', /(?:^|[:_])lefthand(?:_\d+)?$/i],
  ['rightArm', /(?:^|[:_])right(?:upper)?arm(?:_\d+)?$/i],
  ['rightForeArm', /(?:^|[:_])rightforearm(?:_\d+)?$/i],
  ['rightHand', /(?:^|[:_])righthand(?:_\d+)?$/i],
  ['leftUpLeg', /(?:^|[:_])leftupleg(?:_\d+)?$/i],
  ['leftLeg', /(?:^|[:_])leftleg(?:_\d+)?$/i],
  ['leftFoot', /(?:^|[:_])leftfoot(?:_\d+)?$/i],
  ['rightUpLeg', /(?:^|[:_])rightupleg(?:_\d+)?$/i],
  ['rightLeg', /(?:^|[:_])rightleg(?:_\d+)?$/i],
  ['rightFoot', /(?:^|[:_])rightfoot(?:_\d+)?$/i],
];

const FALLBACK_PATTERNS: Partial<Record<BoneKey, RegExp>> = {
  spine: /spine/i,
  head: /head(?!top)/i,
  leftArm: /l_?upper_?arm|upper_?arm[._]l/i,
  leftForeArm: /l_?fore_?arm|lower_?arm[._]l/i,
  leftHand: /l_?hand|hand[._]l/i,
  rightArm: /r_?upper_?arm|upper_?arm[._]r/i,
  rightForeArm: /r_?fore_?arm|lower_?arm[._]r/i,
  rightHand: /r_?hand|hand[._]r/i,
  leftUpLeg: /l_?thigh|thigh[._]l|leftupperleg/i,
  leftLeg: /l_?shin|l_?calf|shin[._]l|leftlowerleg/i,
  leftFoot: /l_?foot|foot[._]l/i,
  rightUpLeg: /r_?thigh|thigh[._]r|rightupperleg/i,
  rightLeg: /r_?shin|r_?calf|shin[._]r|rightlowerleg/i,
  rightFoot: /r_?foot|foot[._]r/i,
};

/**
 * Procedural humanoid bone animator for rigged GLB characters without embedded clips
 * (Ready Player Me, Sketchfab FBX-to-GLB, Mixamo, Blender, VRoid).
 *
 * Works in pure character-root space so Sketchfab Armature scale:100 and -90° X
 * rotations never twist arms backward or bend knees sideways.
 */
export class HumanoidGLBAnimator {
  public readonly isValid: boolean;
  private readonly root: THREE.Group;
  private readonly bones = new Map<BoneKey, BoneRecord>();
  private readonly hipsRestLocalPos = new THREE.Vector3();
  private readonly hipsUpInParent = new THREE.Vector3(0, 1, 0);
  private readonly leftArmDropZ: number;
  private readonly rightArmDropZ: number;
  private idlePhase = Math.random() * Math.PI * 2;

  // Reusable scratch objects (zero per-frame GC allocations)
  private readonly tmpEuler = new THREE.Euler(0, 0, 0, 'XYZ');
  private readonly tmpDelta = new THREE.Quaternion();
  private readonly tmpDesired = new THREE.Quaternion();
  private readonly tmpParent = new THREE.Quaternion();
  private readonly tmpLocal = new THREE.Quaternion();
  private readonly tmpRootQuat = new THREE.Quaternion();
  private readonly tmpBoneWorldQuat = new THREE.Quaternion();
  private readonly tmpNodePosA = new THREE.Vector3();
  private readonly tmpNodePosB = new THREE.Vector3();

  // Smoothed pose state to avoid snapping
  private readonly cur: HumanoidPose = {
    hipDeltaY: 0,
    spineX: 0,
    spineY: 0,
    spineZ: 0,
    headX: 0,
    headY: 0,
    lArmX: 0,
    lArmZ: 0,
    rArmX: 0,
    rArmZ: 0,
    lElbowX: -0.15,
    rElbowX: -0.15,
    lHandZ: 0,
    rHandZ: 0,
    lHipX: 0,
    lHipZ: 0,
    rHipX: 0,
    rHipZ: 0,
    lKneeX: 0.04,
    rKneeX: 0.04,
    lFootX: 0,
    rFootX: 0,
  };

  constructor(glbRoot: THREE.Group) {
    this.root = glbRoot;
    this.root.updateMatrixWorld(true);
    this.prepareMeshesAndMaterials(this.root);

    const rootQuatInv = this.root.getWorldQuaternion(this.tmpRootQuat).clone().invert();
    const candidates: THREE.Object3D[] = [];
    this.root.traverse((obj) => {
      if ((obj as THREE.Bone).isBone) candidates.push(obj);
    });
    if (candidates.length === 0) {
      this.root.traverse((obj) => {
        if (obj.name) candidates.push(obj);
      });
    }

    for (const [key, rx] of BONE_PATTERNS) {
      const found = candidates.find((c) => rx.test(c.name || ''));
      if (found) {
        this.bones.set(key, {
          bone: found,
          restLocalQuat: found.quaternion.clone(),
          restRootQuat: rootQuatInv.clone().multiply(found.getWorldQuaternion(this.tmpBoneWorldQuat)),
        });
      }
    }
    for (const key of Object.keys(FALLBACK_PATTERNS) as BoneKey[]) {
      if (this.bones.has(key)) continue;
      const rx = FALLBACK_PATTERNS[key];
      if (!rx) continue;
      const found = candidates.find((c) => rx.test(c.name || ''));
      if (found) {
        this.bones.set(key, {
          bone: found,
          restLocalQuat: found.quaternion.clone(),
          restRootQuat: rootQuatInv.clone().multiply(found.getWorldQuaternion(this.tmpBoneWorldQuat)),
        });
      }
    }

    const hipsRec = this.bones.get('hips');
    if (hipsRec) {
      this.hipsRestLocalPos.copy(hipsRec.bone.position);
      if (hipsRec.bone.parent) {
        // Compute exact vector representing +1m along character root +Y inside hips.parent local space
        const rootWorldUp = new THREE.Vector3(0, 1, 0).applyQuaternion(
          this.root.getWorldQuaternion(this.tmpRootQuat),
        );
        const parentInv = hipsRec.bone.parent.matrixWorld.clone().invert();
        const worldOrigin = new THREE.Vector3().setFromMatrixPosition(hipsRec.bone.parent.matrixWorld);
        const localO = worldOrigin.clone().applyMatrix4(parentInv);
        const localUp = worldOrigin.clone().add(rootWorldUp).applyMatrix4(parentInv);
        this.hipsUpInParent.subVectors(localUp, localO);
      }
    }

    // Auto-detect T-pose vs A-pose arm rest angle so arms lower cleanly next to the torso
    this.leftArmDropZ = this.computeArmDropAngle('leftArm', 'leftForeArm', -1);
    this.rightArmDropZ = this.computeArmDropAngle('rightArm', 'rightForeArm', 1);

    this.isValid =
      this.bones.has('leftArm') ||
      this.bones.has('rightArm') ||
      this.bones.has('leftUpLeg') ||
      this.bones.has('spine');

    if (this.isValid) {
      this.applyPose(this.cur, 1);
    }
  }

  private prepareMeshesAndMaterials(root: THREE.Group): void {
    root.traverse((obj) => {
      if (!(obj as THREE.Mesh).isMesh) return;
      const mesh = obj as THREE.Mesh;
      mesh.castShadow = true;
      mesh.receiveShadow = true;
      // Prevent SkinnedMesh vanishing at edge camera angles or shadow cascades
      if ((mesh as THREE.SkinnedMesh).isSkinnedMesh) {
        mesh.frustumCulled = false;
      }
      const mats = Array.isArray(mesh.material) ? mesh.material : [mesh.material];
      for (const m of mats) {
        const std = m as THREE.MeshStandardMaterial;
        if (!std || !std.isMeshStandardMaterial) continue;
        // Soften overly flat chalky roughness (e.g. Ready Player Me default 0.96)
        if (!std.roughnessMap && std.roughness > 0.88) {
          std.roughness = 0.74;
        }
        std.envMapIntensity = 0.65;
        const mName = (std.name || '').toLowerCase();
        if (!/(light|led|neon|screen|display|emissive|eye)/i.test(mName) && std.emissiveIntensity > 0) {
          std.emissiveIntensity = 0;
        }
        std.needsUpdate = true;
      }
    });
  }

  private computeArmDropAngle(
    armKey: BoneKey,
    foreKey: BoneKey,
    dropSign: -1 | 1,
  ): number {
    const arm = this.bones.get(armKey)?.bone;
    const fore = this.bones.get(foreKey)?.bone;
    if (!arm || !fore) return dropSign * 1.28;

    const rootQuatInv = this.root.getWorldQuaternion(this.tmpRootQuat).clone().invert();
    arm.getWorldPosition(this.tmpNodePosA);
    fore.getWorldPosition(this.tmpNodePosB);
    const dir = this.tmpNodePosB.sub(this.tmpNodePosA).applyQuaternion(rootQuatInv);
    if (dir.lengthSq() < 1e-6) return dropSign * 1.28;
    dir.normalize();

    // Angle between arm direction and straight down (0, -1, 0)
    const angleFromDown = Math.acos(THREE.MathUtils.clamp(-dir.y, -1, 1));
    // Leave a comfortable ~12° (0.21 rad) clearance from torso/hips
    const needed = Math.max(0, angleFromDown - 0.21);
    return dropSign * Math.min(1.42, needed);
  }

  private getCurrentRootQuat(node: THREE.Object3D | null): THREE.Quaternion {
    const q = this.tmpParent.identity();
    if (!node || node === this.root) return q;
    const chain: THREE.Object3D[] = [];
    let cur: THREE.Object3D | null = node;
    while (cur && cur !== this.root) {
      chain.push(cur);
      cur = cur.parent;
    }
    for (let i = chain.length - 1; i >= 0; i--) {
      q.multiply(chain[i].quaternion);
    }
    return q;
  }

  private applyRootDelta(key: BoneKey, delta: THREE.Quaternion): void {
    const rec = this.bones.get(key);
    if (!rec) return;
    this.tmpDesired.multiplyQuaternions(delta, rec.restRootQuat);
    const parentRoot = this.getCurrentRootQuat(rec.bone.parent);
    this.tmpLocal.copy(parentRoot).invert().multiply(this.tmpDesired);
    rec.bone.quaternion.copy(this.tmpLocal);
  }

  /** Lightweight breathing idle loop for static admin-placed NPC characters. */
  public applyIdle(dt: number): void {
    if (!this.isValid) return;
    this.idlePhase += dt * 1.9;
    const breath = Math.sin(this.idlePhase);
    this.applyPose(
      {
        hipDeltaY: breath * 0.006,
        spineX: 0.02 + breath * 0.014,
        spineY: Math.sin(this.idlePhase * 0.45) * 0.025,
        spineZ: Math.sin(this.idlePhase * 0.5) * 0.015,
        headX: breath * 0.012,
        headY: Math.sin(this.idlePhase * 0.35) * 0.06,
        lArmX: 0.04,
        lArmZ: 0.04 + breath * 0.012,
        rArmX: 0.04,
        rArmZ: -0.04 - breath * 0.012,
        lElbowX: -0.18,
        rElbowX: -0.18,
        lHipX: 0,
        lHipZ: 0,
        rHipX: 0,
        rHipZ: 0,
        lKneeX: 0.03,
        rKneeX: 0.03,
        lFootX: 0,
        rFootX: 0,
      },
      Math.min(1, dt * 8),
    );
  }

  public applyPose(target: HumanoidPose, smoothAlpha: number): void {
    if (!this.isValid) return;
    const a = THREE.MathUtils.clamp(smoothAlpha, 0, 1);

    this.cur.hipDeltaY = THREE.MathUtils.lerp(this.cur.hipDeltaY, target.hipDeltaY, a);
    this.cur.spineX = THREE.MathUtils.lerp(this.cur.spineX, target.spineX, a);
    this.cur.spineY = THREE.MathUtils.lerp(this.cur.spineY, target.spineY, a);
    this.cur.spineZ = THREE.MathUtils.lerp(this.cur.spineZ, target.spineZ, a);
    this.cur.headX = THREE.MathUtils.lerp(this.cur.headX, target.headX, a);
    this.cur.headY = THREE.MathUtils.lerp(this.cur.headY, target.headY, a);
    this.cur.lArmX = THREE.MathUtils.lerp(this.cur.lArmX, target.lArmX, a);
    this.cur.lArmZ = THREE.MathUtils.lerp(this.cur.lArmZ, target.lArmZ, a);
    this.cur.rArmX = THREE.MathUtils.lerp(this.cur.rArmX, target.rArmX, a);
    this.cur.rArmZ = THREE.MathUtils.lerp(this.cur.rArmZ, target.rArmZ, a);
    this.cur.lElbowX = THREE.MathUtils.lerp(this.cur.lElbowX, target.lElbowX, a);
    this.cur.rElbowX = THREE.MathUtils.lerp(this.cur.rElbowX, target.rElbowX, a);
    this.cur.lHandZ = THREE.MathUtils.lerp(this.cur.lHandZ ?? 0, target.lHandZ ?? 0, a);
    this.cur.rHandZ = THREE.MathUtils.lerp(this.cur.rHandZ ?? 0, target.rHandZ ?? 0, a);
    this.cur.lHipX = THREE.MathUtils.lerp(this.cur.lHipX, target.lHipX, a);
    this.cur.lHipZ = THREE.MathUtils.lerp(this.cur.lHipZ, target.lHipZ, a);
    this.cur.rHipX = THREE.MathUtils.lerp(this.cur.rHipX, target.rHipX, a);
    this.cur.rHipZ = THREE.MathUtils.lerp(this.cur.rHipZ, target.rHipZ, a);
    this.cur.lKneeX = THREE.MathUtils.lerp(this.cur.lKneeX, target.lKneeX, a);
    this.cur.rKneeX = THREE.MathUtils.lerp(this.cur.rKneeX, target.rKneeX, a);
    this.cur.lFootX = THREE.MathUtils.lerp(this.cur.lFootX, target.lFootX, a);
    this.cur.rFootX = THREE.MathUtils.lerp(this.cur.rFootX, target.rFootX, a);

    // 1. Hips vertical translation (root-space Y meters -> hips parent local units)
    const hipsRec = this.bones.get('hips');
    if (hipsRec) {
      hipsRec.bone.position
        .copy(this.hipsRestLocalPos)
        .addScaledVector(this.hipsUpInParent, this.cur.hipDeltaY);
    }

    // 2. Spine chain (distribute lean & twist smoothly across Spine / Spine1 / Spine2)
    this.tmpDelta.setFromEuler(this.tmpEuler.set(this.cur.spineX * 0.45, this.cur.spineY * 0.45, this.cur.spineZ * 0.5));
    this.applyRootDelta('spine', this.tmpDelta);
    this.tmpDelta.setFromEuler(this.tmpEuler.set(this.cur.spineX * 0.8, this.cur.spineY * 0.8, this.cur.spineZ * 0.8));
    this.applyRootDelta('spine1', this.tmpDelta);
    this.tmpDelta.setFromEuler(this.tmpEuler.set(this.cur.spineX, this.cur.spineY, this.cur.spineZ));
    this.applyRootDelta('spine2', this.tmpDelta);

    // 3. Neck & Head look-at
    this.tmpDelta.setFromEuler(
      this.tmpEuler.set(this.cur.spineX * 0.5 + this.cur.headX * 0.35, this.cur.headY * 0.35, 0),
    );
    this.applyRootDelta('neck', this.tmpDelta);
    this.tmpDelta.setFromEuler(
      this.tmpEuler.set(this.cur.headX, this.cur.headY, 0),
    );
    this.applyRootDelta('head', this.tmpDelta);

    // 4. Arms: first lower from T/A-pose via Rz(drop), then swing in root X/Y/Z
    const lDrop = this.leftArmDropZ + this.cur.lArmZ;
    this.tmpDelta.setFromEuler(this.tmpEuler.set(this.cur.lArmX, 0, lDrop, 'XYZ'));
    this.applyRootDelta('leftArm', this.tmpDelta);
    this.tmpDelta.setFromEuler(this.tmpEuler.set(this.cur.lArmX + this.cur.lElbowX, 0, lDrop, 'XYZ'));
    this.applyRootDelta('leftForeArm', this.tmpDelta);
    this.tmpDelta.setFromEuler(
      this.tmpEuler.set(this.cur.lArmX + this.cur.lElbowX, 0, lDrop + (this.cur.lHandZ ?? 0), 'XYZ'),
    );
    this.applyRootDelta('leftHand', this.tmpDelta);

    const rDrop = this.rightArmDropZ + this.cur.rArmZ;
    this.tmpDelta.setFromEuler(this.tmpEuler.set(this.cur.rArmX, 0, rDrop, 'XYZ'));
    this.applyRootDelta('rightArm', this.tmpDelta);
    this.tmpDelta.setFromEuler(this.tmpEuler.set(this.cur.rArmX + this.cur.rElbowX, 0, rDrop, 'XYZ'));
    this.applyRootDelta('rightForeArm', this.tmpDelta);
    this.tmpDelta.setFromEuler(
      this.tmpEuler.set(this.cur.rArmX + this.cur.rElbowX, 0, rDrop + (this.cur.rHandZ ?? 0), 'XYZ'),
    );
    this.applyRootDelta('rightHand', this.tmpDelta);

    // 5. Legs: thighs swing forward (-X), knees bend back (+X), feet dorsiflex
    this.tmpDelta.setFromEuler(this.tmpEuler.set(this.cur.lHipX, 0, this.cur.lHipZ, 'XYZ'));
    this.applyRootDelta('leftUpLeg', this.tmpDelta);
    this.tmpDelta.setFromEuler(this.tmpEuler.set(this.cur.lHipX + this.cur.lKneeX, 0, this.cur.lHipZ, 'XYZ'));
    this.applyRootDelta('leftLeg', this.tmpDelta);
    this.tmpDelta.setFromEuler(
      this.tmpEuler.set(this.cur.lHipX + this.cur.lKneeX + this.cur.lFootX, 0, this.cur.lHipZ, 'XYZ'),
    );
    this.applyRootDelta('leftFoot', this.tmpDelta);

    this.tmpDelta.setFromEuler(this.tmpEuler.set(this.cur.rHipX, 0, this.cur.rHipZ, 'XYZ'));
    this.applyRootDelta('rightUpLeg', this.tmpDelta);
    this.tmpDelta.setFromEuler(this.tmpEuler.set(this.cur.rHipX + this.cur.rKneeX, 0, this.cur.rHipZ, 'XYZ'));
    this.applyRootDelta('rightLeg', this.tmpDelta);
    this.tmpDelta.setFromEuler(
      this.tmpEuler.set(this.cur.rHipX + this.cur.rKneeX + this.cur.rFootX, 0, this.cur.rHipZ, 'XYZ'),
    );
    this.applyRootDelta('rightFoot', this.tmpDelta);
  }
}
