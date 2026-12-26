import * as THREE from 'three';
import type { PBRTextureFactory } from '../assets/PBRTextureFactory.ts';
import type { PhysicsWorld } from '../physics/PhysicsWorld.ts';
import type { AnimStateName, OutfitId } from '../types.ts';
import { HumanoidGLBAnimator } from './HumanoidGLBAnimator.ts';

export type VehicleDoorAnimPhase =
  | 'reach'
  | 'pull'
  | 'enter'
  | 'close'
  | 'exit_push'
  | 'exit_step'
  | 'exit_close';

export interface CharacterAnimationInput {
  moveSpeedNorm: number; // 0 idle, 0.45 walk, 0.78 jog, 1.0+ sprint
  strafeX: number; // -1..1
  forwardZ: number; // -1..1
  yawRate: number; // rad/s
  isGrounded: boolean;
  isCrouching: boolean;
  isSeated: boolean;
  isDriving: boolean;
  isInteracting: boolean;
  isLowCoupe?: boolean;
  doorPhase?: VehicleDoorAnimPhase;
  doorProgress?: number; // 0..1 within current phase
  lookYaw: number;
  lookPitch: number;
  vy: number;
  steeringGrips?: { left: THREE.Vector3; right: THREE.Vector3 };
  combatAnim?: 'punch_jab' | 'punch_cross' | 'punch_hook' | 'stomp' | 'knockdown' | 'pistol_aim' | 'pistol_shoot';
  combatProgress?: number; // 0..1
}

/**
 * Proportional Humanoid Skeletal Character with:
 * - Sculpted anatomy, eyes, ears, jawline & layered alpha-tested hair-card ribbons (NO geometric blocks)
 * - Articulated 5-finger hands (thumb + 4 multi-segment fingers)
 * - PBR fabric-weave + fold normal maps with MeshPhysicalMaterial sheen
 * - Zero-reset modular outfit switching (civilian / police / nurse)
 * - Smooth 2D directional blend space, phase-synced gait, breathing additive layer,
 *   2-Bone Foot Grounding IK, and Hand-to-Steering-Wheel IK when driving.
 */
export class HumanoidCharacter {
  public root: THREE.Group;
  public hips: THREE.Group;
  public spine: THREE.Group;
  public chest: THREE.Group;
  public neck: THREE.Group;
  public head: THREE.Group;
  public leftEyeLid: THREE.Mesh;
  public rightEyeLid: THREE.Mesh;

  public leftShoulder: THREE.Group;
  public leftUpperArm: THREE.Group;
  public leftForearm: THREE.Group;
  public leftHand: THREE.Group;

  public rightShoulder: THREE.Group;
  public rightUpperArm: THREE.Group;
  public rightForearm: THREE.Group;
  public rightHand: THREE.Group;

  public leftUpperLeg: THREE.Group;
  public leftLowerLeg: THREE.Group;
  public leftFoot: THREE.Group;

  public rightUpperLeg: THREE.Group;
  public rightLowerLeg: THREE.Group;
  public rightFoot: THREE.Group;

  // Modular outfit layers
  private torsoMat: THREE.MeshPhysicalMaterial;
  private sleeveMat: THREE.MeshPhysicalMaterial;
  private pantsMat: THREE.MeshPhysicalMaterial;
  private shoeMat: THREE.MeshStandardMaterial;
  private policeExtras: THREE.Group;
  private nurseExtras: THREE.Group;
  private civilianExtras: THREE.Group;

  public currentOutfit: OutfitId = 'civilian';
  public animState: AnimStateName = 'idle';

  private gaitPhase = 0;
  private breathPhase = Math.random() * Math.PI * 2;
  private blinkTimer = 2 + Math.random() * 3;
  private landCompress = 0;
  private wasGrounded = true;
  private hipDropSmoothed = 0;
  private leanSmoothed = 0;
  private pistolGroup = new THREE.Group();
  private muzzlePoint = new THREE.Object3D();
  private muzzleFlashMesh!: THREE.Mesh;
  private muzzleFlashTimer = 0;
  private tex: PBRTextureFactory;
  private nameSprite?: THREE.Sprite;
  private customGlb?: THREE.Group;
  private customMixer?: THREE.AnimationMixer;
  private customAnimator?: HumanoidGLBAnimator;

  // Limb segment lengths (accurate 1.76m human ratios)
  private readonly hipBaseY = 0.96;
  private readonly upperLegLen = 0.44;
  private readonly lowerLegLen = 0.42;
  private readonly upperArmLen = 0.3;
  private readonly forearmLen = 0.27;

