import * as THREE from 'three';
import type { PBRTextureFactory } from '../assets/PBRTextureFactory.ts';
import type { PhysicsWorld } from '../physics/PhysicsWorld.ts';
import type { InteriorThemeId, VehicleLODOverride, VehicleModelId } from '../types.ts';
import {
  getDefaultSoundProfileForModel,
  type VehicleSoundProfileId,
} from '../audio/VehicleAudioSystem.ts';

export interface VehicleInstance {
  id: string;
  modelId: VehicleModelId;
  soundProfile: VehicleSoundProfileId;
  plate: string;
  root: THREE.Group;
  bodyTilt: THREE.Group;
  detailLod: THREE.LOD;
  lodLevel0: THREE.Group;
  lodLevel1: THREE.Group;
  lodLevel2: THREE.Group;
  paintMaterial: THREE.MeshPhysicalMaterial;
  interiorAccentMat: THREE.MeshStandardMaterial;
  interiorBaseMat: THREE.MeshStandardMaterial;
  headlightMat: THREE.MeshStandardMaterial;
  brakeLightMat: THREE.MeshStandardMaterial;
  leftSignalMat: THREE.MeshStandardMaterial;
  rightSignalMat: THREE.MeshStandardMaterial;
  sirenRedMat?: THREE.MeshStandardMaterial;
  sirenBlueMat?: THREE.MeshStandardMaterial;
  wheels: THREE.Group[]; // [FL, FR, RL, RR] steering/suspension pivot
  wheelSpinMeshes: THREE.Group[]; // rolling tire+rim mesh
  steeringWheel: THREE.Group;
  driverSeatLocal: THREE.Vector3;
  cockpitEyeLocal: THREE.Vector3;
  exitOffsetLocal: THREE.Vector3;
  wheelOffsets: THREE.Vector3[]; // rest hub offsets
  wheelRadius: number;
  length: number;
  width: number;

  // Dynamic physics state
  speed: number; // m/s signed
  steerAngle: number; // rad
  throttle: number;
  brake: number;
  headlightsOn: boolean;
  sirenOn: boolean;
  signalState: number; // -1 left, 0 off, 1 right
  yaw: number;
  pitch: number;
  roll: number;
  suspensionCompression: [number, number, number, number];
  driverSessionId: string;
  paintColor: string;
  interiorTheme: InteriorThemeId;
  customGlbGroup?: THREE.Group;
  customWheelHolder?: THREE.Group;
  customWheels?: {
    steerPivot: THREE.Group;
    spinPivot: THREE.Group;
    isFront: boolean;
    restY: number;
    radius: number;
  }[];
  customPaintMaterials?: (THREE.MeshStandardMaterial | THREE.MeshPhysicalMaterial)[];
  customHeadlightMats?: THREE.MeshStandardMaterial[];
  customBrakeLightMats?: THREE.MeshStandardMaterial[];
  customDoors?: { left?: THREE.Group; right?: THREE.Group };
  customInteriorGroup?: THREE.Group;
  customSteeringWheel?: THREE.Group;
  customDoorHandleLocal?: { left: THREE.Vector3; right: THREE.Vector3 };
  customStandOffsetLocal?: { left: THREE.Vector3; right: THREE.Vector3 };
  disposableGeos?: THREE.BufferGeometry[];
  customRoofMaxY?: number;
  customSeatLocal?: THREE.Vector3;
  customCockpitEyeLocal?: THREE.Vector3;
  customFloorY?: number;
  leftDoorAngle: number;
  leftDoorTarget: number;
  leftDoorCloseTimer: number;
  rightDoorAngle: number;
  rightDoorTarget: number;
  rightDoorCloseTimer: number;
}

const INTERIOR_THEMES: Record<InteriorThemeId, { base: number; accent: number }> = {
  obsidian_red: { base: 0x16181d, accent: 0x991b1b },
  tan_executive: { base: 0x261d17, accent: 0xa16207 },
  carbon_slate: { base: 0x111827, accent: 0x334155 },
};

function createSportsCoupeProfile(): THREE.Shape {
  // Side profile in XY plane (X = forward +Z axis after rotation, Y = height)
  const s = new THREE.Shape();
  s.moveTo(-2.22, 0.24); // rear bottom diffuser
  s.lineTo(-2.26, 0.56); // rear bumper lower
  s.quadraticCurveTo(-2.22, 0.92, -1.96, 1.02); // rear tail deck
  s.lineTo(-1.42, 1.04); // trunk lid
  s.quadraticCurveTo(-0.96, 1.38, -0.45, 1.42); // fastback rear glass
  s.lineTo(0.28, 1.42); // roof crown
  s.quadraticCurveTo(0.76, 1.36, 1.08, 0.99); // raked windshield
  s.quadraticCurveTo(1.62, 0.92, 2.08, 0.72); // sculpted low hood
  s.quadraticCurveTo(2.28, 0.62, 2.28, 0.36); // nose cone
  s.lineTo(2.14, 0.22); // front splitter lip
  s.lineTo(-2.22, 0.24);
  return s;
}

function buildForgedWheel(
  radius: number,
  width: number,
  tireMat: THREE.Material,
  alloyMat: THREE.Material,
  caliperMat: THREE.Material,
  rotorMat: THREE.Material,
): { pivot: THREE.Group; spin: THREE.Group } {
  const pivot = new THREE.Group();
  const spin = new THREE.Group();
  pivot.add(spin);

  // Outer rubber tire
  const tireGeo = new THREE.CylinderGeometry(radius, radius, width, 28, 1, false);
  tireGeo.rotateZ(Math.PI * 0.5);
  const tire = new THREE.Mesh(tireGeo, tireMat);
  tire.castShadow = true;
  tire.receiveShadow = true;
  spin.add(tire);

  // Outer lip ring
  const lipGeo = new THREE.TorusGeometry(radius * 0.69, radius * 0.065, 10, 26);
  lipGeo.rotateY(Math.PI * 0.5);
  const lipL = new THREE.Mesh(lipGeo, alloyMat);
  lipL.position.x = width * 0.44;
  spin.add(lipL);
  const lipR = lipL.clone();
  lipR.position.x = -width * 0.44;
  spin.add(lipR);

  // Dark inner barrel
  const barrelGeo = new THREE.CylinderGeometry(radius * 0.65, radius * 0.65, width * 0.88, 22);
  barrelGeo.rotateZ(Math.PI * 0.5);
  const barrel = new THREE.Mesh(
    barrelGeo,
    new THREE.MeshStandardMaterial({ color: 0x0f1115, roughness: 0.45, metalness: 0.85 }),
  );
  spin.add(barrel);

  // 10-spoke Y-pattern forged rim
  const spokeGeo = new THREE.BoxGeometry(0.032, radius * 0.64, 0.032);
  for (let i = 0; i < 10; i++) {
    const a = (i / 10) * Math.PI * 2;
    const spoke = new THREE.Mesh(spokeGeo, alloyMat);
    spoke.position.set(width * 0.4, Math.cos(a) * radius * 0.34, Math.sin(a) * radius * 0.34);
    spoke.rotation.x = a;
    spin.add(spoke);
    const spokeIn = spoke.clone();
    spokeIn.position.x = -width * 0.4;
    spin.add(spokeIn);
  }

  // Center lock hub
  const hubGeo = new THREE.CylinderGeometry(radius * 0.14, radius * 0.16, width * 0.94, 14);
  hubGeo.rotateZ(Math.PI * 0.5);
  spin.add(new THREE.Mesh(hubGeo, alloyMat));

  // Drilled brake rotor (rotates with wheel)
  const rotorGeo = new THREE.CylinderGeometry(radius * 0.5, radius * 0.5, 0.03, 20);
  rotorGeo.rotateZ(Math.PI * 0.5);
  const rotor = new THREE.Mesh(rotorGeo, rotorMat);
  rotor.position.x = 0.02;
  spin.add(rotor);

  // Painted brake caliper (attached to pivot so it does NOT spin with tire!)
  const caliper = new THREE.Mesh(new THREE.BoxGeometry(0.11, radius * 0.28, 0.13), caliperMat);
  caliper.position.set(0.03, radius * 0.14, -radius * 0.36);
  pivot.add(caliper);

  return { pivot, spin };
}

export class VehicleSystem {
  public vehicles = new Map<string, VehicleInstance>();
  private tex: PBRTextureFactory;
  private cubeCam?: THREE.CubeCamera;
  private cubeTarget?: THREE.WebGLCubeRenderTarget;
  private reflectionTick = 0;
  private lodOverride: VehicleLODOverride = 'auto';
  private readonly tmpWheelPos = new THREE.Vector3();
  private readonly upAxis = new THREE.Vector3(0, 1, 0);

  constructor(tex: PBRTextureFactory, isSoftwareGl: boolean) {
    this.tex = tex;
    if (!isSoftwareGl) {
      this.cubeTarget = new THREE.WebGLCubeRenderTarget(256, {
        generateMipmaps: true,
        minFilter: THREE.LinearMipmapLinearFilter,
        type: THREE.HalfFloatType,
      });
      this.cubeCam = new THREE.CubeCamera(0.6, 180, this.cubeTarget);
    }
  }