  constructor(tex: PBRTextureFactory, nameTag?: string) {
    this.tex = tex;
    this.root = new THREE.Group();

    const skinPbr = tex.getHumanSkin();
    const skinMat = new THREE.MeshPhysicalMaterial({
      map: skinPbr.map,
      normalMap: skinPbr.normalMap,
      normalScale: new THREE.Vector2(0.85, 0.85),
      roughnessMap: skinPbr.roughnessMap,
      aoMap: skinPbr.aoMap,
      aoMapIntensity: 0.45,
      roughness: 1.0,
      metalness: 0.0,
      sheen: 0.34,
      sheenRoughness: 0.62,
      sheenColor: new THREE.Color(0xffcbb0),
    });

    const civFab = tex.getFabric(0x273549, 34);
    this.torsoMat = new THREE.MeshPhysicalMaterial({
      map: civFab.map,
      normalMap: civFab.normalMap,
      roughnessMap: civFab.roughnessMap,
      roughness: 0.88,
      metalness: 0.0,
      sheen: 0.45,
      sheenRoughness: 0.72,
      sheenColor: new THREE.Color(0x94a3b8),
    });
    this.sleeveMat = this.torsoMat.clone();

    const jeanFab = tex.getFabric(0x1f2937, 40);
    this.pantsMat = new THREE.MeshPhysicalMaterial({
      map: jeanFab.map,
      normalMap: jeanFab.normalMap,
      roughnessMap: jeanFab.roughnessMap,
      roughness: 0.92,
      metalness: 0.0,
      sheen: 0.32,
      sheenRoughness: 0.8,
    });

    this.shoeMat = new THREE.MeshStandardMaterial({
      color: 0x1e2026,
      roughness: 0.52,
      metalness: 0.08,
    });

    // === HIPS / PELVIS ===
    this.hips = new THREE.Group();
    this.hips.position.y = this.hipBaseY;
    this.root.add(this.hips);

    const pelvis = new THREE.Mesh(new THREE.CapsuleGeometry(0.145, 0.12, 8, 16), this.pantsMat);
    pelvis.rotation.z = Math.PI * 0.5;
    pelvis.scale.set(1, 0.9, 0.78);
    pelvis.castShadow = true;
    this.hips.add(pelvis);

    // === SPINE & CHEST ===
    this.spine = new THREE.Group();
    this.spine.position.y = 0.09;
    this.hips.add(this.spine);

    const waist = new THREE.Mesh(new THREE.CylinderGeometry(0.14, 0.135, 0.22, 16), this.torsoMat);
    waist.scale.set(1.06, 1, 0.74);
    waist.position.y = 0.11;
    waist.castShadow = true;
    this.spine.add(waist);

    this.chest = new THREE.Group();
    this.chest.position.y = 0.22;
    this.spine.add(this.chest);

    const ribcage = new THREE.Mesh(new THREE.CylinderGeometry(0.185, 0.142, 0.3, 18), this.torsoMat);
    ribcage.scale.set(1.08, 1, 0.72);
    ribcage.position.y = 0.14;
    ribcage.castShadow = true;
    this.chest.add(ribcage);

    // Rounded collarbone/shoulder bridge
    const traps = new THREE.Mesh(new THREE.CapsuleGeometry(0.085, 0.28, 8, 14), this.torsoMat);
    traps.rotation.z = Math.PI * 0.5;
    traps.position.set(0, 0.28, 0);
    traps.scale.set(1, 0.95, 0.85);
    traps.castShadow = true;
    this.chest.add(traps);

    // Modular Outfit Accessory Groups
    this.policeExtras = this.buildPoliceExtras();
    this.nurseExtras = this.buildNurseExtras();
    this.civilianExtras = this.buildCivilianExtras();
    this.chest.add(this.policeExtras, this.nurseExtras, this.civilianExtras);

    // === NECK & SCULPTED HEAD ===
    this.neck = new THREE.Group();
    this.neck.position.y = 0.31;
    this.chest.add(this.neck);

    const neckMesh = new THREE.Mesh(new THREE.CylinderGeometry(0.056, 0.068, 0.11, 14), skinMat);
    neckMesh.position.y = 0.05;
    neckMesh.castShadow = true;
    this.neck.add(neckMesh);

    this.head = new THREE.Group();
    this.head.position.y = 0.11;
    this.neck.add(this.head);

    // Cranium + tapered sculpted jaw (anatomical oval, not a raw sphere)
    const cranium = new THREE.Mesh(new THREE.SphereGeometry(0.112, 20, 18), skinMat);
    cranium.scale.set(0.88, 1.04, 0.98);
    cranium.position.set(0, 0.11, 0);
    cranium.castShadow = true;
    this.head.add(cranium);

    const jaw = new THREE.Mesh(new THREE.SphereGeometry(0.082, 16, 14), skinMat);
    jaw.scale.set(0.82, 0.95, 0.9);
    jaw.position.set(0, 0.052, 0.022);
    this.head.add(jaw);

    // Nose ridge, lips, brows, ears
    const nose = new THREE.Mesh(new THREE.ConeGeometry(0.017, 0.048, 8), skinMat);
    nose.rotation.x = Math.PI * 0.42;
    nose.position.set(0, 0.095, 0.105);
    this.head.add(nose);

    const browMat = new THREE.MeshStandardMaterial({ color: 0x1d1612, roughness: 0.85 });
    for (const s of [-1, 1]) {
      const ear = new THREE.Mesh(new THREE.SphereGeometry(0.022, 10, 8), skinMat);
      ear.scale.set(0.42, 1.15, 0.72);
      ear.position.set(s * 0.096, 0.105, -0.005);
      this.head.add(ear);

      const brow = new THREE.Mesh(new THREE.BoxGeometry(0.036, 0.008, 0.012), browMat);
      brow.position.set(s * 0.034, 0.132, 0.093);
      brow.rotation.z = s * -0.08;
      this.head.add(brow);
    }

    // Specular eyes + blink eyelids
    const scleraMat = new THREE.MeshStandardMaterial({ color: 0xf8fafc, roughness: 0.12 });
    const irisMat = new THREE.MeshStandardMaterial({ color: 0x2b1d14, roughness: 0.06, metalness: 0.1 });
    for (const s of [-1, 1]) {
      const eye = new THREE.Mesh(new THREE.SphereGeometry(0.013, 12, 10), scleraMat);
      eye.position.set(s * 0.033, 0.114, 0.088);
      this.head.add(eye);
      const iris = new THREE.Mesh(new THREE.SphereGeometry(0.007, 10, 8), irisMat);
      iris.position.set(s * 0.033, 0.114, 0.098);
      this.head.add(iris);
    }
    this.leftEyeLid = new THREE.Mesh(new THREE.BoxGeometry(0.032, 0.022, 0.016), skinMat);
    this.leftEyeLid.position.set(0.033, 0.118, 0.095);
    this.leftEyeLid.scale.y = 0.08;
    this.rightEyeLid = this.leftEyeLid.clone();
    this.rightEyeLid.position.x = -0.033;
    this.head.add(this.leftEyeLid, this.rightEyeLid);

    // Subtle lips
    const lips = new THREE.Mesh(
      new THREE.CapsuleGeometry(0.007, 0.026, 6, 8),
      new THREE.MeshStandardMaterial({ color: 0xa6635b, roughness: 0.48 }),
    );
    lips.rotation.z = Math.PI * 0.5;
    lips.position.set(0, 0.056, 0.088);
    this.head.add(lips);

    // Layered Hair-Card Crown (NO block/sphere hair!)
    this.buildLayeredHairCards(this.head);

    // === ARMS WITH ARTICULATED 5-FINGER HANDS ===
    const buildArm = (side: 1 | -1) => {
      const shoulder = new THREE.Group();
      shoulder.position.set(side * 0.215, 0.275, 0);
      this.chest.add(shoulder);

      const upperArm = new THREE.Group();
      shoulder.add(upperArm);
      const uMesh = new THREE.Mesh(
        new THREE.CapsuleGeometry(0.049, this.upperArmLen - 0.07, 8, 12),
        this.sleeveMat,
      );
      uMesh.position.y = -this.upperArmLen * 0.5;
      uMesh.castShadow = true;
      upperArm.add(uMesh);

      const forearm = new THREE.Group();
      forearm.position.y = -this.upperArmLen;
      upperArm.add(forearm);
      const fMesh = new THREE.Mesh(
        new THREE.CapsuleGeometry(0.039, this.forearmLen - 0.06, 8, 12),
        skinMat,
      );
      fMesh.position.y = -this.forearmLen * 0.5;
      fMesh.castShadow = true;
      forearm.add(fMesh);

      // Detailed Palm + 5 Articulated Fingers
      const hand = new THREE.Group();
      hand.position.y = -this.forearmLen;
      forearm.add(hand);

      const palm = new THREE.Mesh(new THREE.BoxGeometry(0.068, 0.078, 0.024), skinMat);
      palm.position.y = -0.036;
      palm.castShadow = true;
      hand.add(palm);

      // 4 Fingers (index, middle, ring, pinky) each with 2 phalanges
      const fingerSpecs = [
        { x: side * 0.025, len: 0.064 },
        { x: side * 0.008, len: 0.071 },
        { x: -side * 0.009, len: 0.066 },
        { x: -side * 0.025, len: 0.052 },
      ];
      for (const f of fingerSpecs) {
        const seg1 = new THREE.Mesh(new THREE.CapsuleGeometry(0.0072, f.len * 0.45, 4, 6), skinMat);
        seg1.position.set(f.x, -0.088, 0.004);
        seg1.rotation.x = 0.22; // natural relaxed curl
        hand.add(seg1);
        const seg2 = new THREE.Mesh(new THREE.CapsuleGeometry(0.0062, f.len * 0.35, 4, 6), skinMat);
        seg2.position.set(f.x, -0.118, 0.015);
        seg2.rotation.x = 0.45;
        hand.add(seg2);
      }
      // Thumb
      const thumb = new THREE.Mesh(new THREE.CapsuleGeometry(0.0082, 0.038, 4, 6), skinMat);
      thumb.position.set(side * 0.042, -0.046, 0.016);
      thumb.rotation.set(0.35, 0, side * -0.58);
      hand.add(thumb);

      return { shoulder, upperArm, forearm, hand };
    };

    const lArm = buildArm(1);
    this.leftShoulder = lArm.shoulder;
    this.leftUpperArm = lArm.upperArm;
    this.leftForearm = lArm.forearm;
    this.leftHand = lArm.hand;

    const rArm = buildArm(-1);
    this.rightShoulder = rArm.shoulder;
    this.rightUpperArm = rArm.upperArm;
    this.rightForearm = rArm.forearm;
    this.rightHand = rArm.hand;
    this.attachPistolMesh();

    // === LEGS & SHOES ===
    const buildLeg = (side: 1 | -1) => {
      const upperLeg = new THREE.Group();
      upperLeg.position.set(side * 0.098, -0.02, 0);
      this.hips.add(upperLeg);

      const thigh = new THREE.Mesh(
        new THREE.CapsuleGeometry(0.074, this.upperLegLen - 0.12, 8, 14),
        this.pantsMat,
      );
      thigh.position.y = -this.upperLegLen * 0.5;
      thigh.castShadow = true;
      upperLeg.add(thigh);

      const lowerLeg = new THREE.Group();
      lowerLeg.position.y = -this.upperLegLen;
      upperLeg.add(lowerLeg);

      const calf = new THREE.Mesh(
        new THREE.CapsuleGeometry(0.056, this.lowerLegLen - 0.1, 8, 14),
        this.pantsMat,
      );
      calf.position.y = -this.lowerLegLen * 0.5;
      calf.castShadow = true;
      lowerLeg.add(calf);

      const foot = new THREE.Group();
      foot.position.y = -this.lowerLegLen;
      lowerLeg.add(foot);

      const sole = new THREE.Mesh(new THREE.BoxGeometry(0.092, 0.042, 0.24), this.shoeMat);
      sole.position.set(0, -0.052, 0.055);
      sole.castShadow = true;
      foot.add(sole);
      const vamp = new THREE.Mesh(new THREE.BoxGeometry(0.086, 0.055, 0.18), this.shoeMat);
      vamp.position.set(0, -0.024, 0.042);
      foot.add(vamp);

      return { upperLeg, lowerLeg, foot };
    };

    const lLeg = buildLeg(1);
    this.leftUpperLeg = lLeg.upperLeg;
    this.leftLowerLeg = lLeg.lowerLeg;
    this.leftFoot = lLeg.foot;

    const rLeg = buildLeg(-1);
    this.rightUpperLeg = rLeg.upperLeg;
    this.rightLowerLeg = rLeg.lowerLeg;
    this.rightFoot = rLeg.foot;

    if (nameTag) {
      this.nameSprite = this.createNameTag(nameTag);
      this.nameSprite.position.set(0, 2.02, 0);
      this.root.add(this.nameSprite);
    }

    this.setOutfit('civilian');
  }