  spawnVehicle(
    id: string,
    modelId: VehicleModelId,
    plate: string,
    paintColor: string,
    interiorTheme: InteriorThemeId,
    x: number,
    y: number,
    z: number,
    yaw: number,
  ): VehicleInstance {
    const root = new THREE.Group();
    root.name = `Vehicle_${id}`;
    root.position.set(x, y, z);
    root.rotation.y = yaw;

    const bodyTilt = new THREE.Group();
    root.add(bodyTilt);

    // Real 3-tier THREE.LOD for exterior detail optimization on mid-range PC
    const detailLod = new THREE.LOD();
    const lodLevel0 = new THREE.Group();
    const lodLevel1 = new THREE.Group();
    const lodLevel2 = new THREE.Group();
    detailLod.addLevel(lodLevel0, 0);
    detailLod.addLevel(lodLevel1, 24);
    detailLod.addLevel(lodLevel2, 60);
    bodyTilt.add(detailLod);

    const tireSet = this.tex.getTireTread();
    const tireMat = new THREE.MeshStandardMaterial({
      map: tireSet.map,
      normalMap: tireSet.normalMap,
      roughnessMap: tireSet.roughnessMap,
      roughness: 0.92,
      metalness: 0.05,
    });
    const alloyMat = new THREE.MeshStandardMaterial({
      color: 0xd1d5db,
      roughness: 0.18,
      metalness: 0.96,
    });
    const carbonMat = new THREE.MeshStandardMaterial({
      color: 0x16191f,
      roughness: 0.28,
      metalness: 0.65,
    });
    const rotorMat = new THREE.MeshStandardMaterial({
      color: 0x94a3b8,
      roughness: 0.35,
      metalness: 0.92,
    });
    const caliperMat = new THREE.MeshStandardMaterial({
      color: modelId === 'gtr_hero' ? 0xdc2626 : 0xeab308,
      roughness: 0.3,
      metalness: 0.55,
    });

    const paintMaterial = new THREE.MeshPhysicalMaterial({
      color: new THREE.Color(paintColor),
      metalness: modelId === 'ambulance' ? 0.18 : 0.78,
      roughness: modelId === 'ambulance' ? 0.32 : 0.24,
      clearcoat: 1.0,
      clearcoatRoughness: 0.08,
      envMapIntensity: 0.92,
    });
    if (this.cubeTarget && modelId === 'gtr_hero') {
      paintMaterial.envMap = this.cubeTarget.texture;
    }

    const glassMat = new THREE.MeshPhysicalMaterial({
      color: 0x0f1b2b,
      metalness: 0.05,
      roughness: 0.05,
      transmission: 0.62,
      ior: 1.52,
      thickness: 0.08,
      transparent: true,
      opacity: 0.72,
      envMapIntensity: 0.95,
    });

    const th = INTERIOR_THEMES[interiorTheme] || INTERIOR_THEMES.obsidian_red;
    const leatherFb = this.tex.getLeatherFallback();
    const interiorBaseMat = new THREE.MeshStandardMaterial({
      color: th.base,
      map: leatherFb.map,
      normalMap: leatherFb.normalMap,
      normalScale: new THREE.Vector2(1.4, 1.4),
      roughnessMap: leatherFb.roughnessMap,
      metalnessMap: leatherFb.metalnessMap,
      aoMap: leatherFb.aoMap,
      aoMapIntensity: 0.75,
      roughness: 1.0,
      metalness: 1.0,
    });
    // Upgrade automatically to 6-channel photographic Nappa Perforated Leather PBR maps
    this.tex.bindPhotoMaterial('leather', interiorBaseMat);

    const interiorAccentMat = new THREE.MeshStandardMaterial({
      color: th.accent,
      normalMap: leatherFb.normalMap,
      normalScale: new THREE.Vector2(1.0, 1.0),
      roughness: 0.56,
      metalness: 0.12,
    });

    const headlightMat = new THREE.MeshStandardMaterial({
      color: 0xffffff,
      emissive: 0xeaf4ff,
      emissiveIntensity: 0.8,
      roughness: 0.15,
    });
    const brakeLightMat = new THREE.MeshStandardMaterial({
      color: 0x7f1d1d,
      emissive: 0xff1111,
      emissiveIntensity: 0.45,
      roughness: 0.2,
    });
    const leftSignalMat = new THREE.MeshStandardMaterial({
      color: 0x78350f,
      emissive: 0xf59e0b,
      emissiveIntensity: 0.0,
      roughness: 0.25,
    });
    const rightSignalMat = leftSignalMat.clone();

    let sirenRedMat: THREE.MeshStandardMaterial | undefined;
    let sirenBlueMat: THREE.MeshStandardMaterial | undefined;

    const steeringWheel = new THREE.Group();
    const plateTex = this.tex.makeLicensePlate(plate);
    const plateMat = new THREE.MeshStandardMaterial({ map: plateTex, roughness: 0.35, metalness: 0.2 });

    let wheelRadius = 0.35;
    let wheelOffsets: THREE.Vector3[] = [];
    let length = 4.55;
    let width = 1.98;
    let driverSeatLocal = new THREE.Vector3(0.42, 0.56, 0.12);
    let cockpitEyeLocal = new THREE.Vector3(0.42, 1.13, 0.06);
    let exitOffsetLocal = new THREE.Vector3(1.55, 0.0, 0.0);

    if (modelId === 'gtr_hero') {
      // Sculpted aerodynamic Hero Sports Coupe body
      const profile = createSportsCoupeProfile();
      const bodyGeo = new THREE.ExtrudeGeometry(profile, {
        depth: 1.72,
        bevelEnabled: true,
        bevelSegments: 4,
        steps: 1,
        bevelSize: 0.12,
        bevelThickness: 0.12,
      });
      bodyGeo.translate(0, 0, -0.86);
      // Map Extrude X -> +Z (forward), Extrude Z -> +X (right/left)
      bodyGeo.rotateY(-Math.PI * 0.5);
      bodyGeo.computeVertexNormals();
      const shell = new THREE.Mesh(bodyGeo, paintMaterial);
      shell.castShadow = true;
      shell.receiveShadow = true;
      bodyTilt.add(shell);

      // Front splitter, side skirts, rear diffuser & quad exhaust (LOD0 full detail)
      const splitter = new THREE.Mesh(new THREE.BoxGeometry(1.94, 0.07, 0.55), carbonMat);
      splitter.position.set(0, 0.22, 2.08);
      lodLevel0.add(splitter);
      const skirtL = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.09, 2.25), carbonMat);
      skirtL.position.set(0.96, 0.23, 0.0);
      lodLevel0.add(skirtL);
      const skirtR = skirtL.clone();
      skirtR.position.x = -0.96;
      lodLevel0.add(skirtR);
      const diffuser = new THREE.Mesh(new THREE.BoxGeometry(1.76, 0.2, 0.45), carbonMat);
      diffuser.position.set(0, 0.26, -2.14);
      lodLevel0.add(diffuser);
      // Vertical rear diffuser aero fins
      for (const dfx of [-0.36, -0.18, 0.0, 0.18, 0.36]) {
        const fin = new THREE.Mesh(new THREE.BoxGeometry(0.025, 0.18, 0.36), carbonMat);
        fin.position.set(dfx, 0.25, -2.22);
        lodLevel0.add(fin);
      }
      for (const ex of [-0.66, -0.5, 0.5, 0.66]) {
        const tip = new THREE.Mesh(
          new THREE.CylinderGeometry(0.052, 0.052, 0.22, 16),
          alloyMat,
        );
        tip.rotation.x = Math.PI * 0.5;
        tip.position.set(ex, 0.27, -2.35);
        lodLevel0.add(tip);
        const bore = new THREE.Mesh(
          new THREE.CylinderGeometry(0.04, 0.04, 0.04, 12),
          new THREE.MeshBasicMaterial({ color: 0x050507 }),
        );
        bore.rotation.x = Math.PI * 0.5;
        bore.position.set(ex, 0.27, -2.45);
        lodLevel0.add(bore);
      }