  private buildLayeredHairCards(head: THREE.Group): void {
    const { map, alphaMap } = this.tex.getHairCardTexture();
    const hairMat = new THREE.MeshPhysicalMaterial({
      map,
      alphaMap,
      alphaTest: 0.35,
      side: THREE.DoubleSide,
      roughness: 0.42,
      metalness: 0.06,
      sheen: 0.65,
      sheenRoughness: 0.35,
      sheenColor: new THREE.Color(0x5a4636),
    });

    // Dark scalp base cap to prevent gaps between hair ribbons
    const scalp = new THREE.Mesh(
      new THREE.SphereGeometry(0.104, 16, 12, 0, Math.PI * 2, 0, Math.PI * 0.56),
      new THREE.MeshStandardMaterial({ color: 0x1b1511, roughness: 0.72 }),
    );
    scalp.scale.set(0.9, 1.02, 1.0);
    scalp.position.set(0, 0.116, -0.008);
    head.add(scalp);

    // Ring of arched layered hair-card ribbons swept naturally back/side
    const count = 14;
    for (let i = 0; i < count; i++) {
      const a = (i / count) * Math.PI * 2;
      const geo = new THREE.PlaneGeometry(0.085, 0.16, 2, 5);
      const pos = geo.attributes.position;
      for (let v = 0; v < pos.count; v++) {
        const py = pos.getY(v);
        const curveZ = -Math.pow((py + 0.08) * 3.5, 2) * 0.04;
        pos.setZ(v, curveZ);
      }
      geo.computeVertexNormals();
      const card = new THREE.Mesh(geo, hairMat);
      const r = 0.088;
      card.position.set(
        Math.sin(a) * r,
        0.16 + (Math.cos(a) > 0.35 ? 0.02 : -0.01),
        Math.cos(a) * r * 0.96 - 0.006,
      );
      card.rotation.order = 'YXZ';
      card.rotation.y = a;
      card.rotation.x = Math.cos(a) > 0.4 ? -0.82 : 0.42;
      head.add(card);
    }

    // Layered textured front bangs swept diagonally
    for (let b = -2; b <= 2; b++) {
      const bang = new THREE.Mesh(new THREE.PlaneGeometry(0.055, 0.09), hairMat);
      bang.position.set(b * 0.024, 0.185, 0.094 - Math.abs(b) * 0.012);
      bang.rotation.set(-0.62, b * 0.22, -0.18);
      head.add(bang);
    }
  }