      // Front honeycomb air intake grille + dual hood extractor vents
      const grilleFrame = new THREE.Mesh(new THREE.BoxGeometry(1.16, 0.22, 0.08), alloyMat);
      grilleFrame.position.set(0, 0.44, 2.27);
      lodLevel0.add(grilleFrame);
      const grilleCore = new THREE.Mesh(new THREE.BoxGeometry(1.1, 0.18, 0.1), carbonMat);
      grilleCore.position.set(0, 0.44, 2.275);
      lodLevel0.add(grilleCore);
      for (let gx = -0.44; gx <= 0.44; gx += 0.11) {
        const slat = new THREE.Mesh(new THREE.BoxGeometry(0.015, 0.16, 0.04), alloyMat);
        slat.position.set(gx, 0.44, 2.31);
        lodLevel0.add(slat);
      }
      for (const vx of [-0.46, 0.46]) {
        const vent = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.03, 0.34), carbonMat);
        vent.position.set(vx, 0.87, 1.48);
        vent.rotation.x = 0.28;
        lodLevel0.add(vent);
      }

      // Sculpted widebody wheel-arch flare trims (4 corners)
      const flareGeo = new THREE.TorusGeometry(0.41, 0.042, 8, 18, Math.PI * 1.1);
      flareGeo.rotateY(Math.PI * 0.5);
      for (const [fx, fz] of [[0.97, 1.42], [-0.97, 1.42], [0.99, -1.32], [-0.99, -1.32]]) {
        const flare = new THREE.Mesh(flareGeo, carbonMat);
        flare.position.set(fx, 0.35, fz);
        flare.rotation.x = -0.15;
        lodLevel0.add(flare);
      }

      // Carbon GT Rear Wing Spoiler (shared in LOD0 & simplified in LOD1)
      const wing = new THREE.Mesh(new THREE.BoxGeometry(1.88, 0.05, 0.34), carbonMat);
      wing.position.set(0, 1.24, -2.06);
      wing.rotation.x = 0.1;
      wing.castShadow = true;
      lodLevel0.add(wing);
      for (const px of [-0.56, 0.56]) {
        const strut = new THREE.Mesh(new THREE.BoxGeometry(0.05, 0.3, 0.16), carbonMat);
        strut.position.set(px, 1.09, -2.02);
        lodLevel0.add(strut);
        const endplate = new THREE.Mesh(new THREE.BoxGeometry(0.025, 0.24, 0.42), carbonMat);
        endplate.position.set(px > 0 ? 0.94 : -0.94, 1.24, -2.06);
        lodLevel0.add(endplate);
      }

      // LOD1 medium silhouette proxy (wing + lower aero skirt block)
      const wingL1 = wing.clone();
      lodLevel1.add(wingL1);
      const diffL1 = diffuser.clone();
      lodLevel1.add(diffL1);

      // LOD2 far proxy (minimal silhouette bar offset slightly to avoid z-fighting with primary shell)
      const proxyL2 = new THREE.Mesh(new THREE.BoxGeometry(1.78, 0.56, 3.8), carbonMat);
      proxyL2.position.set(0, 0.52, 0);
      lodLevel2.add(proxyL2);

      // Flared tinted windshield & panoramic side windows (dark greenhouse wrap)
      const greenhouse = new THREE.Mesh(new THREE.BoxGeometry(1.64, 0.44, 1.65), glassMat);
      greenhouse.position.set(0, 1.15, -0.05);
      bodyTilt.add(greenhouse);
      const carbonRoof = new THREE.Mesh(new THREE.BoxGeometry(1.48, 0.06, 0.92), carbonMat);
      carbonRoof.position.set(0, 1.48, -0.1);
      bodyTilt.add(carbonRoof);

      // Wing mirrors with reflective mirror glass faces
      const mirrorGlassMat = new THREE.MeshStandardMaterial({
        color: 0xe2e8f0,
        metalness: 1.0,
        roughness: 0.04,
        envMapIntensity: 2.0,
      });
      for (const s of [-1, 1]) {
        const arm = new THREE.Mesh(new THREE.BoxGeometry(0.22, 0.05, 0.09), carbonMat);
        arm.position.set(s * 0.98, 0.98, 0.72);
        lodLevel0.add(arm);
        const cap = new THREE.Mesh(new THREE.BoxGeometry(0.2, 0.11, 0.14), paintMaterial);
        cap.position.set(s * 1.06, 1.0, 0.68);
        lodLevel0.add(cap);
        const glassPane = new THREE.Mesh(new THREE.PlaneGeometry(0.16, 0.085), mirrorGlassMat);
        glassPane.position.set(s * 1.06, 1.0, 0.605);
        glassPane.rotation.y = Math.PI;
        lodLevel0.add(glassPane);
      }

      // Recessed LED Projector Headlights w/ chrome bezels + Taillights + Signals
      for (const s of [-1, 1]) {
        const bezel = new THREE.Mesh(new THREE.BoxGeometry(0.5, 0.15, 0.12), alloyMat);
        bezel.position.set(s * 0.68, 0.64, 2.22);
        lodLevel0.add(bezel);
        const hl = new THREE.Mesh(new THREE.BoxGeometry(0.44, 0.11, 0.14), headlightMat);
        hl.position.set(s * 0.68, 0.64, 2.24);
        bodyTilt.add(hl);
        for (const ox of [-0.1, 0.1]) {
          const lens = new THREE.Mesh(new THREE.SphereGeometry(0.036, 10, 10), alloyMat);
          lens.position.set(s * 0.68 + ox, 0.64, 2.295);
          lodLevel0.add(lens);
        }

        const tl = new THREE.Mesh(new THREE.BoxGeometry(0.56, 0.11, 0.1), brakeLightMat);
        tl.position.set(s * 0.62, 0.76, -2.26);
        bodyTilt.add(tl);

        const sig = new THREE.Mesh(
          new THREE.BoxGeometry(0.18, 0.07, 0.08),
          s > 0 ? leftSignalMat : rightSignalMat,
        );
        sig.position.set(s * 0.82, 0.63, 2.22);
        bodyTilt.add(sig);
      }

      // Front & rear license plates
      const rearPlate = new THREE.Mesh(new THREE.PlaneGeometry(0.52, 0.14), plateMat);
      rearPlate.rotation.y = Math.PI;
      rearPlate.position.set(0, 0.52, -2.39);
      bodyTilt.add(rearPlate);
      const frontPlate = new THREE.Mesh(new THREE.PlaneGeometry(0.52, 0.14), plateMat);
      frontPlate.position.set(0, 0.36, 2.41);
      bodyTilt.add(frontPlate);

      wheelRadius = 0.35;
      wheelOffsets = [
        new THREE.Vector3(0.92, wheelRadius, 1.42),
        new THREE.Vector3(-0.92, wheelRadius, 1.42),
        new THREE.Vector3(0.94, wheelRadius, -1.32),
        new THREE.Vector3(-0.94, wheelRadius, -1.32),
      ];
    } else if (modelId === 'police_cruiser') {
      length = 4.8;
      width = 1.96;
      const lower = new THREE.Mesh(new THREE.BoxGeometry(1.92, 0.62, 4.75), paintMaterial);
      lower.position.set(0, 0.6, 0);
      lower.castShadow = true;
      lower.receiveShadow = true;
      bodyTilt.add(lower);

      // White civic door stripe
      const doorBand = new THREE.Mesh(
        new THREE.BoxGeometry(1.95, 0.38, 1.95),
        new THREE.MeshStandardMaterial({ color: 0xf1f5f9, roughness: 0.25, metalness: 0.2 }),
      );
      doorBand.position.set(0, 0.64, -0.05);
      bodyTilt.add(doorBand);

      const cabin = new THREE.Mesh(new THREE.BoxGeometry(1.72, 0.56, 2.15), glassMat);
      cabin.position.set(0, 1.18, -0.15);
      bodyTilt.add(cabin);
      const roof = new THREE.Mesh(new THREE.BoxGeometry(1.7, 0.1, 2.05), paintMaterial);
      roof.position.set(0, 1.48, -0.15);
      roof.castShadow = true;
      bodyTilt.add(roof);

      // Push bumper bar
      const pushbar = new THREE.Mesh(new THREE.BoxGeometry(1.15, 0.42, 0.16), carbonMat);
      pushbar.position.set(0, 0.58, 2.45);
      bodyTilt.add(pushbar);

      // Flashing Police Red/Blue Lightbar
      sirenRedMat = new THREE.MeshStandardMaterial({
        color: 0xef4444,
        emissive: 0xff1111,
        emissiveIntensity: 0.25,
        roughness: 0.15,
      });
      sirenBlueMat = new THREE.MeshStandardMaterial({
        color: 0x2563eb,
        emissive: 0x2266ff,
        emissiveIntensity: 0.25,
        roughness: 0.15,
      });
      const barBase = new THREE.Mesh(new THREE.BoxGeometry(1.22, 0.1, 0.28), carbonMat);
      barBase.position.set(0, 1.58, -0.05);
      bodyTilt.add(barBase);
      const lBar = new THREE.Mesh(new THREE.BoxGeometry(0.48, 0.11, 0.24), sirenRedMat);
      lBar.position.set(0.32, 1.65, -0.05);
      bodyTilt.add(lBar);
      const rBar = new THREE.Mesh(new THREE.BoxGeometry(0.48, 0.11, 0.24), sirenBlueMat);
      rBar.position.set(-0.32, 1.65, -0.05);
      bodyTilt.add(rBar);

      for (const s of [-1, 1]) {
        const hl = new THREE.Mesh(new THREE.BoxGeometry(0.38, 0.14, 0.08), headlightMat);
        hl.position.set(s * 0.66, 0.68, 2.38);
        bodyTilt.add(hl);
        const tl = new THREE.Mesh(new THREE.BoxGeometry(0.42, 0.14, 0.08), brakeLightMat);
        tl.position.set(s * 0.68, 0.72, -2.38);
        bodyTilt.add(tl);
      }

      const rearPlate = new THREE.Mesh(new THREE.PlaneGeometry(0.56, 0.15), plateMat);
      rearPlate.rotation.y = Math.PI;
      rearPlate.position.set(0, 0.54, -2.39);
      bodyTilt.add(rearPlate);

      wheelRadius = 0.36;
      wheelOffsets = [
        new THREE.Vector3(0.9, wheelRadius, 1.48),
        new THREE.Vector3(-0.9, wheelRadius, 1.48),
        new THREE.Vector3(0.9, wheelRadius, -1.42),
        new THREE.Vector3(-0.9, wheelRadius, -1.42),
      ];
      driverSeatLocal = new THREE.Vector3(0.44, 0.62, 0.1);
      cockpitEyeLocal = new THREE.Vector3(0.44, 1.24, 0.08);
    } else {
      // RS Nusantara Ambulance
      length = 5.4;
      width = 2.12;
      const cab = new THREE.Mesh(new THREE.BoxGeometry(2.02, 1.55, 1.85), paintMaterial);
      cab.position.set(0, 1.12, 1.65);
      cab.castShadow = true;
      bodyTilt.add(cab);

      const box = new THREE.Mesh(new THREE.BoxGeometry(2.14, 2.05, 3.35), paintMaterial);
      box.position.set(0, 1.48, -0.95);
      box.castShadow = true;
      box.receiveShadow = true;
      bodyTilt.add(box);

      const stripeMat = new THREE.MeshStandardMaterial({ color: 0x0d9488, roughness: 0.3 });
      const stripe = new THREE.Mesh(new THREE.BoxGeometry(2.18, 0.28, 3.38), stripeMat);
      stripe.position.set(0, 1.05, -0.95);
      bodyTilt.add(stripe);

      const redStripeMat = new THREE.MeshStandardMaterial({ color: 0xdc2626, roughness: 0.3 });
      const redLine = new THREE.Mesh(new THREE.BoxGeometry(2.18, 0.12, 3.38), redStripeMat);
      redLine.position.set(0, 1.28, -0.95);
      bodyTilt.add(redLine);

      const windshield = new THREE.Mesh(new THREE.BoxGeometry(1.88, 0.72, 0.12), glassMat);
      windshield.position.set(0, 1.42, 2.55);
      bodyTilt.add(windshield);

      sirenRedMat = new THREE.MeshStandardMaterial({
        color: 0xef4444,
        emissive: 0xff2222,
        emissiveIntensity: 0.3,
      });
      sirenBlueMat = new THREE.MeshStandardMaterial({
        color: 0xf8fafc,
        emissive: 0xffffff,
        emissiveIntensity: 0.25,
      });
      const lightbar = new THREE.Mesh(new THREE.BoxGeometry(1.5, 0.16, 0.32), sirenRedMat);
      lightbar.position.set(0, 2.56, 0.6);
      bodyTilt.add(lightbar);

      for (const s of [-1, 1]) {
        const hl = new THREE.Mesh(new THREE.BoxGeometry(0.38, 0.18, 0.08), headlightMat);
        hl.position.set(s * 0.74, 0.76, 2.6);
        bodyTilt.add(hl);
        const tl = new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.55, 0.08), brakeLightMat);
        tl.position.set(s * 0.9, 1.02, -2.65);
        bodyTilt.add(tl);
      }

      const rearPlate = new THREE.Mesh(new THREE.PlaneGeometry(0.56, 0.15), plateMat);
      rearPlate.rotation.y = Math.PI;
      rearPlate.position.set(0, 0.56, -2.65);
      bodyTilt.add(rearPlate);

      wheelRadius = 0.4;
      wheelOffsets = [
        new THREE.Vector3(0.98, wheelRadius, 1.72),
        new THREE.Vector3(-0.98, wheelRadius, 1.72),
        new THREE.Vector3(0.98, wheelRadius, -1.55),
        new THREE.Vector3(-0.98, wheelRadius, -1.55),
      ];
      driverSeatLocal = new THREE.Vector3(0.52, 0.92, 1.48);
      cockpitEyeLocal = new THREE.Vector3(0.52, 1.56, 1.62);
      exitOffsetLocal = new THREE.Vector3(1.75, 0.0, 1.4);
    }

    // Shared Detailed Cockpit Interior (Dashboard, Gauges, Seats, Center Console, Rotating Steering Wheel)
    const dash = new THREE.Mesh(new THREE.BoxGeometry(1.52, 0.28, 0.45), interiorBaseMat);
    dash.position.set(0, driverSeatLocal.y + 0.36, driverSeatLocal.z + 0.58);
    bodyTilt.add(dash);
    const gaugeScreen = new THREE.Mesh(
      new THREE.PlaneGeometry(0.32, 0.12),
      new THREE.MeshBasicMaterial({ color: 0x38bdf8 }),
    );
    gaugeScreen.rotation.y = Math.PI;
    gaugeScreen.position.set(driverSeatLocal.x, driverSeatLocal.y + 0.4, driverSeatLocal.z + 0.35);
    bodyTilt.add(gaugeScreen);

    // Steering wheel rim + spokes (rotates around local Z)
    steeringWheel.position.set(driverSeatLocal.x, driverSeatLocal.y + 0.35, driverSeatLocal.z + 0.32);
    const swRim = new THREE.Mesh(new THREE.TorusGeometry(0.165, 0.022, 8, 22), interiorBaseMat);
    steeringWheel.add(swRim);
    const swTopMark = new THREE.Mesh(new THREE.BoxGeometry(0.03, 0.04, 0.03), interiorAccentMat);
    swTopMark.position.y = 0.165;
    steeringWheel.add(swTopMark);
    const swSpoke = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.03, 0.02), alloyMat);
    steeringWheel.add(swSpoke);
    bodyTilt.add(steeringWheel);

    // Front bucket seats
    for (const sx of [-driverSeatLocal.x, driverSeatLocal.x]) {
      const seatBase = new THREE.Mesh(new THREE.BoxGeometry(0.48, 0.14, 0.48), interiorAccentMat);
      seatBase.position.set(sx, driverSeatLocal.y - 0.12, driverSeatLocal.z);
      bodyTilt.add(seatBase);
      const seatBack = new THREE.Mesh(new THREE.BoxGeometry(0.46, 0.62, 0.12), interiorAccentMat);
      seatBack.position.set(sx, driverSeatLocal.y + 0.18, driverSeatLocal.z - 0.2);
      seatBack.rotation.x = -0.18;
      bodyTilt.add(seatBack);
    }

    // Build 4 Forged Wheels
    const wheels: THREE.Group[] = [];
    const wheelSpinMeshes: THREE.Group[] = [];
    for (const off of wheelOffsets) {
      const { pivot, spin } = buildForgedWheel(
        wheelRadius,
        modelId === 'gtr_hero' ? 0.28 : 0.24,
        tireMat,
        alloyMat,
        caliperMat,
        rotorMat,
      );
      pivot.position.copy(off);
      if (off.x < 0) pivot.scale.x = -1;
      root.add(pivot);
      wheels.push(pivot);
      wheelSpinMeshes.push(spin);
    }

    const inst: VehicleInstance = {
      id,
      modelId,
      soundProfile: getDefaultSoundProfileForModel(modelId),
      plate,
      root,
      bodyTilt,
      detailLod,
      lodLevel0,
      lodLevel1,
      lodLevel2,
      paintMaterial,
      interiorAccentMat,
      interiorBaseMat,
      headlightMat,
      brakeLightMat,
      leftSignalMat,
      rightSignalMat,
      sirenRedMat,
      sirenBlueMat,
      wheels,
      wheelSpinMeshes,
      steeringWheel,
      driverSeatLocal,
      cockpitEyeLocal,
      exitOffsetLocal,
      wheelOffsets,
      wheelRadius,
      length,
      width,
      speed: 0,
      steerAngle: 0,
      throttle: 0,
      brake: 0,
      headlightsOn: false,
      sirenOn: false,
      signalState: 0,
      yaw,
      pitch: 0,
      roll: 0,
      suspensionCompression: [0, 0, 0, 0],
      driverSessionId: '',
      paintColor,
      interiorTheme,
      leftDoorAngle: 0,
      leftDoorTarget: 0,
      leftDoorCloseTimer: 0,
      rightDoorAngle: 0,
      rightDoorTarget: 0,
      rightDoorCloseTimer: 0,
    };

    this.vehicles.set(id, inst);
    return inst;
  }

  /** Sets manual LOD override ('auto' | 0 | 1 | 2) for QC studio testing. */
  setLODOverride(mode: VehicleLODOverride): void {
    this.lodOverride = mode;
  }

  /** Updates the sound synthesis profile for a spawned vehicle instance. */
  setSoundProfile(id: string, profile: VehicleSoundProfileId): void {
    const v = this.vehicles.get(id);
    if (!v) return;
    v.soundProfile = profile;
  }

  /** Updates LOD visibility according to camera distance or active QC override, returns hero active LOD level. */
  updateLODs(camera: THREE.Camera): number {
    let heroLod = 0;
    this.vehicles.forEach((v) => {
      if (this.lodOverride === 'auto') {
        v.detailLod.autoUpdate = true;
        v.detailLod.update(camera);
        const lv = v.detailLod.getCurrentLevel();
        if (v.id === 'gtr_hero_1') heroLod = lv;
      } else {
        v.detailLod.autoUpdate = false;
        v.lodLevel0.visible = this.lodOverride === 0;
        v.lodLevel1.visible = this.lodOverride === 1;
        v.lodLevel2.visible = this.lodOverride === 2;
        if (v.id === 'gtr_hero_1') heroLod = this.lodOverride;
      }
    });
    return heroLod;
  }

  /** Updates local CubeCamera reflections on Hero Sports Coupe periodically (real-time clearcoat mirror). */
  refreshHeroReflections(renderer: THREE.WebGLRenderer, scene: THREE.Scene): void {
    if (!this.cubeCam || !this.cubeTarget) return;
    this.reflectionTick++;
    if (this.reflectionTick % 20 !== 1) return;
    const hero = this.vehicles.get('gtr_hero_1');
    if (!hero) return;
    hero.root.visible = false;
    this.cubeCam.position.set(hero.root.position.x, hero.root.position.y + 1.15, hero.root.position.z);
    this.cubeCam.update(renderer, scene);
    hero.root.visible = true;
  }

  applyPaintAndTheme(id: string, paintColor: string, interiorTheme: InteriorThemeId): void {
    const v = this.vehicles.get(id);
    if (!v) return;
    v.paintColor = paintColor;
    v.interiorTheme = interiorTheme;
    v.paintMaterial.color.set(paintColor);
    if (v.customPaintMaterials && v.customPaintMaterials.length > 0) {
      v.customPaintMaterials.forEach((m) => {
        m.color.set(paintColor);
        m.needsUpdate = true;
      });
    }
    const th = INTERIOR_THEMES[interiorTheme] || INTERIOR_THEMES.obsidian_red;
    v.interiorBaseMat.color.setHex(th.base);
    v.interiorAccentMat.color.setHex(th.accent);
  }

  /**
   * Replaces a vehicle's visual body mesh with a user-dropped Meshy/Sketchfab GLB asset,
   * automatically binding body paint materials, headlights/taillights, and re-pivoting
   * the 4 wheel nodes into centered hub steering+spin pivots.
   */
  attachCustomGLB(id: string, glbRoot: THREE.Group): void {
    const v = this.vehicles.get(id);
    if (!v) return;
    this.detachCustomGLB(id);

    v.bodyTilt.visible = false;
    v.wheels.forEach((w) => (w.visible = false));

    const customPaintMaterials: (THREE.MeshStandardMaterial | THREE.MeshPhysicalMaterial)[] = [];
    const customHeadlightMats: THREE.MeshStandardMaterial[] = [];
    const customBrakeLightMats: THREE.MeshStandardMaterial[] = [];
    const seenMats = new Set<THREE.Material>();

    // Clone/prepare materials for paint tinting, clearcoat reflections, headlights, and taillights
    glbRoot.traverse((obj) => {
      if (!(obj as THREE.Mesh).isMesh) return;
      const mesh = obj as THREE.Mesh;
      const mats = Array.isArray(mesh.material) ? mesh.material : [mesh.material];
      mats.forEach((m) => {
        if (!m) return;
        const name = (m.name || '').toLowerCase();

        // Hide baked flat shadow plane under car (check BEFORE seenMats so ALL shadow meshes hide!)
        if (name === 'shadow') {
          mesh.visible = false;
          return;
        }
        if (seenMats.has(m)) return;
        seenMats.add(m);
        const std = m as THREE.MeshStandardMaterial;

        if (
          name === 'material' ||
          name.includes('chassis_paint') ||
          name.includes('carpaint') ||
          name === 'body' ||
          name === 'paint'
        ) {
          std.color.set(v.paintColor);
          std.metalness = Math.max(std.metalness ?? 0, 0.72);
          std.roughness = Math.min(std.roughness ?? 0.4, 0.28);
          std.envMapIntensity = 0.92;
          if ((std as THREE.MeshPhysicalMaterial).isMeshPhysicalMaterial) {
            const phys = std as THREE.MeshPhysicalMaterial;
            phys.clearcoat = 1.0;
            phys.clearcoatRoughness = 0.08;
          }
          if (this.cubeTarget && v.modelId === 'gtr_hero') {
            std.envMap = this.cubeTarget.texture;
          }
          customPaintMaterials.push(std);
        } else if (name === 'light' || name.includes('headlight') || name.includes('drl')) {
          std.emissive = new THREE.Color(0xeaf4ff);
          std.emissiveIntensity = v.headlightsOn ? 1.85 : 0.08;
          customHeadlightMats.push(std);
        } else if (name === 'glass_red' || name.includes('taillight') || name.includes('brakelight')) {
          std.emissive = new THREE.Color(0xff1414);
          std.emissiveIntensity = 0.12;
          customBrakeLightMats.push(std);
        } else if (name.includes('glass') || name.includes('mirror')) {
          std.envMapIntensity = 0.95;
          // Soften overly opaque tinted glass (e.g. Sketchfab 0.79 black glass) so cabin interior & road stay visible
          if (name.includes('tint') && std.transparent) {
            std.opacity = Math.min(std.opacity ?? 0.5, 0.38);
          }
          if (this.cubeTarget && v.modelId === 'gtr_hero') {
            std.envMap = this.cubeTarget.texture;
          }
        } else {
          // Prevent non-emissive car parts (logos, leather, trim, chrome) from glowing under bloom
          std.envMapIntensity = Math.min(std.envMapIntensity ?? 1, 0.72);
          if (!/(led|screen|lamp|blinker|indicator|signal|turn|tail)/i.test(name)) {
            std.emissiveIntensity = 0;
          }
        }
        std.needsUpdate = true;
      });
    });

    // Temporarily place v.root at identity so world-space AABBs for wheels/roof/doors are exact at any yaw/tilt
    const savedPos = v.root.position.clone();
    const savedQuat = v.root.quaternion.clone();
    const savedRot = v.root.rotation.clone();
    v.root.position.set(0, 0, 0);
    v.root.rotation.set(0, 0, 0);
    v.root.quaternion.identity();
    v.customGlbGroup = glbRoot;
    v.root.add(glbRoot);
    v.root.updateMatrixWorld(true);

    // Detect & re-pivot 4 wheels (+ matching brake calipers) into centered hub pivots in v.root space
    const wheelPatterns: { re: RegExp; brakeRe: RegExp; isFront: boolean }[] = [
      { re: /^(DEF-Wheel\.Ft\.L|Wheel_FL)/i, brakeRe: /^(DEF-WheelBrake\.Ft\.L|Brake_FL)/i, isFront: true },
      { re: /^(DEF-Wheel\.Ft\.R|Wheel_FR)/i, brakeRe: /^(DEF-WheelBrake\.Ft\.R|Brake_FR)/i, isFront: true },
      { re: /^(DEF-Wheel\.Bk\.L|Wheel_RL)/i, brakeRe: /^(DEF-WheelBrake\.Bk\.L|Brake_RL)/i, isFront: false },
      { re: /^(DEF-Wheel\.Bk\.R|Wheel_RR)/i, brakeRe: /^(DEF-WheelBrake\.Bk\.R|Brake_RR)/i, isFront: false },
    ];

    const allNodes: THREE.Object3D[] = [];
    glbRoot.traverse((obj) => allNodes.push(obj));

    const wheelHolder = new THREE.Group();
    wheelHolder.name = 'CustomWheelHolder';
    v.root.add(wheelHolder);
    v.root.updateMatrixWorld(true);

    const customWheels: NonNullable<VehicleInstance['customWheels']> = [];
    for (const pat of wheelPatterns) {
      const wheelNode = allNodes.find((n) => pat.re.test(n.name));
      if (!wheelNode) continue;

      const worldBox = new THREE.Box3().setFromObject(wheelNode);
      if (worldBox.isEmpty()) continue;
      const worldCenter = worldBox.getCenter(new THREE.Vector3());
      const worldSize = worldBox.getSize(new THREE.Vector3());
      const radius = Math.max(0.22, worldSize.y * 0.5);

      // Convert world hub center into v.root local coordinates (aligned with v.root axes!)
      const localCenter = v.root.worldToLocal(worldCenter.clone());

      const steerPivot = new THREE.Group();
      steerPivot.position.copy(localCenter);
      const spinPivot = new THREE.Group();
      steerPivot.add(spinPivot);
      wheelHolder.add(steerPivot);
      wheelHolder.updateMatrixWorld(true);

      // Preserve exact world placement while re-parenting wheel into spin pivot
      spinPivot.attach(wheelNode);

      // Attach matching brake caliper/rotor to steerPivot so front calipers turn without spinning
      const brakeNode = allNodes.find((n) => pat.brakeRe.test(n.name));
      if (brakeNode) {
        steerPivot.attach(brakeNode);
      }

      customWheels.push({
        steerPivot,
        spinPivot,
        isFront: pat.isFront,
        restY: localCenter.y,
        radius,
      });
    }

    // Auto-measure real roof height, cabin floor/sill height & cabin center
    const glbBounds = new THREE.Box3().setFromObject(glbRoot);
    const roofBox = new THREE.Box3();
    const sillBox = new THREE.Box3();
    const doorMeasureBox = new THREE.Box3();
    let hasEmbeddedInterior = false;
    allNodes.forEach((n) => {
      const nm = n.name || '';
      if (/^Roof(1|2)(\.\d+)?(_\d+)?$/i.test(nm)) {
        roofBox.expandByObject(n);
      }
      if (/panelunderdoor|floorsill|rocker|underbody/i.test(nm)) {
        sillBox.expandByObject(n);
      }
      if (/^door(_\d+)?$|^door[._ -]?(l|r|left|right|fl|fr)/i.test(nm)) {
        doorMeasureBox.expandByObject(n);
      }
      if (/(seat|steering|dashboard|cockpit|interior|console|cabin)/i.test(nm)) {
        hasEmbeddedInterior = true;
      }
    });

    const fullSize = glbBounds.getSize(new THREE.Vector3());
    const measureBox = !roofBox.isEmpty() ? roofBox : glbBounds;
    const minInRoot = v.root.worldToLocal(measureBox.min.clone());
    const maxInRoot = v.root.worldToLocal(measureBox.max.clone());
    const roofMaxY = Math.max(minInRoot.y, maxInRoot.y);
    const roofCenterZ = (minInRoot.z + maxInRoot.z) * 0.5;
    const doorMin = !doorMeasureBox.isEmpty()
      ? v.root.worldToLocal(doorMeasureBox.min.clone())
      : null;
    const doorMax = !doorMeasureBox.isEmpty()
      ? v.root.worldToLocal(doorMeasureBox.max.clone())
      : null;
    const floorY = !sillBox.isEmpty()
      ? THREE.MathUtils.clamp(v.root.worldToLocal(sillBox.min.clone()).y + 0.025, 0.19, 0.52)
      : doorMin
        ? THREE.MathUtils.clamp(doorMin.y - 0.06, 0.19, 0.52)
        : 0.21;

    // Seat position tuned so head clears roof AND feet stay strictly above floorY (no clipping through car bottom!)
    const isLowCoupe = roofMaxY < 1.42;
    const seatedHeadOffset = isLowCoupe ? 1.21 : 1.33;
    const minSeatRootY = floorY - (isLowCoupe ? 0.25 : 0.34);
    const targetHeadTopY = Math.max(1.06, roofMaxY - 0.13);
    const seatRootY = Math.max(minSeatRootY, targetHeadTopY - seatedHeadOffset);
    const halfCabinW = doorMax
      ? THREE.MathUtils.clamp(Math.abs(doorMax.x) - 0.24, 0.62, 0.88)
      : THREE.MathUtils.clamp(fullSize.x * 0.36, 0.62, 0.88);
    const seatX = Math.min(v.driverSeatLocal.x, halfCabinW * 0.56);
    const seatZ = THREE.MathUtils.clamp(
      !roofBox.isEmpty() ? roofCenterZ + 0.08 : v.driverSeatLocal.z - 0.22,
      -0.46,
      0.04,
    );

    v.customRoofMaxY = roofMaxY;
    v.customFloorY = floorY;
    v.customSeatLocal = new THREE.Vector3(seatX, seatRootY, seatZ);
    v.customCockpitEyeLocal = new THREE.Vector3(
      seatX,
      THREE.MathUtils.clamp(roofMaxY - 0.22, floorY + 0.72, roofMaxY - 0.16),
      seatZ + 0.12,
    );

    // Exact door handle & stand-beside-door anchors for character enter/exit choreography
    const outerHalfX = doorMax
      ? Math.max(0.86, Math.abs(doorMax.x))
      : Math.max(0.92, fullSize.x * 0.48);
    const handleZ = doorMin && doorMax ? THREE.MathUtils.lerp(doorMin.z, doorMax.z, 0.24) : seatZ - 0.28;
    const handleY = doorMin && doorMax ? THREE.MathUtils.lerp(doorMin.y, doorMax.y, 0.72) : Math.min(0.88, roofMaxY * 0.66);
    v.customDoorHandleLocal = {
      left: new THREE.Vector3(outerHalfX + 0.01, handleY, handleZ),
      right: new THREE.Vector3(-(outerHalfX + 0.01), handleY, handleZ),
    };
    v.customStandOffsetLocal = {
      left: new THREE.Vector3(outerHalfX + 0.56, 0, handleZ - 0.06),
      right: new THREE.Vector3(-(outerHalfX + 0.56), 0, handleZ - 0.06),
    };

    // Detect and hinge doors (handles combined L+R Door_* meshes like Corvette Stingray + separate Door_L/Door_R)
    const customDoors = this.setupCustomDoors(v, glbRoot, allNodes);

    // Auto-build fitted PBR interior when uploaded GLB is an exterior-only shell
    if (!hasEmbeddedInterior) {
      const cabinZFront = doorMax ? Math.min(0.95, doorMax.z + 0.14) : seatZ + 0.82;
      const cabinZBack = doorMin ? Math.max(-1.05, doorMin.z - 0.05) : seatZ - 0.55;
      const built = this.buildFittedCustomInterior(v, {
        floorY,
        roofMaxY,
        halfCabinW,
        seatX,
        seatZ,
        zFront: cabinZFront,
        zBack: cabinZBack,
      });
      glbRoot.add(built.group);
      v.customInteriorGroup = built.group;
      v.customSteeringWheel = built.steeringWheel;
    }

    // Restore exact vehicle world position/orientation now that all local pivots are constructed
    v.root.position.copy(savedPos);
    v.root.quaternion.copy(savedQuat);
    v.root.rotation.copy(savedRot);
    v.root.updateMatrixWorld(true);

    v.customWheelHolder = wheelHolder;
    v.customWheels = customWheels;
    v.customPaintMaterials = customPaintMaterials;
    v.customHeadlightMats = customHeadlightMats;
    v.customBrakeLightMats = customBrakeLightMats;
    v.customDoors = customDoors;
    v.leftDoorAngle = 0;
    v.leftDoorTarget = 0;
    v.leftDoorCloseTimer = 0;
    v.rightDoorAngle = 0;
    v.rightDoorTarget = 0;
    v.rightDoorCloseTimer = 0;
  }

  /** Builds a fitted PBR cockpit interior for exterior-only uploaded GLB vehicles (floor, seats, dash, gauges, console, pedals, wheel). */
  private buildFittedCustomInterior(
    v: VehicleInstance,
    bounds: {
      floorY: number;
      roofMaxY: number;
      halfCabinW: number;
      seatX: number;
      seatZ: number;
      zFront: number;
      zBack: number;
    },
  ): { group: THREE.Group; steeringWheel: THREE.Group } {
    const g = new THREE.Group();
    g.name = 'CustomFittedInterior';
    const trackGeo = <T extends THREE.BufferGeometry>(geo: T): T => {
      v.disposableGeos = v.disposableGeos || [];
      v.disposableGeos.push(geo);
      return geo;
    };

    const { floorY, roofMaxY, halfCabinW, seatX, seatZ, zFront, zBack } = bounds;
    const cabinLen = Math.max(1.15, zFront - zBack);
    const cabinCenterZ = (zFront + zBack) * 0.5;
    const cabinW = halfCabinW * 2;
    const dashY = Math.min(roofMaxY - 0.36, floorY + 0.56);
    const dashZ = zFront - 0.14;

    const carpetMat = new THREE.MeshStandardMaterial({
      color: 0x111318,
      roughness: 0.94,
      metalness: 0.02,
    });
    const trimMat = new THREE.MeshStandardMaterial({
      color: 0x9ca3af,
      roughness: 0.28,
      metalness: 0.88,
    });
    const screenMat = new THREE.MeshStandardMaterial({
      color: 0x0b1525,
      emissive: 0x2596d4,
      emissiveIntensity: 0.42,
      roughness: 0.18,
      metalness: 0.1,
    });
    const headlinerMat = new THREE.MeshStandardMaterial({
      color: 0x181b22,
      roughness: 0.92,
      metalness: 0.0,
    });

    // Sealed floorpan + side rocker sills + firewall + rear cabin bulkhead
    const floor = new THREE.Mesh(
      trackGeo(new THREE.BoxGeometry(cabinW + 0.16, 0.04, cabinLen + 0.12)),
      carpetMat,
    );
    floor.position.set(0, floorY, cabinCenterZ);
    floor.receiveShadow = true;
    g.add(floor);

    for (const s of [-1, 1]) {
      const sill = new THREE.Mesh(
        trackGeo(new THREE.BoxGeometry(0.11, 0.11, cabinLen)),
        v.interiorBaseMat,
      );
      sill.position.set(s * (halfCabinW + 0.02), floorY + 0.055, cabinCenterZ);
      g.add(sill);
    }

    const firewall = new THREE.Mesh(
      trackGeo(new THREE.BoxGeometry(cabinW + 0.12, Math.max(0.45, dashY - floorY + 0.18), 0.06)),
      carpetMat,
    );
    firewall.position.set(0, floorY + (dashY - floorY + 0.18) * 0.5, zFront + 0.04);
    g.add(firewall);

    const rearBulkhead = new THREE.Mesh(
      trackGeo(new THREE.BoxGeometry(cabinW + 0.04, Math.max(0.55, roofMaxY - floorY - 0.14), 0.08)),
      headlinerMat,
    );
    rearBulkhead.position.set(0, floorY + (roofMaxY - floorY - 0.14) * 0.5, zBack - 0.02);
    g.add(rearBulkhead);

    // Center console tunnel + leather armrest + sport gear shifter
    const consoleTunnel = new THREE.Mesh(
      trackGeo(new THREE.BoxGeometry(0.24, 0.24, cabinLen * 0.88)),
      v.interiorBaseMat,
    );
    consoleTunnel.position.set(0, floorY + 0.13, cabinCenterZ + 0.06);
    g.add(consoleTunnel);

    const armrest = new THREE.Mesh(
      trackGeo(new THREE.BoxGeometry(0.22, 0.07, 0.36)),
      v.interiorAccentMat,
    );
    armrest.position.set(0, floorY + 0.28, seatZ - 0.12);
    g.add(armrest);

    const shifterBase = new THREE.Mesh(
      trackGeo(new THREE.CylinderGeometry(0.055, 0.07, 0.03, 12)),
      trimMat,
    );
    shifterBase.position.set(0, floorY + 0.26, seatZ + 0.28);
    g.add(shifterBase);
    const shifterStalk = new THREE.Mesh(
      trackGeo(new THREE.CylinderGeometry(0.012, 0.016, 0.13, 8)),
      trimMat,
    );
    shifterStalk.position.set(0, floorY + 0.32, seatZ + 0.28);
    g.add(shifterStalk);
    const shiftKnob = new THREE.Mesh(
      trackGeo(new THREE.SphereGeometry(0.028, 12, 10)),
      v.interiorAccentMat,
    );
    shiftKnob.position.set(0, floorY + 0.39, seatZ + 0.28);
    g.add(shiftKnob);

    // Sculpted dual sport bucket seats (base + side bolsters + reclined backrest + headrest)
    const seatBaseY = floorY + 0.095;
    for (const sx of [-seatX, seatX]) {
      const seatGrp = new THREE.Group();
      seatGrp.position.set(sx, seatBaseY, seatZ);

      const cushion = new THREE.Mesh(
        trackGeo(new THREE.BoxGeometry(0.42, 0.09, 0.44)),
        v.interiorBaseMat,
      );
      cushion.position.set(0, 0, 0.04);
      seatGrp.add(cushion);

      const centerInset = new THREE.Mesh(
        trackGeo(new THREE.BoxGeometry(0.24, 0.02, 0.36)),
        v.interiorAccentMat,
      );
      centerInset.position.set(0, 0.048, 0.04);
      seatGrp.add(centerInset);

      for (const bs of [-1, 1]) {
        const thighBolster = new THREE.Mesh(
          trackGeo(new THREE.BoxGeometry(0.075, 0.12, 0.42)),
          v.interiorBaseMat,
        );
        thighBolster.position.set(bs * 0.21, 0.04, 0.04);
        thighBolster.rotation.z = bs * -0.22;
        seatGrp.add(thighBolster);
      }

      const backPivot = new THREE.Group();
      backPivot.position.set(0, 0.04, -0.17);
      backPivot.rotation.x = -0.32;
      const backrest = new THREE.Mesh(
        trackGeo(new THREE.BoxGeometry(0.42, 0.56, 0.09)),
        v.interiorBaseMat,
      );
      backrest.position.set(0, 0.28, 0);
      backPivot.add(backrest);

      const backStripe = new THREE.Mesh(
        trackGeo(new THREE.BoxGeometry(0.2, 0.48, 0.025)),
        v.interiorAccentMat,
      );
      backStripe.position.set(0, 0.28, 0.046);
      backPivot.add(backStripe);

      for (const bs of [-1, 1]) {
        const ribBolster = new THREE.Mesh(
          trackGeo(new THREE.BoxGeometry(0.075, 0.46, 0.12)),
          v.interiorBaseMat,
        );
        ribBolster.position.set(bs * 0.21, 0.24, 0.04);
        ribBolster.rotation.y = bs * -0.32;
        backPivot.add(ribBolster);
      }

      const headrest = new THREE.Mesh(
        trackGeo(new THREE.BoxGeometry(0.21, 0.15, 0.09)),
        v.interiorAccentMat,
      );
      headrest.position.set(0, 0.63, 0.01);
      backPivot.add(headrest);

      seatGrp.add(backPivot);
      g.add(seatGrp);
    }

    // Layered modern dashboard + digital TFT gauge cluster + infotainment screen + vents
    const dashMain = new THREE.Mesh(
      trackGeo(new THREE.BoxGeometry(cabinW + 0.04, 0.24, 0.34)),
      v.interiorBaseMat,
    );
    dashMain.position.set(0, dashY, dashZ);
    g.add(dashMain);

    const dashTrim = new THREE.Mesh(
      trackGeo(new THREE.BoxGeometry(cabinW * 0.94, 0.025, 0.04)),
      v.interiorAccentMat,
    );
    dashTrim.position.set(0, dashY - 0.02, dashZ - 0.165);
    g.add(dashTrim);

    // Driver gauge hood + backlit TFT display
    const gaugeHood = new THREE.Mesh(
      trackGeo(new THREE.BoxGeometry(0.34, 0.07, 0.18)),
      v.interiorBaseMat,
    );
    gaugeHood.position.set(seatX, dashY + 0.135, dashZ - 0.08);
    g.add(gaugeHood);

    const gaugePanel = new THREE.Mesh(
      trackGeo(new THREE.PlaneGeometry(0.28, 0.11)),
      screenMat,
    );
    gaugePanel.rotation.y = Math.PI;
    gaugePanel.position.set(seatX, dashY + 0.045, dashZ - 0.178);
    g.add(gaugePanel);

    // Center infotainment display
    const centerFrame = new THREE.Mesh(
      trackGeo(new THREE.BoxGeometry(0.28, 0.15, 0.03)),
      carpetMat,
    );
    centerFrame.position.set(0, dashY + 0.05, dashZ - 0.165);
    g.add(centerFrame);
    const centerScreen = new THREE.Mesh(
      trackGeo(new THREE.PlaneGeometry(0.25, 0.12)),
      screenMat,
    );
    centerScreen.rotation.y = Math.PI;
    centerScreen.position.set(0, dashY + 0.05, dashZ - 0.182);
    g.add(centerScreen);

    // Air vents (outer left/right + center)
    for (const vx of [-cabinW * 0.36, -0.14, 0.14, cabinW * 0.36]) {
      const vent = new THREE.Mesh(
        trackGeo(new THREE.BoxGeometry(0.11, 0.035, 0.02)),
        trimMat,
      );
      vent.position.set(vx, dashY - 0.05, dashZ - 0.17);
      g.add(vent);
    }

    // Foot pedals inside driver footwell
    for (const [px, pw, ph] of [[seatX + 0.08, 0.06, 0.1], [seatX - 0.07, 0.045, 0.13]]) {
      const pedal = new THREE.Mesh(
        trackGeo(new THREE.BoxGeometry(pw, ph, 0.02)),
        trimMat,
      );
      pedal.position.set(px, floorY + 0.12, zFront - 0.08);
      pedal.rotation.x = 0.45;
      g.add(pedal);
    }

    // Steering column + rotating 3-spoke sport steering wheel
    const colHub = new THREE.Mesh(
      trackGeo(new THREE.CylinderGeometry(0.045, 0.055, 0.24, 12)),
      carpetMat,
    );
    colHub.rotation.x = Math.PI * 0.45;
    colHub.position.set(seatX, dashY - 0.02, dashZ - 0.24);
    g.add(colHub);

    const steeringWheel = new THREE.Group();
    steeringWheel.name = 'CustomSteeringWheel';
    steeringWheel.position.set(seatX, dashY - 0.01, dashZ - 0.34);
    steeringWheel.rotation.x = -0.22;

    const rim = new THREE.Mesh(
      trackGeo(new THREE.TorusGeometry(0.155, 0.02, 10, 26)),
      v.interiorBaseMat,
    );
    steeringWheel.add(rim);
    const topBand = new THREE.Mesh(
      trackGeo(new THREE.BoxGeometry(0.026, 0.036, 0.032)),
      v.interiorAccentMat,
    );
    topBand.position.y = 0.155;
    steeringWheel.add(topBand);
    const centerPad = new THREE.Mesh(
      trackGeo(new THREE.CylinderGeometry(0.052, 0.052, 0.04, 14)),
      v.interiorBaseMat,
    );
    centerPad.rotation.x = Math.PI * 0.5;
    steeringWheel.add(centerPad);
    for (const ang of [0, Math.PI, Math.PI * 0.5]) {
      const spoke = new THREE.Mesh(
        trackGeo(new THREE.BoxGeometry(0.028, 0.13, 0.018)),
        trimMat,
      );
      if (ang === 0) {
        spoke.position.set(0.08, -0.01, 0);
        spoke.rotation.z = Math.PI * 0.5;
      } else if (ang === Math.PI) {
        spoke.position.set(-0.08, -0.01, 0);
        spoke.rotation.z = Math.PI * 0.5;
      } else {
        spoke.position.set(0, -0.08, 0);
        spoke.rotation.z = 0;
      }
      steeringWheel.add(spoke);
    }
    g.add(steeringWheel);

    return { group: g, steeringWheel };
  }

  private setupCustomDoors(
    v: VehicleInstance,
    glbRoot: THREE.Group,
    allNodes: THREE.Object3D[],
  ): { left?: THREE.Group; right?: THREE.Group } | undefined {
    v.root.updateMatrixWorld(true);
    const rootWorldInv = v.root.matrixWorld.clone().invert();
    const result: { left?: THREE.Group; right?: THREE.Group } = {};

    const createHingeFromBounds = (
      side: 'left' | 'right',
      minRoot: THREE.Vector3,
      maxRoot: THREE.Vector3,
    ): THREE.Group => {
      const hingeRootPos = new THREE.Vector3(
        side === 'left' ? maxRoot.x - 0.03 : minRoot.x + 0.03,
        (minRoot.y + maxRoot.y) * 0.5,
        maxRoot.z - 0.05,
      );
      const hingeWorld = hingeRootPos.clone().applyMatrix4(v.root.matrixWorld);
      const pivot = new THREE.Group();
      pivot.name = side === 'left' ? 'CustomDoorHingeL' : 'CustomDoorHingeR';
      pivot.position.copy(glbRoot.worldToLocal(hingeWorld));
      glbRoot.add(pivot);
      glbRoot.updateMatrixWorld(true);
      return pivot;
    };

    // Case A: Explicit separate left/right door nodes
    const leftNode = allNodes.find((n) => /door[._ -]?(l|left|fl)(\b|_)/i.test(n.name || ''));
    const rightNode = allNodes.find((n) => /door[._ -]?(r|right|fr)(\b|_)/i.test(n.name || ''));
    if (leftNode || rightNode) {
      if (leftNode) {
        const b = new THREE.Box3().setFromObject(leftNode);
        if (!b.isEmpty()) {
          const bRoot = b.clone().applyMatrix4(rootWorldInv);
          const pivot = createHingeFromBounds('left', bRoot.min, bRoot.max);
          pivot.attach(leftNode);
          result.left = pivot;
        }
      }
      if (rightNode) {
        const b = new THREE.Box3().setFromObject(rightNode);
        if (!b.isEmpty()) {
          const bRoot = b.clone().applyMatrix4(rootWorldInv);
          const pivot = createHingeFromBounds('right', bRoot.min, bRoot.max);
          pivot.attach(rightNode);
          result.right = pivot;
        }
      }
      return result;
    }

    // Case B: Combined Door_* node spanning both sides (split ALL child meshes so glass/trim/handles swing together)
    const combinedDoorParent = allNodes.find(
      (n) => /^door(_\d+)?$/i.test(n.name || '') && n.children.length > 0,
    );
    if (!combinedDoorParent) return undefined;

    const doorMeshes: THREE.Mesh[] = [];
    combinedDoorParent.traverse((obj) => {
      if (!(obj as THREE.Mesh).isMesh) return;
      const m = obj as THREE.Mesh;
      if (!m.visible) return;
      const mats = Array.isArray(m.material) ? m.material : [m.material];
      if (mats.some((mat) => (mat?.name || '').toLowerCase() === 'shadow')) return;
      if (m.geometry?.getAttribute('position')) doorMeshes.push(m);
    });
    if (doorMeshes.length === 0) return undefined;

    const splitData: {
      mesh: THREE.Mesh;
      leftIndices: number[];
      rightIndices: number[];
    }[] = [];
    const leftBox = new THREE.Box3();
    const rightBox = new THREE.Box3();
    const tmp = new THREE.Vector3();

    for (const srcMesh of doorMeshes) {
      const srcGeom = srcMesh.geometry as THREE.BufferGeometry;
      const posAttr = srcGeom.getAttribute('position');
      if (!posAttr) continue;
      srcMesh.updateMatrixWorld(true);
      const toRoot = new THREE.Matrix4().multiplyMatrices(rootWorldInv, srcMesh.matrixWorld);
      const idxAttr = srcGeom.getIndex();
      const triCount = idxAttr ? Math.floor(idxAttr.count / 3) : Math.floor(posAttr.count / 3);
      const leftIndices: number[] = [];
      const rightIndices: number[] = [];

      for (let t = 0; t < triCount; t++) {
        const i0 = idxAttr ? idxAttr.getX(t * 3) : t * 3;
        const i1 = idxAttr ? idxAttr.getX(t * 3 + 1) : t * 3 + 1;
        const i2 = idxAttr ? idxAttr.getX(t * 3 + 2) : t * 3 + 2;
        const p0 = tmp.fromBufferAttribute(posAttr, i0).applyMatrix4(toRoot);
        const x0 = p0.x, y0 = p0.y, z0 = p0.z;
        const p1 = tmp.fromBufferAttribute(posAttr, i1).applyMatrix4(toRoot);
        const x1 = p1.x, y1 = p1.y, z1 = p1.z;
        const p2 = tmp.fromBufferAttribute(posAttr, i2).applyMatrix4(toRoot);
        const x2 = p2.x, y2 = p2.y, z2 = p2.z;
        const avgX = (x0 + x1 + x2) / 3;
        if (avgX >= 0) {
          leftIndices.push(i0, i1, i2);
          leftBox.expandByPoint(tmp.set(x0, y0, z0));
          leftBox.expandByPoint(tmp.set(x1, y1, z1));
          leftBox.expandByPoint(tmp.set(x2, y2, z2));
        } else {
          rightIndices.push(i0, i1, i2);
          rightBox.expandByPoint(tmp.set(x0, y0, z0));
          rightBox.expandByPoint(tmp.set(x1, y1, z1));
          rightBox.expandByPoint(tmp.set(x2, y2, z2));
        }
      }
      if (leftIndices.length > 0 || rightIndices.length > 0) {
        splitData.push({ mesh: srcMesh, leftIndices, rightIndices });
      }
    }

    if (leftBox.isEmpty() || rightBox.isEmpty() || splitData.length === 0) return undefined;

    const buildSidePivot = (side: 'left' | 'right', boxRoot: THREE.Box3): THREE.Group => {
      const pivot = createHingeFromBounds(side, boxRoot.min, boxRoot.max);
      const pivotInv = pivot.matrixWorld.clone().invert();
      for (const item of splitData) {
        const indices = side === 'left' ? item.leftIndices : item.rightIndices;
        if (indices.length === 0) continue;
        const srcGeom = item.mesh.geometry as THREE.BufferGeometry;
        const geo = srcGeom.clone();
        geo.setIndex(indices);
        geo.computeBoundingSphere();
        v.disposableGeos = v.disposableGeos || [];
        v.disposableGeos.push(geo);

        const mats = Array.isArray(item.mesh.material) ? item.mesh.material : [item.mesh.material];
        mats.forEach((mat) => {
          if (mat && mat.side === THREE.FrontSide) {
            mat.side = THREE.DoubleSide;
            mat.needsUpdate = true;
          }
        });

        const partMesh = new THREE.Mesh(geo, item.mesh.material);
        partMesh.castShadow = true;
        partMesh.receiveShadow = true;
        partMesh.matrixAutoUpdate = true;
        pivot.add(partMesh);
        const localMat = new THREE.Matrix4().multiplyMatrices(pivotInv, item.mesh.matrixWorld);
        localMat.decompose(partMesh.position, partMesh.quaternion, partMesh.scale);
      }
      return pivot;
    };

    splitData.forEach((item) => (item.mesh.visible = false));
    result.left = buildSidePivot('left', leftBox);
    result.right = buildSidePivot('right', rightBox);
    return result;
  }

  /** Opens a vehicle door smoothly (driver side = 'left'), then auto-closes after holdSeconds. */
  openDoor(v: VehicleInstance, side: 'left' | 'right', holdSeconds = 1.35): void {
    if (side === 'left' && v.customDoors?.left) {
      v.leftDoorTarget = -1.08;
      v.leftDoorCloseTimer = holdSeconds;
    } else if (side === 'right' && v.customDoors?.right) {
      v.rightDoorTarget = 1.08;
      v.rightDoorCloseTimer = holdSeconds;
    }
  }

  /** Directly commands a door swing target (used by enter/exit choreography so hand and door stay in sync). */
  setDoorTarget(v: VehicleInstance, side: 'left' | 'right', openFraction: number): void {
    const f = THREE.MathUtils.clamp(openFraction, 0, 1);
    if (side === 'left' && v.customDoors?.left) {
      v.leftDoorTarget = -1.08 * f;
      v.leftDoorCloseTimer = 0;
    } else if (side === 'right' && v.customDoors?.right) {
      v.rightDoorTarget = 1.08 * f;
      v.rightDoorCloseTimer = 0;
    }
  }

  /** Animates vehicle door swing smoothly for both parked and driven cars. */
  updateDoors(v: VehicleInstance, dt: number): void {
    if (!v.customDoors) return;
    if (v.leftDoorCloseTimer > 0) {
      v.leftDoorCloseTimer -= dt;
      if (v.leftDoorCloseTimer <= 0) v.leftDoorTarget = 0;
    }
    if (v.rightDoorCloseTimer > 0) {
      v.rightDoorCloseTimer -= dt;
      if (v.rightDoorCloseTimer <= 0) v.rightDoorTarget = 0;
    }
    const lerpK = Math.min(1, dt * 6.5);
    if (v.customDoors.left) {
      v.leftDoorAngle = THREE.MathUtils.lerp(v.leftDoorAngle, v.leftDoorTarget, lerpK);
      v.customDoors.left.rotation.y = v.leftDoorAngle;
    }
    if (v.customDoors.right) {
      v.rightDoorAngle = THREE.MathUtils.lerp(v.rightDoorAngle, v.rightDoorTarget, lerpK);
      v.customDoors.right.rotation.y = v.rightDoorAngle;
    }
  }

  /** Restores the built-in vehicle mesh and removes any custom GLB attachment. */
  detachCustomGLB(id: string): void {
    const v = this.vehicles.get(id);
    if (!v) return;
    if (v.customWheelHolder) {
      v.root.remove(v.customWheelHolder);
      v.customWheelHolder = undefined;
    }
    if (v.disposableGeos) {
      v.disposableGeos.forEach((g) => g.dispose());
      v.disposableGeos = undefined;
    }
    if (v.customGlbGroup) {
      v.root.remove(v.customGlbGroup);
      v.customGlbGroup = undefined;
    }
    v.customWheels = undefined;
    v.customPaintMaterials = undefined;
    v.customHeadlightMats = undefined;
    v.customBrakeLightMats = undefined;
    v.customDoors = undefined;
    v.customInteriorGroup = undefined;
    v.customSteeringWheel = undefined;
    v.customDoorHandleLocal = undefined;
    v.customStandOffsetLocal = undefined;
    v.customRoofMaxY = undefined;
    v.customSeatLocal = undefined;
    v.customCockpitEyeLocal = undefined;
    v.customFloorY = undefined;
    v.leftDoorAngle = 0;
    v.leftDoorTarget = 0;
    v.leftDoorCloseTimer = 0;
    v.rightDoorAngle = 0;
    v.rightDoorTarget = 0;
    v.rightDoorCloseTimer = 0;
    v.bodyTilt.visible = true;
    v.wheels.forEach((w) => (w.visible = true));
  }

  /**
   * Simulates local driven vehicle with 4-wheel Rapier3D suspension raycasts,
   * pitch/roll weight transfer, Ackermann steering, wheel spin, brake/signal/siren emissives.
   */
  stepDrivenVehicle(
    v: VehicleInstance,
    physics: PhysicsWorld,
    input: { throttle: number; brake: number; steer: number; handbrake: boolean },
    dt: number,
    elapsed: number,
  ): void {
    const maxSpeed = v.modelId === 'gtr_hero' ? 64 : v.modelId === 'police_cruiser' ? 50 : 38;
    const accel = v.modelId === 'gtr_hero' ? 22.5 : v.modelId === 'police_cruiser' ? 17.0 : 12.5;
    const braking = 26.0;

    let accelNet = 0;
    if (input.throttle > 0) {
      accelNet = accel * input.throttle;
    } else if (input.brake > 0) {
      if (v.speed > 0.5) accelNet = -braking * input.brake;
      else accelNet = -9.5 * input.brake; // reverse
    }

    if (input.handbrake) {
      accelNet = v.speed > 0 ? -34 : v.speed < 0 ? 34 : 0;
    }

    v.speed += accelNet * dt;
    // Aerodynamic drag + rolling resistance
    const drag = Math.exp(-(input.throttle > 0 || input.brake > 0 ? 0.35 : 1.45) * dt);
    v.speed *= drag;
    v.speed = Math.max(-14, Math.min(maxSpeed, v.speed));
    if (Math.abs(v.speed) < 0.05 && input.throttle === 0 && input.brake === 0) v.speed = 0;

    const targetSteer = input.steer * (0.48 - Math.min(0.24, Math.abs(v.speed) / 110));
    v.steerAngle = THREE.MathUtils.lerp(v.steerAngle, targetSteer, Math.min(1, dt * 8.5));
    v.throttle = input.throttle;
    v.brake = input.brake;

    // Bicycle turning kinematics
    if (Math.abs(v.speed) > 0.08) {
      const wheelBase = 2.75;
      const turnRate = (v.speed / wheelBase) * Math.tan(v.steerAngle);
      v.yaw += turnRate * dt;
    }

    const fwdX = Math.sin(v.yaw);
    const fwdZ = Math.cos(v.yaw);
    let nx = v.root.position.x + fwdX * v.speed * dt;
    let nz = v.root.position.z + fwdZ * v.speed * dt;

    // Soft world bounds (10,000m x 10,000m Nusantara world)
    nx = Math.max(-4880, Math.min(4880, nx));
    nz = Math.max(-4880, Math.min(4880, nz));

    // Simple obstacle bumper check via horizontal segment ray
    const moveDir = v.speed !== 0 ? Math.sign(v.speed) : input.brake > 0 && input.throttle === 0 ? -1 : 1;
    const segHit = physics.raycastSegment(
      v.root.position.x,
      v.root.position.y + 0.85,
      v.root.position.z,
      fwdX * moveDir,
      0,
      fwdZ * moveDir,
      2.65,
    );
    if (segHit !== null && segHit < 2.25 && Math.abs(v.speed) > 0.05) {
      v.speed = Math.abs(v.speed) > 2.0 ? v.speed * -0.22 : 0;
    } else {
      v.root.position.x = nx;
      v.root.position.z = nz;
    }

    // 4-Wheel Rapier3D Suspension Raycasts relative to current chassis height
    const rayStartY = v.root.position.y + 1.2;
    let avgY = 0;
    for (let i = 0; i < 4; i++) {
      this.tmpWheelPos.copy(v.wheelOffsets[i]);
      this.tmpWheelPos.y = 0;
      this.tmpWheelPos.applyAxisAngle(this.upAxis, v.yaw);
      const wx = v.root.position.x + this.tmpWheelPos.x;
      const wz = v.root.position.z + this.tmpWheelPos.z;
      const hit = physics.raycastDown(wx, rayStartY, wz, 3.0);
      const groundY = hit ? hit.pointY : 0;
      avgY += groundY;
      const targetComp = THREE.MathUtils.clamp(groundY - v.root.position.y, -0.08, 0.14);
      v.suspensionCompression[i] = THREE.MathUtils.lerp(
        v.suspensionCompression[i],
        targetComp,
        Math.min(1, dt * 16),
      );
      // Built-in wheels
      v.wheels[i].position.y = v.wheelOffsets[i].y + v.suspensionCompression[i] * 0.55;
      if (i < 2) v.wheels[i].rotation.y = v.steerAngle;
      v.wheelSpinMeshes[i].rotation.x += (v.speed / v.wheelRadius) * dt;
    }

    // Drive re-pivoted custom GLB wheels (steering, rolling spin, and suspension compression)
    if (v.customWheels && v.customWheels.length > 0) {
      v.customWheels.forEach((cw, idx) => {
        cw.steerPivot.position.y = cw.restY + (v.suspensionCompression[idx] ?? 0) * 0.55;
        if (cw.isFront) cw.steerPivot.rotation.y = v.steerAngle;
        cw.spinPivot.rotation.x += (v.speed / cw.radius) * dt;
      });
    }

    v.root.position.y = THREE.MathUtils.lerp(v.root.position.y, avgY * 0.25, Math.min(1, dt * 12));
    v.root.rotation.y = v.yaw;

    // Weight transfer pitch & cornering body roll (applies to chassis only while wheels stay grounded)
    const targetPitch = THREE.MathUtils.clamp(-accelNet * 0.0028, -0.065, 0.065);
    const latForce = v.speed * v.steerAngle * 0.012;
    const targetRoll = THREE.MathUtils.clamp(latForce, -0.085, 0.085);
    v.pitch = THREE.MathUtils.lerp(v.pitch, targetPitch, Math.min(1, dt * 8));
    v.roll = THREE.MathUtils.lerp(v.roll, targetRoll, Math.min(1, dt * 8));
    v.bodyTilt.rotation.x = v.pitch;
    v.bodyTilt.rotation.z = v.roll;
    if (v.customGlbGroup) {
      v.customGlbGroup.rotation.x = v.pitch * 0.7;
      v.customGlbGroup.rotation.z = v.roll * 0.7;
    }

    // Interior steering wheel synced to Ackermann steering
    v.steeringWheel.rotation.z = v.steerAngle * 4.2;
    if (v.customSteeringWheel) {
      v.customSteeringWheel.rotation.z = v.steerAngle * 4.2;
    }

    this.updateLights(v, elapsed);
  }

  /** Animates lights, signals, sirens, and wheel spin on remote/parked vehicles. */
  updateLights(v: VehicleInstance, elapsed: number): void {
    const hlIntensity = v.headlightsOn ? 1.9 : 0.08;
    const brIntensity = v.brake > 0.1 ? 1.65 : v.headlightsOn ? 0.85 : 0.12;
    v.headlightMat.emissiveIntensity = hlIntensity;
    v.brakeLightMat.emissiveIntensity = brIntensity;
    if (v.customHeadlightMats) {
      v.customHeadlightMats.forEach((m) => (m.emissiveIntensity = v.headlightsOn ? 1.95 : 0.08));
    }
    if (v.customBrakeLightMats) {
      v.customBrakeLightMats.forEach(
        (m) => (m.emissiveIntensity = v.brake > 0.1 ? 1.75 : v.headlightsOn ? 0.9 : 0.12),
      );
    }
    const blinkOn = Math.floor(elapsed * 2.4) % 2 === 0;
    v.leftSignalMat.emissiveIntensity = v.signalState === -1 && blinkOn ? 1.75 : 0.0;
    v.rightSignalMat.emissiveIntensity = v.signalState === 1 && blinkOn ? 1.75 : 0.0;

    if (v.sirenRedMat && v.sirenBlueMat) {
      if (v.sirenOn) {
        const phase = Math.floor(elapsed * 8.5) % 2 === 0;
        v.sirenRedMat.emissiveIntensity = phase ? 2.1 : 0.12;
        v.sirenBlueMat.emissiveIntensity = !phase ? 2.1 : 0.12;
      } else {
        v.sirenRedMat.emissiveIntensity = 0.12;
        v.sirenBlueMat.emissiveIntensity = 0.12;
      }
    }
  }

  private readonly tmpGripLeft = new THREE.Vector3();
  private readonly tmpGripRight = new THREE.Vector3();

  /** Returns steering wheel world-space Left/Right grip anchors for Character Hand IK. */
  getSteeringWheelGripPoints(v: VehicleInstance): { left: THREE.Vector3; right: THREE.Vector3 } {
    v.root.updateMatrixWorld(true);
    const wheel = v.customSteeringWheel || v.steeringWheel;
    this.tmpGripLeft.set(0.155, 0.02, 0).applyMatrix4(wheel.matrixWorld);
    this.tmpGripRight.set(-0.155, 0.02, 0).applyMatrix4(wheel.matrixWorld);
    return { left: this.tmpGripLeft, right: this.tmpGripRight };
  }

  dispose(): void {
    this.cubeTarget?.dispose();
  }
}