  private buildPoliceExtras(): THREE.Group {
    const g = new THREE.Group();
    const beltMat = new THREE.MeshStandardMaterial({ color: 0x0f172a, roughness: 0.4, metalness: 0.25 });
    const goldMat = new THREE.MeshStandardMaterial({ color: 0xfacc15, roughness: 0.25, metalness: 0.9 });
    // Tactical belt & pouches
    const belt = new THREE.Mesh(new THREE.CylinderGeometry(0.155, 0.152, 0.065, 16), beltMat);
    belt.scale.set(1.06, 1, 0.78);
    belt.position.y = -0.22;
    g.add(belt);
    // Brass chest badge
    const badge = new THREE.Mesh(new THREE.OctahedronGeometry(0.026, 0), goldMat);
    badge.position.set(0.09, 0.18, 0.13);
    g.add(badge);
    // Shoulder epaulets
    for (const s of [-1, 1]) {
      const ep = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.018, 0.045), goldMat);
      ep.position.set(s * 0.16, 0.305, 0);
      g.add(ep);
    }
    return g;
  }

  private buildNurseExtras(): THREE.Group {
    const g = new THREE.Group();
    // Stethoscope around neck
    const tubeMat = new THREE.MeshStandardMaterial({ color: 0x0f172a, roughness: 0.45 });
    const steelMat = new THREE.MeshStandardMaterial({ color: 0xd1d5db, roughness: 0.2, metalness: 0.92 });
    const steth = new THREE.Mesh(new THREE.TorusGeometry(0.105, 0.01, 8, 20, Math.PI * 1.45), tubeMat);
    steth.rotation.set(Math.PI * 0.36, 0, Math.PI * 0.78);
    steth.position.set(0, 0.22, 0.065);
    g.add(steth);
    const chestPiece = new THREE.Mesh(new THREE.CylinderGeometry(0.02, 0.02, 0.014, 12), steelMat);
    chestPiece.rotation.x = Math.PI * 0.5;
    chestPiece.position.set(-0.07, 0.09, 0.135);
    g.add(chestPiece);
    // ID Card lanyard badge
    const idCard = new THREE.Mesh(
      new THREE.BoxGeometry(0.048, 0.068, 0.008),
      new THREE.MeshStandardMaterial({ color: 0xf8fafc, roughness: 0.4 }),
    );
    idCard.position.set(0.085, 0.16, 0.132);
    g.add(idCard);
    return g;
  }

  private buildCivilianExtras(): THREE.Group {
    const g = new THREE.Group();
    // Crisp open jacket zipper line + inner white tee collar hint
    const tee = new THREE.Mesh(
      new THREE.BoxGeometry(0.072, 0.28, 0.022),
      new THREE.MeshStandardMaterial({ color: 0xe5e7eb, roughness: 0.85 }),
    );
    tee.position.set(0, 0.13, 0.125);
    g.add(tee);
    return g;
  }

  private createNameTag(text: string): THREE.Sprite {
    const c = document.createElement('canvas');
    c.width = 256;
    c.height = 56;
    const ctx = c.getContext('2d')!;
    ctx.fillStyle = 'rgba(15, 23, 42, 0.72)';
    ctx.beginPath();
    ctx.roundRect(12, 8, 232, 40, 8);
    ctx.fill();
    ctx.fillStyle = '#f8fafc';
    ctx.font = 'bold 20px system-ui, sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText(text.slice(0, 22), 128, 29);

    const tex = new THREE.CanvasTexture(c);
    tex.colorSpace = THREE.SRGBColorSpace;
    const mat = new THREE.SpriteMaterial({ map: tex, transparent: true, depthTest: false });
    const sp = new THREE.Sprite(mat);
    sp.scale.set(1.5, 0.34, 1);
    return sp;
  }

  /** Instant zero-glitch outfit & uniform switching (Civilian / Police On-Duty / Nurse On-Duty). */
  setOutfit(outfit: OutfitId): void {
    this.currentOutfit = outfit;
    if (outfit === 'police') {
      const fab = this.tex.getFabric(0x162238, 42);
      this.torsoMat.map = fab.map;
      this.torsoMat.normalMap = fab.normalMap;
      this.torsoMat.roughnessMap = fab.roughnessMap;
      this.torsoMat.color.set(0xffffff);
      this.sleeveMat.map = fab.map;
      this.sleeveMat.normalMap = fab.normalMap;
      this.sleeveMat.roughnessMap = fab.roughnessMap;
      this.sleeveMat.color.set(0xffffff);
      this.pantsMat.color.set(0x0f172a);
      this.shoeMat.color.set(0x0b0c10);
      this.policeExtras.visible = true;
      this.nurseExtras.visible = false;
      this.civilianExtras.visible = false;
    } else if (outfit === 'nurse') {
      const fab = this.tex.getFabric(0x0f766e, 38);
      this.torsoMat.map = fab.map;
      this.torsoMat.normalMap = fab.normalMap;
      this.torsoMat.roughnessMap = fab.roughnessMap;
      this.torsoMat.color.set(0xffffff);
      this.sleeveMat.map = fab.map;
      this.sleeveMat.normalMap = fab.normalMap;
      this.sleeveMat.roughnessMap = fab.roughnessMap;
      this.sleeveMat.color.set(0xffffff);
      this.pantsMat.color.set(0x115e59);
      this.shoeMat.color.set(0xe2e8f0);
      this.policeExtras.visible = false;
      this.nurseExtras.visible = true;
      this.civilianExtras.visible = false;
    } else {
      const fab = this.tex.getFabric(0x273549, 34);
      this.torsoMat.map = fab.map;
      this.torsoMat.normalMap = fab.normalMap;
      this.torsoMat.roughnessMap = fab.roughnessMap;
      this.torsoMat.color.set(0xffffff);
      this.sleeveMat.map = fab.map;
      this.sleeveMat.normalMap = fab.normalMap;
      this.sleeveMat.roughnessMap = fab.roughnessMap;
      this.sleeveMat.color.set(0xffffff);
      this.pantsMat.color.set(0x334155);
      this.shoeMat.color.set(0x1e2026);
      this.policeExtras.visible = false;
      this.nurseExtras.visible = false;
      this.civilianExtras.visible = true;
    }
    this.torsoMat.needsUpdate = true;
    this.sleeveMat.needsUpdate = true;
  }

  /** Attaches a rigged GLB humanoid replacement using embedded clips or procedural root-space animation. */
  attachCustomGLB(glbRoot: THREE.Group, animations: THREE.AnimationClip[]): void {
    this.detachCustomGLB();
    this.hips.visible = false;
    this.customGlb = glbRoot;
    this.root.add(glbRoot);

    glbRoot.traverse((obj) => {
      if (!(obj as THREE.Mesh).isMesh) return;
      const mesh = obj as THREE.Mesh;
      mesh.castShadow = true;
      mesh.receiveShadow = true;
      if ((mesh as THREE.SkinnedMesh).isSkinnedMesh) {
        mesh.frustumCulled = false;
      }
    });

    if (animations.length > 0) {
      this.customMixer = new THREE.AnimationMixer(glbRoot);
      this.customMixer.clipAction(animations[0]).play();
    } else {
      const anim = new HumanoidGLBAnimator(glbRoot);
      if (anim.isValid) {
        this.customAnimator = anim;
      }
    }
  }

  /** Restores the built-in humanoid character rig and stops any custom GLB mixer/animator. */
  detachCustomGLB(): void {
    if (this.customMixer) {
      this.customMixer.stopAllAction();
      if (this.customGlb) this.customMixer.uncacheRoot(this.customGlb);
      this.customMixer = undefined;
    }
    this.customAnimator = undefined;
    if (this.customGlb) {
      this.root.remove(this.customGlb);
      this.customGlb = undefined;
    }
    this.hips.visible = true;
  }

  /**
   * Updates skeletal rig using 2D directional blend space, phase-synced gait,
   * breathing + eye-blink additive layers, turn-lean, and 2-bone IK grounding/wheel grip.
   */
  update(dt: number, input: CharacterAnimationInput, physics?: PhysicsWorld): void {
    // Keep canonical animState accurate even when using an embedded GLB clip mixer
    if (input.isDriving) this.animState = 'drive';
    else if (input.isSeated) this.animState = 'sit';
    else if (input.isInteracting) this.animState = 'interact';
    else if (!input.isGrounded) this.animState = input.vy > 0.35 ? 'jump' : 'fall';
    else if (input.isCrouching) this.animState = input.moveSpeedNorm > 0.08 ? 'crouch_walk' : 'crouch';
    else if (input.moveSpeedNorm > 0.85) this.animState = 'sprint';
    else if (input.moveSpeedNorm > 0.56) this.animState = 'jog';
    else if (input.moveSpeedNorm > 0.08) {
      this.animState = Math.abs(input.strafeX) > Math.abs(input.forwardZ) * 1.1 ? 'strafe' : 'walk';
    } else if (Math.abs(input.yawRate) > 0.45) {
      this.animState = 'turn';
    } else {
      this.animState = 'idle';
    }

    if (this.customMixer) {
      this.customMixer.update(dt);
      return;
    }

    const s = Math.min(1, dt * 11);
    this.breathPhase += dt * 2.1;

    // Detect landing impact for knee-absorbing compression
    if (input.isGrounded && !this.wasGrounded) {
      this.landCompress = Math.min(0.22, Math.abs(input.vy) * 0.026);
    }
    this.wasGrounded = input.isGrounded;
    this.landCompress = THREE.MathUtils.lerp(this.landCompress, 0, Math.min(1, dt * 8));

    // Eye blink animation
    this.blinkTimer -= dt;
    let blinkScale = 0.06;
    if (this.blinkTimer < 0.14) {
      const bt = Math.max(0, this.blinkTimer);
      blinkScale = Math.sin((1 - bt / 0.14) * Math.PI);
    }
    if (this.blinkTimer <= 0) this.blinkTimer = 2.8 + Math.random() * 3.5;
    this.leftEyeLid.scale.y = Math.max(0.06, blinkScale);
    this.rightEyeLid.scale.y = Math.max(0.06, blinkScale);

    // Promote idle/walk to land during knee-absorbing landing compression
    if (input.isGrounded && !input.isDriving && !input.isSeated && !input.isInteracting && this.landCompress > 0.04) {
      this.animState = 'land';
    }
    if (this.muzzleFlashTimer > 0) {
      this.muzzleFlashTimer -= dt;
      if (this.muzzleFlashTimer <= 0 && this.muzzleFlashMesh) {
        this.muzzleFlashMesh.visible = false;
      }
    }

    // Advance phase-synced gait cycle proportional to velocity
    const freq =
      this.animState === 'sprint'
        ? 11.4
        : this.animState === 'jog'
          ? 8.8
          : this.animState === 'crouch_walk'
            ? 5.8
            : this.animState === 'turn'
              ? 6.0
              : 6.8;
    if (input.moveSpeedNorm > 0.06 || this.animState === 'turn') {
      this.gaitPhase += dt * freq * Math.max(0.45, input.moveSpeedNorm);
    }

    const breath = Math.sin(this.breathPhase);
    let hipTargetY = this.hipBaseY;
    let spineX = 0.03 + breath * 0.014;
    let spineY = 0;
    let spineZ = 0;

    let lHipX = 0, rHipX = 0, lHipZ = 0, rHipZ = 0;
    let lKneeX = 0.04, rKneeX = 0.04;
    let lFootX = 0, rFootX = 0;

    let lArmX = 0.05, rArmX = 0.05, lArmZ = 0.08, rArmZ = -0.08;
    let lElbowX = -0.18, rElbowX = -0.18;

    if (input.doorPhase) {
      const p = THREE.MathUtils.clamp(input.doorProgress ?? 0, 0, 1);
      const e = p * p * (3 - 2 * p); // smoothstep
      const lowCoupe = Boolean(input.isLowCoupe);
      if (input.doorPhase === 'reach') {
        // Stand facing door, lean slightly and reach right hand forward to grab handle
        hipTargetY = this.hipBaseY - 0.04 * e;
        spineX = 0.22 * e;
        spineY = -0.18 * e;
        rArmX = THREE.MathUtils.lerp(0.05, -1.32, e);
        rArmZ = THREE.MathUtils.lerp(-0.08, 0.14, e);
        rElbowX = THREE.MathUtils.lerp(-0.18, -0.35, e);
        lArmX = THREE.MathUtils.lerp(0.05, -0.22, e);
        lElbowX = -0.28;
        lKneeX = 0.12 * e;
        rKneeX = 0.12 * e;
      } else if (input.doorPhase === 'pull') {
        // Pull door handle open while stepping slightly back and rotating torso
        hipTargetY = this.hipBaseY - 0.05;
        spineX = THREE.MathUtils.lerp(0.22, 0.08, e);
        spineY = THREE.MathUtils.lerp(-0.18, -0.45, e);
        rArmX = THREE.MathUtils.lerp(-1.32, -0.92, e);
        rArmZ = THREE.MathUtils.lerp(0.14, -0.42, e);
        rElbowX = THREE.MathUtils.lerp(-0.35, -0.95, e);
        lArmX = -0.2;
        lArmZ = 0.16;
        lElbowX = -0.45;
        lHipX = -0.18 * e;
        lKneeX = 0.28 * e;
        rHipX = 0.14 * e;
        rKneeX = 0.18 * e;
      } else if (input.doorPhase === 'enter') {
        // Duck head under roof, lift legs cleanly over sill and lower into bucket seat
        const duckPeak = Math.sin(e * Math.PI);
        const seatDrop = lowCoupe ? 0.5 : 0.44;
        hipTargetY = this.hipBaseY - seatDrop * e;
        spineX = 0.34 + duckPeak * 0.28;
        spineY = THREE.MathUtils.lerp(-0.35, 0, e);
        lHipX = THREE.MathUtils.lerp(-0.25, lowCoupe ? -1.86 : -1.62, e);
        rHipX = THREE.MathUtils.lerp(-0.12, lowCoupe ? -1.86 : -1.62, e);
        lKneeX = THREE.MathUtils.lerp(0.45, lowCoupe ? 0.76 : 0.96, e);
        rKneeX = THREE.MathUtils.lerp(0.32, lowCoupe ? 0.76 : 0.96, e);
        lFootX = THREE.MathUtils.lerp(-0.2, -0.22, e);
        rFootX = THREE.MathUtils.lerp(-0.15, -0.22, e);
        // Right hand braces near roof/wheel, left hand reaches to door grab strap
        lArmX = THREE.MathUtils.lerp(-0.35, -1.08, e);
        lArmZ = THREE.MathUtils.lerp(0.18, 0.72, e);
        lElbowX = THREE.MathUtils.lerp(-0.45, -0.62, e);
        rArmX = THREE.MathUtils.lerp(-0.92, -1.16, e);
        rArmZ = -0.22;
        rElbowX = -0.72;
      } else if (input.doorPhase === 'close') {
        // Seated: reach left arm out to open door panel, pull door shut, return to wheel
        const seatDrop = lowCoupe ? 0.5 : 0.44;
        const reachPull = Math.sin(Math.min(1, p * 1.15) * Math.PI * 0.5);
        hipTargetY = this.hipBaseY - seatDrop;
        lHipX = lowCoupe ? -1.86 : -1.62;
        rHipX = lowCoupe ? -1.86 : -1.62;
        lKneeX = lowCoupe ? 0.76 : 0.96;
        rKneeX = lowCoupe ? 0.76 : 0.96;
        lFootX = -0.22;
        rFootX = -0.22;
        spineX = lowCoupe ? 0.36 : 0.22;
        spineY = THREE.MathUtils.lerp(0.42, 0.0, e);
        lArmX = THREE.MathUtils.lerp(-1.05, -1.16, e);
        lArmZ = THREE.MathUtils.lerp(0.85, 0.22, e);
        lElbowX = THREE.MathUtils.lerp(-0.32 - reachPull * 0.45, -0.72, e);
        rArmX = -1.16;
        rArmZ = -0.22;
        rElbowX = -0.72;
      } else if (input.doorPhase === 'exit_push') {
        // Seated: reach left hand to door latch and push door open
        const seatDrop = lowCoupe ? 0.5 : 0.44;
        hipTargetY = this.hipBaseY - seatDrop;
        lHipX = lowCoupe ? -1.86 : -1.62;
        rHipX = lowCoupe ? -1.86 : -1.62;
        lKneeX = lowCoupe ? 0.76 : 0.96;
        rKneeX = lowCoupe ? 0.76 : 0.96;
        lFootX = -0.22;
        rFootX = -0.22;
        spineX = lowCoupe ? 0.34 : 0.2;
        spineY = THREE.MathUtils.lerp(0, 0.42, e);
        lArmX = THREE.MathUtils.lerp(-1.12, -1.24, e);
        lArmZ = THREE.MathUtils.lerp(0.22, 0.92, e);
        lElbowX = THREE.MathUtils.lerp(-0.72, -0.28, e);
        rArmX = -0.9;
        rArmZ = -0.2;
        rElbowX = -0.8;
      } else if (input.doorPhase === 'exit_step') {
        // Swing legs out over sill, duck past roof frame, stand upright on road
        const duckPeak = Math.sin(e * Math.PI);
        const seatDrop = lowCoupe ? 0.5 : 0.44;
        hipTargetY = this.hipBaseY - seatDrop * (1 - e);
        spineX = (1 - e) * 0.34 + duckPeak * 0.25;
        spineY = THREE.MathUtils.lerp(0.28, 0, e);
        lHipX = THREE.MathUtils.lerp(lowCoupe ? -1.86 : -1.62, 0, e);
        rHipX = THREE.MathUtils.lerp(lowCoupe ? -1.86 : -1.62, 0, e);
        lKneeX = THREE.MathUtils.lerp(lowCoupe ? 0.76 : 0.96, 0.06, e);
        rKneeX = THREE.MathUtils.lerp(lowCoupe ? 0.76 : 0.96, 0.06, e);
        lFootX = THREE.MathUtils.lerp(-0.22, 0, e);
        rFootX = THREE.MathUtils.lerp(-0.22, 0, e);
        lArmX = THREE.MathUtils.lerp(-1.05, 0.05, e);
        lArmZ = THREE.MathUtils.lerp(0.55, 0.08, e);
        lElbowX = THREE.MathUtils.lerp(-0.55, -0.18, e);
        rArmX = THREE.MathUtils.lerp(-0.8, 0.05, e);
        rElbowX = THREE.MathUtils.lerp(-0.6, -0.18, e);
      } else {
        // exit_close: facing door outside, push door closed cleanly with right hand
        const push = Math.sin(e * Math.PI);
        hipTargetY = this.hipBaseY - 0.03 * push;
        spineX = 0.16 * push;
        spineY = -0.16 * push;
        rArmX = THREE.MathUtils.lerp(0.05, -1.18, push);
        rArmZ = THREE.MathUtils.lerp(-0.08, 0.22, push);
        rElbowX = THREE.MathUtils.lerp(-0.18, -0.45, push);
        lArmX = 0.05;
        lArmZ = 0.08;
        lElbowX = -0.18;
      }
    } else if (input.isSeated || input.isDriving) {
      const lowCoupe = Boolean(input.isDriving && input.isLowCoupe);
      hipTargetY = this.hipBaseY - (input.isDriving ? (lowCoupe ? 0.5 : 0.44) : 0.46);
      // Keep thighs angled up and shins reaching forward into footwell so feet NEVER clip under car floor
      lHipX = input.isDriving ? (lowCoupe ? -1.86 : -1.62) : -1.48;
      rHipX = input.isDriving ? (lowCoupe ? -1.86 : -1.62) : -1.48;
      lKneeX = input.isDriving ? (lowCoupe ? 0.76 : 0.96) : 1.48;
      rKneeX = input.isDriving ? (lowCoupe ? 0.76 : 0.96) : 1.48;
      lFootX = input.isDriving ? -0.22 : 0.0;
      rFootX = input.isDriving ? -0.22 : 0.0;
      spineX = input.isDriving ? (lowCoupe ? 0.36 : 0.22) : -0.06;

      if (input.isDriving) {
        // Reaching hands toward steering wheel with slight steering turn offset
        lArmX = (lowCoupe ? -1.18 : -1.16) + input.strafeX * 0.16;
        rArmX = (lowCoupe ? -1.18 : -1.16) - input.strafeX * 0.16;
        lArmZ = 0.22;
        rArmZ = -0.22;
        lElbowX = -0.72;
        rElbowX = -0.72;
      } else {
        lArmX = -0.58;
        rArmX = -0.58;
        lElbowX = -1.05;
        rElbowX = -1.05;
      }
    } else if (!input.isGrounded) {
      // Airborne jump / fall tuck
      const rise = Math.max(-1, Math.min(1, input.vy * 0.18));
      lHipX = -0.52 - rise * 0.2;
      rHipX = 0.28 - rise * 0.15;
      lKneeX = 0.85;
      rKneeX = 0.45;
      lArmX = -0.65;
      rArmX = -0.35;
      lElbowX = -0.8;
      rElbowX = -0.7;
      spineX = 0.16;
    } else {
      // Deep low GTA V-style athletic stealth crouch:
      // Pelvis drops ~34-40cm (0.96 -> 0.56-0.62m), deeply bent knees, ~50 deg forward hinge,
      // level head gaze, loose hanging arms near shins/calves, and FK ground-locked feet.
      const amp = Math.min(1.0, input.moveSpeedNorm);
      const stride = input.isCrouching
        ? 0.34
        : this.animState === 'sprint'
          ? 0.92
          : this.animState === 'jog'
            ? 0.68
            : 0.48;
      const fwdDir = input.forwardZ >= -0.05 ? 1 : -1;
      const sinP = Math.sin(this.gaitPhase) * fwdDir;
      const cosP = Math.cos(this.gaitPhase);

      // Exact 2-bone analytic leg IK helper (Three.js signs: hipX negative = forward, kneeX positive = bend back)
      const solveCrouchLegIK = (hipY: number, footFwd: number, footY: number): [number, number] => {
        const L1 = this.upperLegLen;
        const L2 = this.lowerLegLen;
        const sole = 0.10;
        const d = Math.max(0.20, hipY - sole - footY);
        const dist = Math.min(L1 + L2 - 0.02, Math.hypot(footFwd, d));
        const cosA = THREE.MathUtils.clamp((L1 * L1 + dist * dist - L2 * L2) / (2 * L1 * dist), -1, 1);
        const cosB = THREE.MathUtils.clamp((L1 * L1 + L2 * L2 - dist * dist) / (2 * L1 * L2), -1, 1);
        const thW = Math.atan2(footFwd, d) + Math.acos(cosA);
        const kneeBend = Math.PI - Math.acos(cosB);
        return [-thW, kneeBend];
      };

      if (input.isCrouching) {
        const shift = Math.sin(this.breathPhase * 0.45);
        hipTargetY = 0.672 + breath * 0.008;
        spineX += 0.80 + breath * 0.016;
        spineY = shift * 0.04;
        spineZ = -shift * 0.020;

        // Staggered stealth crouch stance via exact 2-bone IK (L flat ahead, R slightly back)
        const [ikLH, ikLK] = solveCrouchLegIK(hipTargetY, 0.14, 0);
        const [ikRH, ikRK] = solveCrouchLegIK(hipTargetY, -0.16, 0);
        lHipX = ikLH;
        lKneeX = ikLK;
        rHipX = ikRH;
        rKneeX = ikRK;
        lHipZ = 0.13;
        rHipZ = -0.13;
        lFootX = -(lHipX + lKneeX);
        rFootX = -(rHipX + rKneeX) + 0.10;

        // Arms hang loosely forward near knees/calves
        lArmX = -0.78 + breath * 0.022;
        rArmX = -0.74 - breath * 0.018;
        lArmZ = 0.23 + breath * 0.014;
        rArmZ = -0.23 - breath * 0.014;
        lElbowX = -0.36 - breath * 0.022;
        rElbowX = -0.42 + breath * 0.020;
      }

      if (amp > 0.05) {
        const fwdWeight = Math.min(1, Math.abs(input.forwardZ) + 0.15);
        const strWeight = Math.abs(input.strafeX);

        if (input.isCrouching) {
          const walkHipY = 0.680 - Math.cos(2 * this.gaitPhase) * 0.020;
          hipTargetY = THREE.MathUtils.lerp(hipTargetY, walkHipY, amp);

          const reach = 0.34 * fwdWeight * fwdDir;
          const liftL = 0.090 * Math.pow(Math.max(0, -sinP), 0.85);
          const liftR = 0.090 * Math.pow(Math.max(0, sinP), 0.85);
          const [ikLH, ikLK] = solveCrouchLegIK(walkHipY, cosP * reach, liftL);
          const [ikRH, ikRK] = solveCrouchLegIK(walkHipY, -cosP * reach, liftR);

          lHipX = THREE.MathUtils.lerp(lHipX, ikLH, amp);
          rHipX = THREE.MathUtils.lerp(rHipX, ikRH, amp);
          lKneeX = THREE.MathUtils.lerp(lKneeX, ikLK, amp);
          rKneeX = THREE.MathUtils.lerp(rKneeX, ikRK, amp);
          lHipZ += sinP * 0.16 * strWeight * amp;
          rHipZ += sinP * 0.16 * strWeight * amp;

          // Subtle heel-strike dorsiflex / rear toe push-off
          const pushL = Math.pow(Math.max(0, -cosP), 1.4);
          const pushR = Math.pow(Math.max(0, cosP), 1.4);
          const footRollL = -0.16 * Math.max(0, cosP) + 0.24 * pushL;
          const footRollR = -0.16 * Math.max(0, -cosP) + 0.24 * pushR;
          lFootX = THREE.MathUtils.clamp(-(lHipX + lKneeX) + footRollL, -0.85, 0.55);
          rFootX = THREE.MathUtils.clamp(-(rHipX + rKneeX) + footRollR, -0.85, 0.55);

          // Counter-rotating prowling torso & loose swinging low arms
          spineX += 0.04 * amp + Math.cos(this.gaitPhase * 2.0) * 0.020 * amp;
          spineY = cosP * 0.18 * amp;
          lArmX = -0.78 + cosP * 0.25 * amp;
          rArmX = -0.78 - cosP * 0.25 * amp;
          lArmZ = 0.23 + Math.abs(sinP) * 0.028 * amp;
          rArmZ = -0.23 - Math.abs(sinP) * 0.028 * amp;
          lElbowX = -0.36 - Math.max(0, -cosP) * 0.16 * amp;
          rElbowX = -0.36 - Math.max(0, cosP) * 0.16 * amp;
        } else {
          // Swing thighs & bend knees with authentic figure-8 recovery
          lHipX += -sinP * stride * amp * fwdWeight;
          rHipX += sinP * stride * amp * fwdWeight;
          lKneeX += Math.max(0.05, cosP * 0.82 * amp + 0.16 * amp);
          rKneeX += Math.max(0.05, -cosP * 0.82 * amp + 0.16 * amp);

          // Lateral strafing leg abduction
          lHipZ += sinP * 0.24 * strWeight * amp;
          rHipZ += sinP * 0.24 * strWeight * amp;

          // Foot dorsiflexion
          lFootX = THREE.MathUtils.clamp(-lHipX * 0.28 - lKneeX * 0.22, -0.4, 0.4);
          rFootX = THREE.MathUtils.clamp(-rHipX * 0.28 - rKneeX * 0.22, -0.4, 0.4);

          // Counter-rotating torso & arm swing
          spineY = sinP * 0.16 * amp;
          spineX += 0.08 * amp + (this.animState === 'sprint' ? 0.22 : 0);
          lArmX += sinP * stride * 0.78 * amp;
          rArmX += -sinP * stride * 0.78 * amp;
          lElbowX = -0.25 - Math.max(0, -sinP) * 0.65 * amp - (this.animState === 'sprint' ? 0.45 : 0);
          rElbowX = -0.25 - Math.max(0, sinP) * 0.65 * amp - (this.animState === 'sprint' ? 0.45 : 0);

          // Subtle dual-frequency pelvic vertical bounce
          hipTargetY += Math.abs(sinP) * (this.animState === 'sprint' ? 0.068 : 0.036) * amp - 0.02 * amp;
        }
      } else if (this.animState === 'turn') {
        const turnStep = Math.sin(this.gaitPhase) * 0.18;
        lHipX += turnStep;
        rHipX -= turnStep;
        lKneeX += Math.max(0, -turnStep * 1.4);
        rKneeX += Math.max(0, turnStep * 1.4);
      } else if (!input.isCrouching) {
        // Subtle idle weight shift + breathing
        spineZ = Math.sin(this.breathPhase * 0.5) * 0.02;
        lArmZ = 0.08 + breath * 0.014;
        rArmZ = -0.08 - breath * 0.014;
        hipTargetY += breath * 0.008;
      }

      if (input.isInteracting) {
        rArmX = -0.95;
        rElbowX = -0.55;
      }

      // Live cornering lean
      const targetLean = THREE.MathUtils.clamp(-input.yawRate * 0.085 * input.moveSpeedNorm, -0.22, 0.22);
      this.leanSmoothed = THREE.MathUtils.lerp(this.leanSmoothed, targetLean, s);
      spineZ += this.leanSmoothed;
    }

    // Combat animation overrides: 3-hit punch combo, stomp, knockdown, & pistol aim/recoil
    if (input.combatAnim && !input.isDriving && !input.isSeated) {
      const p = THREE.MathUtils.clamp(input.combatProgress ?? 0, 0, 1);
      const snap = Math.sin(p * Math.PI);
      this.animState = input.combatAnim;
      if (input.combatAnim === 'punch_jab') {
        spineX = 0.16 * snap;
        spineY = 0.42 * snap;
        lArmX = THREE.MathUtils.lerp(-0.92, -1.62, snap);
        lElbowX = THREE.MathUtils.lerp(-1.35, -0.08, snap);
        lArmZ = 0.18 * (1 - snap);
        rArmX = -0.92;
        rElbowX = -1.48;
      } else if (input.combatAnim === 'punch_cross') {
        spineX = 0.22 * snap;
        spineY = -0.56 * snap;
        rArmX = THREE.MathUtils.lerp(-0.78, -1.68, snap);
        rElbowX = THREE.MathUtils.lerp(-1.42, -0.06, snap);
        rArmZ = -0.18 * (1 - snap);
        lArmX = -0.82;
        lElbowX = -1.52;
      } else if (input.combatAnim === 'punch_hook') {
        const wind = p < 0.35 ? p / 0.35 : 0;
        const swing = p >= 0.35 ? Math.min(1, (p - 0.35) / 0.35) : 0;
        spineX = 0.28 * swing;
        spineY = -0.45 * wind + 0.72 * swing;
        lArmX = -0.70 - 0.85 * swing;
        lArmZ = 1.05 * wind - 0.42 * swing;
        lElbowX = -1.18;
        rArmX = -0.62;
        rElbowX = -1.42;
      } else if (input.combatAnim === 'stomp') {
        const lift = p < 0.45 ? p / 0.45 : Math.max(0, 1 - (p - 0.45) / 0.25);
        const slam = p >= 0.45 ? Math.sin(Math.min(1, (p - 0.45) / 0.55) * Math.PI) : 0;
        hipTargetY = this.hipBaseY + 0.05 * lift - 0.10 * slam;
        spineX = 0.36 * slam;
        rHipX = -1.32 * lift - 0.46 * slam;
        rKneeX = 1.48 * lift + 0.12 * slam;
        lArmX = -0.35;
        rArmX = -0.35;
        lArmZ = 0.38;
        rArmZ = -0.38;
      } else if (input.combatAnim === 'knockdown') {
        const fall = THREE.MathUtils.clamp(p * 1.45, 0, 1);
        const e = fall * fall * (3 - 2 * fall);
        hipTargetY = THREE.MathUtils.lerp(this.hipBaseY, 0.16, e);
        spineX = THREE.MathUtils.lerp(0.05, -1.52, e);
        lHipX = THREE.MathUtils.lerp(0, -1.48, e);
        rHipX = THREE.MathUtils.lerp(0, -1.42, e);
        lKneeX = THREE.MathUtils.lerp(0.04, 0.28, e);
        rKneeX = THREE.MathUtils.lerp(0.04, 0.46, e);
        lArmZ = THREE.MathUtils.lerp(0.12, 0.85, e);
        rArmZ = THREE.MathUtils.lerp(-0.12, -0.85, e);
      } else if (input.combatAnim === 'pistol_aim' || input.combatAnim === 'pistol_shoot') {
        const kick = input.combatAnim === 'pistol_shoot' ? Math.sin(p * Math.PI) : 0;
        spineY = 0.14;
        spineX = 0.06 - kick * 0.12;
        rArmX = -1.52 - kick * 0.28;
        rElbowX = -0.06 - kick * 0.18;
        rArmZ = -0.06;
        lArmX = -1.44 - kick * 0.20;
        lElbowX = -0.36;
        lArmZ = -0.28;
      }
    }

    // Apply landing compression
    hipTargetY -= this.landCompress;
    lKneeX += this.landCompress * 2.2;
    rKneeX += this.landCompress * 2.2;

    // Foot Grounding IK adjustment (raycast terrain under feet on grounded locomotion)
    let ikOffset = 0;
    if (physics && input.isGrounded && !input.isSeated && !input.isDriving && !input.doorPhase) {
      const worldPos = this.root.position;
      const gCenter = physics.raycastDown(worldPos.x, worldPos.y + 0.9, worldPos.z, 2.2);
      if (gCenter) {
        const delta = gCenter.pointY - worldPos.y;
        ikOffset = THREE.MathUtils.clamp(delta, -0.18, 0.18);
      }
    }
    this.hipDropSmoothed = THREE.MathUtils.lerp(this.hipDropSmoothed, ikOffset, Math.min(1, dt * 14));

    // Smooth non-snapping bone rotation interpolation
    const crouchHipBackZ = input.isCrouching && input.isGrounded && !input.isSeated && !input.isDriving && !input.doorPhase ? -0.070 : 0;
    this.hips.position.y = THREE.MathUtils.lerp(this.hips.position.y, hipTargetY + this.hipDropSmoothed, s);
    this.hips.position.z = THREE.MathUtils.lerp(this.hips.position.z, crouchHipBackZ, s);
    this.spine.rotation.x = THREE.MathUtils.lerp(this.spine.rotation.x, spineX, s);
    this.spine.rotation.y = THREE.MathUtils.lerp(this.spine.rotation.y, spineY, s);
    this.spine.rotation.z = THREE.MathUtils.lerp(this.spine.rotation.z, spineZ, s);

    // Subtle Look-At head tracking (strong counter-tilt while crouching so gaze stays level)
    const headPitchComp = input.isCrouching ? -0.80 : input.isDriving ? -0.14 : 0;
    const baseLookPitch = THREE.MathUtils.clamp(input.lookPitch, -0.35, 0.35);
    const targetHeadX = THREE.MathUtils.clamp(baseLookPitch + headPitchComp, input.isCrouching ? -1.02 : -0.5, 0.45);
    const targetHeadY = THREE.MathUtils.clamp(input.lookYaw, -0.75, 0.75);
    this.head.rotation.y = THREE.MathUtils.lerp(this.head.rotation.y, targetHeadY, s);
    this.head.rotation.x = THREE.MathUtils.lerp(this.head.rotation.x, targetHeadX, s);

    this.leftUpperLeg.rotation.x = THREE.MathUtils.lerp(this.leftUpperLeg.rotation.x, lHipX, s);
    this.leftUpperLeg.rotation.z = THREE.MathUtils.lerp(this.leftUpperLeg.rotation.z, lHipZ, s);
    this.rightUpperLeg.rotation.x = THREE.MathUtils.lerp(this.rightUpperLeg.rotation.x, rHipX, s);
    this.rightUpperLeg.rotation.z = THREE.MathUtils.lerp(this.rightUpperLeg.rotation.z, rHipZ, s);

    this.leftLowerLeg.rotation.x = THREE.MathUtils.lerp(this.leftLowerLeg.rotation.x, lKneeX, s);
    this.rightLowerLeg.rotation.x = THREE.MathUtils.lerp(this.rightLowerLeg.rotation.x, rKneeX, s);
    this.leftFoot.rotation.x = THREE.MathUtils.lerp(this.leftFoot.rotation.x, lFootX, s);
    this.rightFoot.rotation.x = THREE.MathUtils.lerp(this.rightFoot.rotation.x, rFootX, s);

    this.leftUpperArm.rotation.x = THREE.MathUtils.lerp(this.leftUpperArm.rotation.x, lArmX, s);
    this.leftUpperArm.rotation.z = THREE.MathUtils.lerp(this.leftUpperArm.rotation.z, lArmZ, s);
    this.rightUpperArm.rotation.x = THREE.MathUtils.lerp(this.rightUpperArm.rotation.x, rArmX, s);
    this.rightUpperArm.rotation.z = THREE.MathUtils.lerp(this.rightUpperArm.rotation.z, rArmZ, s);

    this.leftForearm.rotation.x = THREE.MathUtils.lerp(this.leftForearm.rotation.x, lElbowX, s);
    this.rightForearm.rotation.x = THREE.MathUtils.lerp(this.rightForearm.rotation.x, rElbowX, s);

    // Subtle steering wheel IK micro-tracking when seated in driver seat
    const lHandZ = input.isDriving && input.steeringGrips ? -input.strafeX * 0.45 : 0;
    const rHandZ = input.isDriving && input.steeringGrips ? -input.strafeX * 0.45 : 0;
    this.leftHand.rotation.z = THREE.MathUtils.lerp(this.leftHand.rotation.z, lHandZ, s);
    this.rightHand.rotation.z = THREE.MathUtils.lerp(this.rightHand.rotation.z, rHandZ, s);

    // Drive uploaded rigged GLB character (e.g. Ready Player Me without embedded clips)
    if (this.customAnimator) {
      this.customAnimator.applyPose(
        {
          hipDeltaY: hipTargetY - this.hipBaseY + this.hipDropSmoothed,
          spineX,
          spineY,
          spineZ,
          headX: targetHeadX,
          headY: targetHeadY,
          lArmX,
          lArmZ,
          rArmX,
          rArmZ,
          lElbowX,
          rElbowX,
          lHandZ,
          rHandZ,
          lHipX,
          lHipZ,
          rHipX,
          rHipZ,
          lKneeX,
          rKneeX,
          lFootX,
          rFootX,
        },
        s,
      );
    }
  }

  dispose(): void {
    if (this.customMixer) {
      this.customMixer.stopAllAction();
      if (this.customGlb) this.customMixer.uncacheRoot(this.customGlb);
      this.customMixer = undefined;
    }
    this.torsoMat.dispose();
    this.sleeveMat.dispose();
    this.pantsMat.dispose();
    this.shoeMat.dispose();
    this.nameSprite?.material.map?.dispose();
    this.nameSprite?.material.dispose();
  }

  private attachPistolMesh(): void {
    const gunMat = new THREE.MeshStandardMaterial({
      color: 0x1e242c,
      roughness: 0.34,
      metalness: 0.82,
    });
    const gripMat = new THREE.MeshStandardMaterial({
      color: 0x14171c,
      roughness: 0.8,
      metalness: 0.12,
    });
    const slide = new THREE.Mesh(new THREE.BoxGeometry(0.036, 0.044, 0.19), gunMat);
    slide.position.set(0, 0.025, 0.075);
    const frame = new THREE.Mesh(new THREE.BoxGeometry(0.032, 0.022, 0.16), gripMat);
    frame.position.set(0, -0.002, 0.062);
    const grip = new THREE.Mesh(new THREE.BoxGeometry(0.03, 0.095, 0.042), gripMat);
    grip.position.set(0, -0.046, 0.0);
    grip.rotation.x = 0.22;
    const barrel = new THREE.Mesh(new THREE.CylinderGeometry(0.009, 0.009, 0.055, 8), gunMat);
    barrel.rotation.x = Math.PI * 0.5;
    barrel.position.set(0, 0.026, 0.18);

    this.pistolGroup.add(slide, frame, grip, barrel);

    this.muzzlePoint.position.set(0, 0.026, 0.215);
    this.pistolGroup.add(this.muzzlePoint);

    const flashMat = new THREE.MeshBasicMaterial({
      color: 0xffd166,
      transparent: true,
      opacity: 0.92,
      depthWrite: false,
    });
    this.muzzleFlashMesh = new THREE.Mesh(new THREE.ConeGeometry(0.055, 0.18, 7), flashMat);
    this.muzzleFlashMesh.rotation.x = Math.PI * 0.5;
    this.muzzleFlashMesh.position.set(0, 0.026, 0.29);
    this.muzzleFlashMesh.visible = false;
    this.pistolGroup.add(this.muzzleFlashMesh);

    // Orient along forearm forward (+Z when arm is raised forward via rArmX ~ -PI/2)
    this.pistolGroup.position.set(0, -0.02, 0.02);
    this.pistolGroup.rotation.set(Math.PI * 0.5, 0, 0);
    this.pistolGroup.visible = false;
    this.rightHand.add(this.pistolGroup);
  }

  public setPistolEquipped(eq: boolean): void {
    this.pistolGroup.visible = eq;
    if (!eq && this.muzzleFlashMesh) {
      this.muzzleFlashMesh.visible = false;
      this.muzzleFlashTimer = 0;
    }
  }

  public flashMuzzle(): void {
    if (!this.muzzleFlashMesh) return;
    this.muzzleFlashMesh.visible = true;
    this.muzzleFlashMesh.rotation.z = Math.random() * Math.PI * 2;
    this.muzzleFlashTimer = 0.08;
  }

  public getMuzzleWorldPos(out: THREE.Vector3): THREE.Vector3 {
    this.root.updateWorldMatrix(true, true);
    return this.muzzlePoint.getWorldPosition(out);
  }
}
