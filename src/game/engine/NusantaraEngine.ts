import * as THREE from 'three';
import { EffectComposer } from 'three/examples/jsm/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/examples/jsm/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/examples/jsm/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/examples/jsm/postprocessing/OutputPass.js';
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js';
import { clone as cloneSkinnedScene } from 'three/examples/jsm/utils/SkeletonUtils.js';
import { PBRTextureFactory } from '../assets/PBRTextureFactory.ts';
import type { ProcessedPBRMaps } from '../assets/PBRMapProcessor.ts';
import { AssetPipeline, type GLBValidationReport } from '../assets/AssetPipeline.ts';
import {
  getCatalogItem,
  type ModelSpawnPose,
  type SavedModelRecord,
} from '../assets/modelCatalog.ts';
import { entryToRecord, listModelsFromIndexedDB } from '../../lib/modelCache.ts';
import { buildBenchmarkCity, type BenchmarkCityBuildResult } from '../world/BenchmarkCityBuilder.ts';
import { VehicleSystem, type VehicleInstance } from '../vehicles/VehicleSystem.ts';
import {
  VehicleAudioSystem,
  VEHICLE_SOUND_PROFILES,
  getSoundProfileForSlot,
  type VehicleSoundProfileId,
} from '../audio/VehicleAudioSystem.ts';
import {
  HumanoidCharacter,
  type VehicleDoorAnimPhase,
} from '../character/CharacterSystem.ts';
import { HumanoidGLBAnimator } from '../character/HumanoidGLBAnimator.ts';
import { PhysicsWorld } from '../physics/PhysicsWorld.ts';
import {
  MultiplayerClient,
  type RemotePlayerSnapshot,
  type RemoteVehicleSnapshot,
} from '../../lib/multiplayer.ts';
import type {
  CameraMode,
  ChatMessage,
  GraphicsSettings,
  HudSnapshot,
  InteractableSpot,
  InteriorThemeId,
  JobCode,
  LightingPreset,
  MinimapEntity,
  OutfitId,
  QCFocusTarget,
  QualityPreset,
  VehicleLODOverride,
} from '../types.ts';

export interface EngineCallbacks {
  onHudUpdate: (hud: HudSnapshot) => void;
  onChatMessage: (msg: ChatMessage) => void;
  onNotice: (text: string) => void;
  onInteractSpot: (spot: InteractableSpot) => void;
  onPersistPosition: (x: number, y: number, z: number, yaw: number) => void;
  onPbrMapsReady?: (maps: ProcessedPBRMaps[]) => void;
}

export interface EngineInitOptions {
  container: HTMLElement;
  uid: string;
  playerName: string;
  jobCode: JobCode;
  isOnDuty: boolean;
  outfitId: OutfitId;
  spawnX: number;
  spawnY: number;
  spawnZ: number;
  spawnYaw: number;
  initialPaintColor?: string;
  initialInteriorTheme?: InteriorThemeId;
  callbacks: EngineCallbacks;
}

interface RemotePlayerVisual {
  char: HumanoidCharacter;
  targetPos: THREE.Vector3;
  targetYaw: number;
  snap: RemotePlayerSnapshot;
}

export class NusantaraEngine {
  private container: HTMLElement;
  private renderer!: THREE.WebGLRenderer;
  private scene!: THREE.Scene;
  private camera!: THREE.PerspectiveCamera;
  private composer?: EffectComposer;
  private bloomPass?: UnrealBloomPass;
  private pmrem!: THREE.PMREMGenerator;
  private sunLight!: THREE.DirectionalLight;
  private hemiLight!: THREE.HemisphereLight;
  private skyMat!: THREE.ShaderMaterial;
  private skyMesh!: THREE.Mesh;
  private baseFogColor = new THREE.Color(0xc9d7e6);
  private fogTintTarget = new THREE.Color(0xc9d7e6);

  private texFactory!: PBRTextureFactory;
  private assetPipeline!: AssetPipeline;
  private placedCustomModels = new Map<
    string,
    {
      group: THREE.Group;
      isChar: boolean;
      animator?: HumanoidGLBAnimator;
      mixer?: THREE.AnimationMixer;
    }
  >();
  private city!: BenchmarkCityBuildResult;
  private vehicles!: VehicleSystem;
  private audio = new VehicleAudioSystem();
  private physics = new PhysicsWorld();
  private localChar!: HumanoidCharacter;
  private remotePlayers = new Map<string, RemotePlayerVisual>();
  private permanentCharTemplate: {
    scene: THREE.Group;
    animations: THREE.AnimationClip[];
  } | null = null;
  private manualSlotOverrides = new Set<string>();
  private mp = new MultiplayerClient();

  private isSoftwareGl = false;
  private disposed = false;
  private rafId = 0;
  private lastTime = 0;
  private elapsed = 0;
  private frameCounter = 0;
  private fpsAccum = 0;
  private fpsFrames = 0;
  private currentFps = 60;
  private frameTimeMs = 16.6;
  private pingMs: number | null = null;
  private pingTimer: number | null = null;
  private activeLodLevel = 0;
  private processedPbrCount = 0;
  private lastHudPush = 0;
  private lastNetPush = 0;
  private lastPersistPush = 0;

  private cbs: EngineCallbacks;
  private opts: EngineInitOptions;

  // Player state
  private playerPos = new THREE.Vector3(0, 0, 34);
  private playerYaw = Math.PI;
  private playerVel = new THREE.Vector3();
  private isGrounded = true;
  private isCrouching = false;
  private isSeatedBench = false;
  private interactTimer = 0;
  private activeVehicle: VehicleInstance | null = null;
  private vehTransition: {
    mode: 'enter' | 'exit';
    stage: 'approach' | 'door';
    vehicle: VehicleInstance;
    side: 'left' | 'right';
    t: number;
    waypoints: THREE.Vector3[];
    waypointIdx: number;
    startPos: THREE.Vector3;
    startYaw: number;
    exitWorldPos: THREE.Vector3;
    doorSoundPlayed: boolean;
    closeSoundPlayed: boolean;
    enterClaimed: boolean;
  } | null = null;
  private activeInteriorId: string | null = null;
  private currentJob: JobCode = 'citizen';
  private currentDuty = false;
  private activeTaskLabel: string | null = null;
  private combatNpcs: {
    char: HumanoidCharacter;
    pos: THREE.Vector3;
    yaw: number;
    hp: number;
    state: 'alive' | 'down' | 'ko';
    downTimer: number;
    fallT: number;
    role: string;
    isSeller: boolean;
  }[] = [];
  private tracers: { mesh: THREE.Mesh; life: number; maxLife: number }[] = [];
  private pistolOwned = false;
  private pistolEquipped = false;
  private ammoInMag = 0;
  private ammoReserve = 0;
  private attackTimer = 0;
  private attackDuration = 0.36;
  private attackAnim:
    | 'punch_jab'
    | 'punch_cross'
    | 'punch_hook'
    | 'stomp'
    | 'knockdown'
    | 'pistol_aim'
    | 'pistol_shoot'
    | null = null;
  private comboStep = 0;
  private comboWindow = 0;
  private combatHint = '';
  private combatHintTimer = 0;
  private weaponAudioCtx: AudioContext | null = null;
  private cameraMode: CameraMode = 'third_person';
  private qcFocus: QCFocusTarget = 'none';
  private qcOrbitYaw = 0.65;
  private qcOrbitPitch = 0.2;

  // Camera orbit state
  private camYaw = Math.PI;
  private camPitch = 0.28;
  private camDistance = 6.2;
  private camPosSmooth = new THREE.Vector3(0, 3.2, 40);
  private isPointerDragging = false;
  private lastPointerX = 0;
  private lastPointerY = 0;

  // Input keys & virtual mobile touch state
  private keys = new Set<string>();
  private touchMoveX = 0;
  private touchMoveY = 0;
  private touchSprint = false;
  private touchJump = false;
  private touchThrottle = 0;
  private touchBrake = 0;
  private touchSteer = 0;
  private touchHandbrake = false;
  private activeTouches = new Map<number, { x: number; y: number }>();
  private lastPinchDist = 0;
  private remoteVehCache = new Map<string, RemoteVehicleSnapshot>();
  private lastServerTime: number | null = null;

  private settings: GraphicsSettings = {
    preset: 'high',
    timeOfDay: 15.6,
    exposure: 0.98,
    showReflections: true,
    showShadows: true,
    showPostProcess: true,
  };

  constructor(opts: EngineInitOptions) {
    this.opts = opts;
    this.container = opts.container;
    this.cbs = opts.callbacks;
    this.currentJob = opts.jobCode;
    this.currentDuty = opts.isOnDuty;
    this.playerPos.set(opts.spawnX, opts.spawnY, opts.spawnZ);
    this.playerYaw = opts.spawnYaw;
    this.camYaw = opts.spawnYaw;
  }

  async start(): Promise<void> {
    const w = this.container.clientWidth || 1280;
    const h = this.container.clientHeight || 720;
    const isMobileGpu =
      /android|iphone|ipad|ipod|mobile/i.test(navigator.userAgent || '') ||
      (window.matchMedia?.('(pointer: coarse)').matches && window.innerWidth <= 1024);

    // 1. Initialize WebGL2 Renderer with ACES Filmic & mobile-safe pixel ratio / shadows
    this.renderer = new THREE.WebGLRenderer({
      antialias: !isMobileGpu,
      powerPreference: 'high-performance',
    });
    const gl = this.renderer.getContext();
    const dbg = gl.getExtension('WEBGL_debug_renderer_info');
    const rendererName = dbg ? String(gl.getParameter(dbg.UNMASKED_RENDERER_WEBGL)) : '';
    this.isSoftwareGl = /swiftshader|llvmpipe|software/i.test(rendererName);

    if (isMobileGpu) {
      this.settings.preset = 'medium';
      this.settings.showPostProcess = false;
    }

    this.renderer.setSize(w, h);
    this.renderer.setPixelRatio(
      this.isSoftwareGl || isMobileGpu ? 1 : Math.min(window.devicePixelRatio, 2),
    );
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = this.settings.exposure;
    this.renderer.outputColorSpace = THREE.SRGBColorSpace;
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = isMobileGpu
      ? THREE.PCFShadowMap
      : THREE.PCFSoftShadowMap;
    this.renderer.domElement.style.display = 'block';
    this.renderer.domElement.style.width = '100%';
    this.renderer.domElement.style.height = '100%';
    this.container.appendChild(this.renderer.domElement);

    // 2. Scene, Camera, Sky Dome & IBL Environment
    this.scene = new THREE.Scene();
    this.scene.fog = new THREE.FogExp2(0xc9d7e6, 0.00055);

    this.camera = new THREE.PerspectiveCamera(58, w / h, 0.22, isMobileGpu ? 1500 : 2600);
    this.camera.position.set(this.playerPos.x, 4.2, this.playerPos.z + 8);

    this.pmrem = new THREE.PMREMGenerator(this.renderer);
    const envScene = new RoomEnvironment();
    this.scene.environment = this.pmrem.fromScene(envScene, 0.04).texture;
    this.scene.environmentIntensity = 0.62;
    envScene.dispose();

    this.setupSkyAndLighting();
    if (isMobileGpu && this.sunLight) {
      this.sunLight.shadow.mapSize.set(1024, 1024);
    }

    // 3. Post-processing Composer (Desktop Hardware GPU only — avoids heavy fillrate drop on Android browsers)
    if (!this.isSoftwareGl && !isMobileGpu) {
      this.composer = new EffectComposer(this.renderer);
      this.composer.setPixelRatio(this.renderer.getPixelRatio());
      this.composer.setSize(w, h);
      this.composer.addPass(new RenderPass(this.scene, this.camera));
      this.bloomPass = new UnrealBloomPass(
        new THREE.Vector2(Math.floor(w / 2), Math.floor(h / 2)),
        0.14,
        0.22,
        1.65,
      );
      this.composer.addPass(this.bloomPass);
      this.composer.addPass(new OutputPass());
    }

    // 4. PBR Texture Suite + Asset Pipeline + Benchmark District
    this.texFactory = new PBRTextureFactory(
      this.renderer.capabilities.getMaxAnisotropy(),
      this.isSoftwareGl,
    );
    this.assetPipeline = new AssetPipeline(this.renderer);
    this.city = buildBenchmarkCity(this.texFactory);
    this.scene.add(this.city.root);

    // 5. Initialize Rapier3D Physics World
    await this.physics.init(
      this.city.colliders,
      this.playerPos.x,
      this.playerPos.y,
      this.playerPos.z,
    );

    // 6. Spawn Benchmark Vehicles (Hero GT-R + Police Cruiser + Ambulance)
    this.vehicles = new VehicleSystem(this.texFactory, this.isSoftwareGl);
    const gtr = this.vehicles.spawnVehicle(
      'gtr_hero_1',
      'gtr_hero',
      'B 1945 NRP',
      this.opts.initialPaintColor || '#b91c1c',
      this.opts.initialInteriorTheme || 'obsidian_red',
      22,
      0.0,
      25,
      Math.PI * 0.78,
    );
    this.scene.add(gtr.root);

    const cruiser = this.vehicles.spawnVehicle(
      'police_cruiser_1',
      'police_cruiser',
      'POLRI 101',
      '#0f172a',
      'carbon_slate',
      34,
      0.0,
      -18,
      Math.PI,
    );
    this.scene.add(cruiser.root);

    const amb = this.vehicles.spawnVehicle(
      'ambulance_1',
      'ambulance',
      'RSN 911',
      '#f8fafc',
      'carbon_slate',
      -34,
      0.0,
      -18,
      Math.PI,
    );
    this.scene.add(amb.root);

    // 7. Spawn Local Realistic Humanoid Character
    this.localChar = new HumanoidCharacter(this.texFactory);
    this.localChar.root.position.copy(this.playerPos);
    this.localChar.root.rotation.y = this.playerYaw;
    this.localChar.setOutfit(this.opts.outfitId);
    this.scene.add(this.localChar.root);
    this.loadWeaponState();
    this.spawnCombatNpcs();

    this.applyTimeOfDay(this.settings.timeOfDay);
    this.bindEvents();

    // 7b. Asynchronously extract 6-channel PBR maps from AI source scans & hot-swap live materials
    void this.texFactory.loadPhotorealisticMaps((maps) => {
      if (this.disposed) return;
      this.processedPbrCount = maps.length;
      this.cbs.onPbrMapsReady?.(maps);
      this.cbs.onNotice(
        `${maps.length} set tekstur PBR 6-channel aktif (Albedo, Normal, Roughness, Metallic, AO, Height).`,
      );
    });

    // 7c. Automatically load any permanently saved custom .glb models from the server
    void this.loadPermanentModels();

    // 8. Connect to Authoritative Colyseus Multiplayer Server
    this.startPingProbe();
    void this.mp.connect(
      {
        name: this.opts.playerName,
        uid: this.opts.uid,
        jobCode: this.opts.jobCode,
        isOnDuty: this.opts.isOnDuty,
        outfitId: this.opts.outfitId,
        x: this.playerPos.x,
        y: this.playerPos.y,
        z: this.playerPos.z,
        yaw: this.playerYaw,
      },
      {
        onConnected: () => {
          this.cbs.onNotice('Terhubung ke server online Distrik Nusantara.');
        },
        onDisconnected: () => {
          this.cbs.onNotice('Koneksi multiplayer terputus.');
        },
        onStateSnapshot: (players, vehs, serverTime) => {
          this.handleRemoteSnapshot(players, vehs, serverTime);
        },
        onChat: (msg) => this.cbs.onChatMessage(msg),
        onNotice: (text) => this.cbs.onNotice(text),
      },
    );

    // 9. Start Render Loop
    this.lastTime = performance.now();
    this.loop(this.lastTime);
  }

  private setupSkyAndLighting(): void {
    // Atmospheric Rayleigh-inspired Gradient Sky Dome
    this.skyMat = new THREE.ShaderMaterial({
      side: THREE.BackSide,
      depthWrite: false,
      uniforms: {
        uTopColor: { value: new THREE.Color(0x1f5ca8) },
        uHorizonColor: { value: new THREE.Color(0xc9ddef) },
        uSunDir: { value: new THREE.Vector3(0.5, 0.55, 0.45).normalize() },
        uSunColor: { value: new THREE.Color(0xfff1d2) },
      },
      vertexShader: `
        varying vec3 vWorldPos;
        void main() {
          vec4 wp = modelMatrix * vec4(position, 1.0);
          vWorldPos = wp.xyz;
          gl_Position = projectionMatrix * viewMatrix * wp;
        }
      `,
      fragmentShader: `
        uniform vec3 uTopColor;
        uniform vec3 uHorizonColor;
        uniform vec3 uSunDir;
        uniform vec3 uSunColor;
        varying vec3 vWorldPos;
        void main() {
          vec3 dir = normalize(vWorldPos);
          float h = clamp(dir.y * 1.15 + 0.08, 0.0, 1.0);
          vec3 col = mix(uHorizonColor, uTopColor, pow(h, 0.62));
          float sunDot = max(dot(dir, normalize(uSunDir)), 0.0);
          col += uSunColor * pow(sunDot, 24.0) * 0.18;
          col += uSunColor * smoothstep(0.9965, 0.9994, sunDot) * 1.55;
          gl_FragColor = vec4(col, 1.0);
        }
      `,
    });
    this.skyMesh = new THREE.Mesh(new THREE.SphereGeometry(2200, 28, 18), this.skyMat);
    this.scene.add(this.skyMesh);

    // Outdoor Daylight / Hemisphere bounce
    this.hemiLight = new THREE.HemisphereLight(0xbddaff, 0x5c5346, 0.78);
    this.scene.add(this.hemiLight);

    this.sunLight = new THREE.DirectionalLight(0xfff3dc, 1.92);
    this.sunLight.position.set(55, 72, 42);
    this.sunLight.castShadow = true;
    const sSize = this.isSoftwareGl ? 1024 : 2048;
    this.sunLight.shadow.mapSize.set(sSize, sSize);
    this.sunLight.shadow.camera.near = 10;
    this.sunLight.shadow.camera.far = 220;
    const d = 68;
    this.sunLight.shadow.camera.left = -d;
    this.sunLight.shadow.camera.right = d;
    this.sunLight.shadow.camera.top = d;
    this.sunLight.shadow.camera.bottom = -d;
    this.sunLight.shadow.bias = -0.00035;
    this.sunLight.shadow.normalBias = 0.035;
    this.scene.add(this.sunLight);
    this.scene.add(this.sunLight.target);
  }

  public applyTimeOfDay(hour: number): void {
    this.settings.timeOfDay = ((hour % 24) + 24) % 24;
    const t = this.settings.timeOfDay;
    const angle = ((t - 6) / 12) * Math.PI; // 6am horizon -> 12pm zenith -> 6pm horizon
    const elevation = Math.sin(angle);
    const azimuth = Math.cos(angle);
    const isNight = elevation < 0.05;
    const golden = Math.max(0, 1 - Math.abs(elevation - 0.16) * 4.5);

    const sunDir = new THREE.Vector3(azimuth * 0.85, Math.max(0.08, elevation), 0.42).normalize();
    this.skyMat.uniforms.uSunDir.value.copy(sunDir);

    if (isNight) {
      this.skyMat.uniforms.uTopColor.value.set(0x050b18);
      this.skyMat.uniforms.uHorizonColor.value.set(0x162238);
      this.skyMat.uniforms.uSunColor.value.set(0x9ec5ff);
      this.sunLight.color.set(0x8bb4ff);
      this.sunLight.intensity = 0.40;
      this.hemiLight.intensity = 0.40;
      this.scene.environmentIntensity = 0.38;
      if (this.bloomPass) {
        this.bloomPass.threshold = 1.05;
        this.bloomPass.strength = 0.2;
      }
      this.baseFogColor.set(0x101828);
      (this.scene.fog as THREE.FogExp2).color.copy(this.baseFogColor);
    } else if (golden > 0.25) {
      this.skyMat.uniforms.uTopColor.value.set(0x284d80);
      this.skyMat.uniforms.uHorizonColor.value.set(0xe9a97c);
      this.skyMat.uniforms.uSunColor.value.set(0xffb86c);
      this.sunLight.color.set(0xffcc91);
      this.sunLight.intensity = 1.65;
      this.hemiLight.intensity = 0.68;
      this.scene.environmentIntensity = 0.52;
      if (this.bloomPass) {
        this.bloomPass.threshold = 1.35;
        this.bloomPass.strength = 0.16;
      }
      this.baseFogColor.set(0xd2a88c);
      (this.scene.fog as THREE.FogExp2).color.copy(this.baseFogColor);
    } else {
      this.skyMat.uniforms.uTopColor.value.set(0x1d5ca8);
      this.skyMat.uniforms.uHorizonColor.value.set(0xc9dcef);
      this.skyMat.uniforms.uSunColor.value.set(0xfff4d9);
      this.sunLight.color.set(0xfff5e0);
      this.sunLight.intensity = 1.92;
      this.hemiLight.intensity = 0.78;
      this.scene.environmentIntensity = 0.62;
      if (this.bloomPass) {
        this.bloomPass.threshold = 1.7;
        this.bloomPass.strength = 0.14;
      }
      this.baseFogColor.set(0xc9d7e6);
      (this.scene.fog as THREE.FogExp2).color.copy(this.baseFogColor);
    }

    this.sunLight.position.set(
      this.playerPos.x + sunDir.x * 75,
      Math.max(18, sunDir.y * 92),
      this.playerPos.z + sunDir.z * 75,
    );
    this.sunLight.target.position.copy(this.playerPos);

    // Streetlight & curtain wall emissive intensity stay completely off during daylight
    const nightBoost = isNight ? 1.65 : golden > 0.3 ? 0.75 : 0.0;
    this.city.streetLightMaterials.forEach((m) => (m.emissiveIntensity = nightBoost));
    this.city.curtainEmissiveMaterials.forEach(
      (m) => (m.emissiveIntensity = isNight ? 0.58 : golden > 0.3 ? 0.26 : 0.0),
    );
    this.city.interiorLights.forEach((l) => (l.intensity = isNight ? 4.2 : 2.2));
  }

  public setTimeOfDay(hour: number): void {
    this.applyTimeOfDay(hour);
    this.mp.sendTimeOfDay(hour);
  }

  public setQualityPreset(preset: QualityPreset): void {
    this.settings.preset = preset;
    if (this.isSoftwareGl) return;
    if (preset === 'medium') {
      this.renderer.setPixelRatio(1);
      this.sunLight.shadow.mapSize.set(1024, 1024);
      if (this.bloomPass) this.bloomPass.enabled = false;
      this.settings.exposure = 0.96;
    } else if (preset === 'high') {
      this.renderer.setPixelRatio(Math.min(window.devicePixelRatio, 1.5));
      this.sunLight.shadow.mapSize.set(2048, 2048);
      if (this.bloomPass) this.bloomPass.enabled = true;
      this.settings.exposure = 0.98;
    } else {
      this.renderer.setPixelRatio(Math.min(window.devicePixelRatio, 2));
      this.sunLight.shadow.mapSize.set(4096, 4096);
      if (this.bloomPass) this.bloomPass.enabled = true;
      this.settings.exposure = 0.98;
    }
    this.renderer.toneMappingExposure = this.settings.exposure;
    if (this.composer) {
      const w = this.container.clientWidth || window.innerWidth;
      const h = this.container.clientHeight || window.innerHeight;
      this.composer.setPixelRatio(this.renderer.getPixelRatio());
      if (w > 0 && h > 0) this.composer.setSize(w, h);
    }
    this.sunLight.shadow.map?.dispose();
    this.sunLight.shadow.map = null;
  }

  public setCameraMode(mode: CameraMode): void {
    this.cameraMode = mode;
    if (mode !== 'orbit_inspect') this.qcFocus = 'none';
  }

  public setLightingPreset(preset: LightingPreset): void {
    const hour = preset === 'day' ? 12.5 : preset === 'sunset' ? 16.9 : 21.5;
    this.setTimeOfDay(hour);
  }

  public setQCFocus(target: QCFocusTarget): void {
    this.qcFocus = target;
    if (target === 'vehicle_ext') {
      this.qcOrbitYaw = 0.75;
      this.qcOrbitPitch = 0.2;
    } else if (target === 'character') {
      this.qcOrbitYaw = this.playerYaw + 0.35;
      this.qcOrbitPitch = 0.14;
    } else if (target === 'hospital' || target === 'police') {
      this.qcOrbitYaw = 0.18;
      this.qcOrbitPitch = 0.16;
    } else if (target === 'bank') {
      this.qcOrbitYaw = Math.PI - 0.18;
      this.qcOrbitPitch = 0.16;
    }
  }

  public setVehicleLODOverride(mode: VehicleLODOverride): void {
    this.vehicles.setLODOverride(mode);
  }

  public setJobAndUniform(jobCode: JobCode, isOnDuty: boolean, outfitId: OutfitId): void {
    this.currentJob = jobCode;
    this.currentDuty = isOnDuty;
    this.localChar.setOutfit(outfitId);
    this.mp.sendJobDuty(jobCode, isOnDuty);
    if (isOnDuty && jobCode === 'police') {
      this.activeTaskLabel = 'Patroli: Simpang Utara / Bank';
    } else if (isOnDuty && jobCode === 'nurse') {
      this.activeTaskLabel = 'IGD: Cek Area Triage Pasien';
    } else {
      this.activeTaskLabel = null;
    }
  }

  public setVehiclePaint(vehicleId: string, paintColor: string, interiorTheme: InteriorThemeId): void {
    this.vehicles.applyPaintAndTheme(vehicleId, paintColor, interiorTheme);
    this.mp.sendVehiclePaint(vehicleId, paintColor, interiorTheme);
  }

  public focusVehicle(vehicleId: string): void {
    const v = this.vehicles.vehicles.get(vehicleId);
    if (!v) return;
    this.qcFocus = 'none';
    this.isSeatedBench = false;
    this.cancelVehicleTransition(true);
    if (this.activeVehicle) this.exitVehicleImmediate();
    const tx = v.root.position.x + 2.4;
    const tz = v.root.position.z;
    const g = this.physics.raycastDown(tx, v.root.position.y + 3.0, tz, 6.0);
    this.isCrouching = false;
    this.physics.setCrouch(false);
    this.playerVel.set(0, 0, 0);
    this.playerPos.set(tx, g ? Math.max(0, g.pointY) : 0, tz);
    this.physics.teleportCharacter(this.playerPos.x, this.playerPos.y, this.playerPos.z);
    this.localChar.root.rotation.order = 'XYZ';
    this.camYaw = Math.atan2(v.root.position.x - this.playerPos.x, v.root.position.z - this.playerPos.z);
  }

  public getActiveBiomeLabel(x = this.playerPos.x, z = this.playerPos.z): string {
    if (Math.abs(x + 2800) < 220 && Math.abs(z) < 220) return 'Desa Rimba (Kota Hutan)';
    if (Math.abs(x - 2800) < 220 && Math.abs(z) < 220) return 'Kota Oasis (Kota Gurun)';
    if (Math.abs(x) < 1500 && z < -1440 && z > -2750) return 'Pegunungan Nusantara';
    if (x < -1600) return 'Hutan Tropis Rimba';
    if (x > 1600) return 'Padang Gurun Nusantara';
    if (Math.abs(x) < 420 && Math.abs(z) < 420) return 'Pusat Kota Besar';
    return 'Kawasan Kota Besar';
  }

  public teleportToRegion(region: 'city' | 'forest' | 'desert' | 'mountain'): void {
    this.qcFocus = 'none';
    this.isSeatedBench = false;
    this.cancelVehicleTransition(true);
    const tx = region === 'forest' ? -2800 : region === 'desert' ? 2800 : 0;
    const tz =
      region === 'city'
        ? 24
        : region === 'mountain'
          ? -1560
          : 2;
    const yaw =
      region === 'city' || region === 'mountain'
        ? Math.PI
        : Math.PI * 0.5;
    if (this.activeVehicle) {
      const v = this.activeVehicle;
      v.speed = 0;
      v.throttle = 0;
      v.brake = 0;
      v.steerAngle = 0;
      v.yaw = yaw;
      v.pitch = 0;
      v.roll = 0;
      v.suspensionCompression = [0, 0, 0, 0];
      v.root.position.set(tx, 0.02, tz);
      v.root.rotation.set(0, yaw, 0);
      v.bodyTilt.rotation.set(0, 0, 0);
      if (v.customGlbGroup) v.customGlbGroup.rotation.set(0, 0, 0);
      v.root.updateMatrixWorld(true);
      this.playerPos.set(tx, 0.02, tz);
      this.playerYaw = yaw;
      this.camYaw = yaw + Math.PI;
      this.physics.teleportCharacter(tx, 0.02, tz);
      this.localChar.root.position.set(tx, 0.02, tz);
    } else {
      this.isCrouching = false;
      this.physics.setCrouch(false);
      this.playerVel.set(0, 0, 0);
      this.playerPos.set(tx, 0.04, tz);
      this.playerYaw = yaw;
      this.camYaw = yaw + Math.PI;
      this.physics.teleportCharacter(tx, 0.04, tz);
      this.localChar.root.position.set(tx, 0.04, tz);
    }
    this.sunLight.target.position.copy(this.playerPos);
    this.camPosSmooth.set(tx - Math.sin(yaw) * 8, 4.2, tz - Math.cos(yaw) * 8);
    this.lastPersistPush = 0;
    const label =
      region === 'forest'
        ? 'Desa Rimba (Hutan — RS, Resto, SPBU)'
        : region === 'desert'
          ? 'Kota Oasis (Gurun — RS, Resto, SPBU)'
          : region === 'mountain'
            ? 'Pegunungan Nusantara (Gardu Pandang & Puncak 360M)'
            : 'Pusat Kota Besar Nusantara';
    this.cbs.onNotice(`Berpindah ke ${label}.`);
  }

  public sendChat(text: string): void {
    this.mp.sendChat(text);
  }

  public triggerRPAction(action: string, detail?: string): void {
    this.interactTimer = 0.7;
    this.mp.sendRPAction(action, detail);
  }

  private async loadPermanentModels(): Promise<void> {
    const merged = new Map<string, SavedModelRecord>();
    try {
      const localEntries = await listModelsFromIndexedDB();
      for (const entry of localEntries) {
        merged.set(entry.slot, entryToRecord(entry));
      }
    } catch {
      // ignore IndexedDB unavailable
    }
    try {
      const resp = await fetch('/api/models');
      if (resp.ok) {
        const data = (await resp.json()) as { models?: SavedModelRecord[] };
        for (const m of data.models || []) {
          merged.set(m.slot, m);
        }
      }
    } catch {
      // Built-in or IndexedDB models remain active when server has no saved GLB
    }
    for (const m of merged.values()) {
      if (this.disposed) return;
      if (this.manualSlotOverrides.has(m.slot)) continue;
      if (!m.spawned) continue;
      await this.applyModelPlacement(m, false);
    }
  }

  public getPlayerPlacementPose(slot: string): ModelSpawnPose {
    const item = getCatalogItem(slot);
    const dist = item?.category === 'character' ? 2.4 : 4.2;
    const x = this.playerPos.x + Math.sin(this.playerYaw) * dist;
    const z = this.playerPos.z + Math.cos(this.playerYaw) * dist;
    return {
      x: Math.round(x * 100) / 100,
      y: Math.max(0, Math.round(this.playerPos.y * 100) / 100),
      z: Math.round(z * 100) / 100,
      yaw: Math.round(this.playerYaw * 1000) / 1000,
    };
  }

  private removePlacedWorldModel(slot: string): void {
    const existing = this.placedCustomModels.get(slot);
    if (!existing) return;
    if (existing.mixer) {
      existing.mixer.stopAllAction();
      existing.mixer.uncacheRoot(existing.group);
    }
    this.scene.remove(existing.group);
    this.placedCustomModels.delete(slot);
  }

  private preparePlacedGroup(scene: THREE.Group, pose: ModelSpawnPose): THREE.Group {
    const wrapper = new THREE.Group();
    const gHit = this.physics.raycastDown(pose.x, pose.y + 3.0, pose.z, 8.0);
    const groundY = gHit ? Math.max(0, gHit.pointY) : Math.max(0, pose.y);
    wrapper.position.set(pose.x, groundY, pose.z);
    wrapper.rotation.y = pose.yaw;
    scene.traverse((obj) => {
      if ((obj as THREE.Mesh).isMesh) {
        const mesh = obj as THREE.Mesh;
        const mats = Array.isArray(mesh.material) ? mesh.material : [mesh.material];
        const isShadow = mats.some((mat) => (mat?.name || '').toLowerCase() === 'shadow');
        if (isShadow) {
          mesh.visible = false;
        } else {
          mesh.castShadow = true;
          mesh.receiveShadow = true;
          mats.forEach((mat) => {
            const std = mat as THREE.MeshStandardMaterial;
            if (!std || !std.isMeshStandardMaterial) return;
            std.envMapIntensity = Math.min(std.envMapIntensity ?? 1, 0.72);
            const mName = (std.name || '').toLowerCase();
            if (
              !/(light|headlight|taillight|brake|blinker|indicator|signal|turn|led|lamp|neon|siren|screen|display|emissive|eye)/i.test(
                mName,
              ) &&
              std.emissiveIntensity > 0
            ) {
              std.emissiveIntensity = 0;
            }
          });
        }
      }
    });
    wrapper.add(scene);
    return wrapper;
  }

  private attachLoadedSlot(
    slot: string,
    scene: THREE.Group,
    animations: THREE.AnimationClip[],
    focusCamera: boolean,
    explicitPose?: ModelSpawnPose | null,
  ): void {
    const item = getCatalogItem(slot);
    if (!item) return;

    // Only world_prop variants spawn as standalone placed models; primary slots always attach to the real drivable vehicle/character
    if (item.attachTarget === 'world_prop') {
      this.removePlacedWorldModel(slot);
      const pose = explicitPose || this.getPlayerPlacementPose(slot);
      const wrapper = this.preparePlacedGroup(scene, pose);
      this.scene.add(wrapper);
      const isChar = item.category === 'character';
      let animator: HumanoidGLBAnimator | undefined;
      let mixer: THREE.AnimationMixer | undefined;
      if (isChar) {
        if (animations.length > 0) {
          mixer = new THREE.AnimationMixer(scene);
          mixer.clipAction(animations[0]).play();
        } else {
          const anim = new HumanoidGLBAnimator(scene);
          if (anim.isValid) animator = anim;
        }
      }
      this.placedCustomModels.set(slot, {
        group: wrapper,
        isChar,
        animator,
        mixer,
      });
      if (focusCamera) {
        this.focusPlacedModel(slot);
      }
      return;
    }

    const applyPrimaryPose = (vehId: string) => {
      if (!explicitPose) return;
      const veh = this.vehicles.vehicles.get(vehId);
      if (!veh) return;
      const gHit = this.physics.raycastDown(explicitPose.x, explicitPose.y + 3.0, explicitPose.z, 6.0);
      veh.root.position.set(explicitPose.x, gHit ? Math.max(0, gHit.pointY) : Math.max(0, explicitPose.y), explicitPose.z);
      veh.yaw = explicitPose.yaw;
      veh.root.rotation.y = explicitPose.yaw;
      veh.speed = 0;
    };

    if (item.attachTarget === 'gtr_hero_1') {
      applyPrimaryPose('gtr_hero_1');
      this.vehicles.attachCustomGLB('gtr_hero_1', scene);
      const profile = getSoundProfileForSlot(slot);
      if (profile) this.vehicles.setSoundProfile('gtr_hero_1', profile);
      if (focusCamera) this.setQCFocus('vehicle_ext');
    } else if (item.attachTarget === 'police_cruiser_1') {
      applyPrimaryPose('police_cruiser_1');
      this.vehicles.attachCustomGLB('police_cruiser_1', scene);
      const profile = getSoundProfileForSlot(slot);
      if (profile) this.vehicles.setSoundProfile('police_cruiser_1', profile);
      if (focusCamera) this.focusVehicle('police_cruiser_1');
    } else if (item.attachTarget === 'ambulance_1') {
      applyPrimaryPose('ambulance_1');
      this.vehicles.attachCustomGLB('ambulance_1', scene);
      const profile = getSoundProfileForSlot(slot);
      if (profile) this.vehicles.setSoundProfile('ambulance_1', profile);
      if (focusCamera) this.focusVehicle('ambulance_1');
    } else {
      // Cache a pristine clone for remote players before attaching to localChar
      const clonedTemplate = cloneSkinnedScene(scene) as THREE.Group;
      this.permanentCharTemplate = {
        scene: clonedTemplate,
        animations: animations.slice(),
      };
      this.localChar.attachCustomGLB(scene, animations);
      this.remotePlayers.forEach((vis) => {
        const rc = cloneSkinnedScene(clonedTemplate) as THREE.Group;
        vis.char.attachCustomGLB(rc, animations.slice());
      });
      if (focusCamera) this.setQCFocus('character');
    }
  }

  public focusPlacedModel(slot: string): void {
    const existing = this.placedCustomModels.get(slot);
    if (existing) {
      this.cancelVehicleTransition(true);
      if (this.activeVehicle) this.exitVehicleImmediate();
      this.isSeatedBench = false;
      this.qcFocus = 'none';
      const p = existing.group.position;
      this.camYaw = Math.atan2(p.x - this.playerPos.x, p.z - this.playerPos.z);
      const dist = existing.isChar ? 2.6 : 4.8;
      if (this.playerPos.distanceTo(p) > 25) {
        const tx = p.x + dist;
        const tz = p.z;
        const gHit = this.physics.raycastDown(tx, p.y + 3.0, tz, 6.0);
        this.isCrouching = false;
        this.physics.setCrouch(false);
        this.playerVel.set(0, 0, 0);
        this.playerPos.set(tx, gHit ? Math.max(0, gHit.pointY) : Math.max(0, p.y), tz);
        this.physics.teleportCharacter(this.playerPos.x, this.playerPos.y, this.playerPos.z);
        this.localChar.root.rotation.order = 'XYZ';
        this.camYaw = Math.atan2(p.x - this.playerPos.x, p.z - this.playerPos.z);
      }
      this.cameraMode = 'third_person';
      return;
    }
    const item = getCatalogItem(slot);
    if (!item) return;
    if (item.attachTarget === 'gtr_hero_1') this.setQCFocus('vehicle_ext');
    else if (item.attachTarget === 'police_cruiser_1') this.focusVehicle('police_cruiser_1');
    else if (item.attachTarget === 'ambulance_1') this.focusVehicle('ambulance_1');
    else if (item.attachTarget === 'local_char') this.setQCFocus('character');
  }

  public async applyModelPlacement(record: SavedModelRecord, focusCamera = false): Promise<void> {
    if (!record.spawned) {
      this.resetCustomGLB(record.slot);
      return;
    }
    const item = getCatalogItem(record.slot);
    if (!item) return;
    // Jika hanya pindah posisi untuk world_prop yang sudah terpasang, cukup pindahkan grup tanpa reload .glb
    const existing = this.placedCustomModels.get(record.slot);
    if (existing && record.spawnPose && item.attachTarget === 'world_prop') {
      const gHit = this.physics.raycastDown(record.spawnPose.x, record.spawnPose.y + 3.0, record.spawnPose.z, 8.0);
      const groundY = gHit ? Math.max(0, gHit.pointY) : Math.max(0, record.spawnPose.y);
      existing.group.position.set(record.spawnPose.x, groundY, record.spawnPose.z);
      existing.group.rotation.y = record.spawnPose.yaw;
      if (focusCamera) this.focusPlacedModel(record.slot);
      return;
    }
    const loaded = await this.assetPipeline.loadCustomGLB(record.url, {
      targetMaxDim: item.maxDim,
      groundAtZero: true,
      category: item.category === 'character' ? 'character' : 'vehicle',
      bypassCache: true,
    });
    if (this.disposed) return;
    this.attachLoadedSlot(
      record.slot,
      loaded.scene,
      loaded.animations,
      focusCamera,
      record.spawnPose,
    );
  }

  public async previewCustomGLB(
    slot: string,
    file: File,
    existingPose?: ModelSpawnPose | null,
  ): Promise<GLBValidationReport> {
    this.manualSlotOverrides.add(slot);
    const item = getCatalogItem(slot);
    const isChar = item?.category === 'character';
    const maxDim = item?.maxDim ?? 4.8;
    const loaded = await this.assetPipeline.loadCustomGLB(file, {
      targetMaxDim: maxDim,
      groundAtZero: true,
      category: isChar ? 'character' : 'vehicle',
    });
    this.attachLoadedSlot(
      slot,
      loaded.scene,
      loaded.animations,
      true,
      item?.attachTarget === 'world_prop' ? (existingPose ?? this.getPlayerPlacementPose(slot)) : null,
    );
    return loaded.report;
  }

  public resetCustomGLB(slot: string): void {
    this.manualSlotOverrides.add(slot);
    this.removePlacedWorldModel(slot);
    const item = getCatalogItem(slot);
    if (!item) return;
    if (item.attachTarget === 'gtr_hero_1') this.vehicles.detachCustomGLB('gtr_hero_1');
    else if (item.attachTarget === 'police_cruiser_1') this.vehicles.detachCustomGLB('police_cruiser_1');
    else if (item.attachTarget === 'ambulance_1') this.vehicles.detachCustomGLB('ambulance_1');
    else if (item.attachTarget === 'local_char') {
      this.permanentCharTemplate = null;
      this.localChar.detachCustomGLB();
      this.remotePlayers.forEach((vis) => vis.char.detachCustomGLB());
    }
  }

  public async reloadSavedGLBSlot(
    slot: string,
    url: string,
    spawned = true,
    spawnPose?: ModelSpawnPose | null,
  ): Promise<void> {
    if (!spawned) {
      this.resetCustomGLB(slot);
      return;
    }
    const item = getCatalogItem(slot);
    if (!item) return;
    const loaded = await this.assetPipeline.loadCustomGLB(url, {
      targetMaxDim: item.maxDim,
      groundAtZero: true,
      category: item.category === 'character' ? 'character' : 'vehicle',
      bypassCache: true,
    });
    if (this.disposed) return;
    this.attachLoadedSlot(
      slot,
      loaded.scene,
      loaded.animations,
      false,
      item.attachTarget === 'world_prop' ? spawnPose : null,
    );
  }

  private handleRemoteSnapshot(
    players: Map<string, RemotePlayerSnapshot>,
    vehs: Map<string, RemoteVehicleSnapshot>,
    serverTime: number,
  ): void {
    this.remoteVehCache = vehs;
    if (Number.isFinite(serverTime)) {
      if (this.lastServerTime !== null && Math.abs(serverTime - this.lastServerTime) > 0.05) {
        this.applyTimeOfDay(serverTime);
      }
      this.lastServerTime = serverTime;
    }

    // Sync remote vehicles not currently driven by local player
    vehs.forEach((rv, id) => {
      const localV = this.vehicles.vehicles.get(id);
      if (!localV) return;
      localV.driverSessionId = rv.driverId;
      if (rv.paintColor !== localV.paintColor || rv.interiorTheme !== localV.interiorTheme) {
        this.vehicles.applyPaintAndTheme(id, rv.paintColor, rv.interiorTheme as InteriorThemeId);
      }
      if (!this.activeVehicle || this.activeVehicle.id !== id) {
        const nextPos = new THREE.Vector3(rv.x, Math.max(0, rv.y), rv.z);
        const nextQuat = new THREE.Quaternion(rv.qx, rv.qy, rv.qz, rv.qw);
        if (nextQuat.lengthSq() > 0.001) nextQuat.normalize();
        localV.root.position.lerp(nextPos, 0.35);
        localV.root.quaternion.slerp(nextQuat, 0.35);
        const euler = new THREE.Euler().setFromQuaternion(localV.root.quaternion, 'YXZ');
        localV.yaw = euler.y;
        localV.speed = rv.speed;
        localV.steerAngle = rv.steer;
        localV.brake = rv.brake;
        localV.headlightsOn = rv.headlights;
        localV.sirenOn = rv.siren;
        localV.signalState = rv.signal;
      }
    });

    // Sync remote players
    const seen = new Set<string>();
    players.forEach((rp, id) => {
      if (id === this.mp.sessionId) return;
      seen.add(id);
      let vis = this.remotePlayers.get(id);
      if (!vis) {
        const ch = new HumanoidCharacter(this.texFactory, rp.name);
        ch.root.position.set(rp.x, rp.y, rp.z);
        ch.root.rotation.y = rp.yaw;
        ch.setOutfit(rp.outfitId as OutfitId);
        if (this.permanentCharTemplate) {
          const rc = cloneSkinnedScene(this.permanentCharTemplate.scene) as THREE.Group;
          ch.attachCustomGLB(rc, this.permanentCharTemplate.animations.slice());
        }
        this.scene.add(ch.root);
        vis = {
          char: ch,
          targetPos: new THREE.Vector3(rp.x, rp.y, rp.z),
          targetYaw: rp.yaw,
          snap: rp,
        };
        this.remotePlayers.set(id, vis);
      } else {
        vis.targetPos.set(rp.x, rp.y, rp.z);
        vis.targetYaw = rp.yaw;
        vis.snap = rp;
        if (vis.char.currentOutfit !== rp.outfitId) {
          vis.char.setOutfit(rp.outfitId as OutfitId);
        }
      }
    });

    this.remotePlayers.forEach((vis, id) => {
      if (!seen.has(id)) {
        this.scene.remove(vis.char.root);
        vis.char.dispose();
        this.remotePlayers.delete(id);
      }
    });
  }

  private findNearestVehicle(maxDist = 4.2): VehicleInstance | null {
    let best: VehicleInstance | null = null;
    let bestD = maxDist;
    this.vehicles.vehicles.forEach((v) => {
      const d = v.root.position.distanceTo(this.playerPos);
      if (d < bestD) {
        bestD = d;
        best = v;
      }
    });
    return best;
  }

  private findNearestInteractable(): InteractableSpot | null {
    if (this.activeVehicle) return null;
    let best: InteractableSpot | null = null;
    let bestD = Infinity;
    for (const spot of this.city.interactables) {
      const d = Math.hypot(this.playerPos.x - spot.x, this.playerPos.z - spot.z);
      if (d <= spot.radius && d < bestD) {
        bestD = d;
        best = spot;
      }
    }
    return best;
  }

  private computeVehicleExitTarget(v: VehicleInstance): {
    side: 'left' | 'right';
    worldPos: THREE.Vector3;
  } {
    const up = new THREE.Vector3(0, 1, 0);
    const standLeft = v.customStandOffsetLocal
      ? v.customStandOffsetLocal.left.clone()
      : v.exitOffsetLocal.clone();
    const standRight = v.customStandOffsetLocal
      ? v.customStandOffsetLocal.right.clone()
      : new THREE.Vector3(-v.exitOffsetLocal.x, v.exitOffsetLocal.y, v.exitOffsetLocal.z);
    const leftOffset = standLeft.applyAxisAngle(up, v.yaw);
    const rightOffset = standRight.applyAxisAngle(up, v.yaw);
    const backOffset = new THREE.Vector3(0, 0, -2.9).applyAxisAngle(up, v.yaw);

    let side: 'left' | 'right' = 'left';
    let chosenOffset = leftOffset;
    const hitLeft = this.physics.raycastSegment(
      v.root.position.x,
      v.root.position.y + 0.9,
      v.root.position.z,
      leftOffset.x,
      0,
      leftOffset.z,
      Math.hypot(leftOffset.x, leftOffset.z) + 0.45,
    );
    if (hitLeft !== null) {
      const hitRight = this.physics.raycastSegment(
        v.root.position.x,
        v.root.position.y + 0.9,
        v.root.position.z,
        rightOffset.x,
        0,
        rightOffset.z,
        Math.hypot(rightOffset.x, rightOffset.z) + 0.45,
      );
      if (hitRight === null) {
        side = 'right';
        chosenOffset = rightOffset;
      } else {
        chosenOffset = backOffset;
      }
    }
    const exitX = Math.max(-4880, Math.min(4880, v.root.position.x + chosenOffset.x));
    const exitZ = Math.max(-4880, Math.min(4880, v.root.position.z + chosenOffset.z));
    const gHit = this.physics.raycastDown(exitX, v.root.position.y + 2.0, exitZ, 4.0);
    return {
      side,
      worldPos: new THREE.Vector3(exitX, gHit ? Math.max(0.02, gHit.pointY) : 0.02, exitZ),
    };
  }

  private computeDriverStandLocal(v: VehicleInstance, side: 'left' | 'right'): THREE.Vector3 {
    if (v.customStandOffsetLocal) {
      return v.customStandOffsetLocal[side].clone();
    }
    return new THREE.Vector3(
      side === 'left' ? v.exitOffsetLocal.x : -v.exitOffsetLocal.x,
      0,
      v.driverSeatLocal.z - 0.12,
    );
  }

  private computeApproachWaypoints(
    v: VehicleInstance,
    fromWorld: THREE.Vector3,
    side: 'left' | 'right',
  ): THREE.Vector3[] {
    v.root.updateMatrixWorld(true);
    const rootInv = v.root.matrixWorld.clone().invert();
    const localStart = fromWorld.clone().applyMatrix4(rootInv);
    const standLocal = this.computeDriverStandLocal(v, side);
    const sideSign = side === 'left' ? 1 : -1;
    const clearHalfW = Math.max(v.width * 0.5 + 0.58, Math.abs(standLocal.x) + 0.05);
    const clearHalfL = v.length * 0.5 + 0.68;

    const toGroundedWorld = (lx: number, lz: number): THREE.Vector3 => {
      const wp = new THREE.Vector3(lx, 0, lz).applyMatrix4(v.root.matrixWorld);
      const hit = this.physics.raycastDown(wp.x, v.root.position.y + 2.0, wp.z, 4.0);
      wp.y = hit ? Math.max(0.02, hit.pointY) : Math.max(0.02, v.root.position.y);
      return wp;
    };

    const pts: THREE.Vector3[] = [];
    const onOppositeSide = localStart.x * sideSign < 0.15;
    const insideCarWidth = Math.abs(localStart.x) < clearHalfW - 0.25;
    const insideCarLen = Math.abs(localStart.z) < clearHalfL - 0.25;

    if (onOppositeSide && Math.abs(localStart.z) < clearHalfL - 0.15) {
      // Starting on passenger side: route neatly around the nearer bumper (front or rear)
      const goFront = localStart.z >= 0;
      const bumperZ = goFront ? clearHalfL : -clearHalfL;
      if (insideCarWidth) {
        // Step out clear of opposite side body first
        pts.push(toGroundedWorld(-sideSign * clearHalfW, localStart.z));
      }
      pts.push(toGroundedWorld(-sideSign * clearHalfW, bumperZ));
      pts.push(toGroundedWorld(sideSign * clearHalfW, bumperZ));
    } else if (insideCarLen && insideCarWidth) {
      // Right beside front hood or rear trunk edge: swing outward before walking alongside door
      const goFront = localStart.z >= 0;
      pts.push(toGroundedWorld(sideSign * clearHalfW, goFront ? clearHalfL : -clearHalfL));
    }

    const finalStand = toGroundedWorld(standLocal.x, standLocal.z);
    if (pts.length > 0 && pts[pts.length - 1].distanceTo(finalStand) < 0.35) {
      pts[pts.length - 1] = finalStand;
    } else {
      pts.push(finalStand);
    }
    return pts;
  }

  private cancelVehicleTransition(snapClose: boolean): void {
    if (!this.vehTransition) return;
    const vt = this.vehTransition;
    if (vt.mode === 'enter' && vt.stage === 'approach') {
      // Keep physics capsule synced right where the player stopped walking
      this.playerPos.copy(this.localChar.root.position);
      this.playerYaw = this.localChar.root.rotation.y;
      this.physics.teleportCharacter(this.playerPos.x, this.playerPos.y, this.playerPos.z);
      this.localChar.root.rotation.order = 'XYZ';
      this.localChar.root.rotation.set(0, this.playerYaw, 0);
    }
    if (snapClose) {
      this.vehicles.setDoorTarget(vt.vehicle, vt.side, 0);
    }
    if (vt.enterClaimed && !this.activeVehicle && vt.vehicle.driverSessionId === this.mp.sessionId) {
      vt.vehicle.driverSessionId = '';
      this.mp.sendVehicleExit();
    }
    this.vehTransition = null;
  }

  private enterVehicle(v: VehicleInstance): void {
    if (this.vehTransition) {
      // Pressing F again while walking toward the door cancels the approach cleanly
      if (this.vehTransition.mode === 'enter' && this.vehTransition.stage === 'approach') {
        this.cancelVehicleTransition(false);
      }
      return;
    }
    if (v.driverSessionId && v.driverSessionId !== this.mp.sessionId && this.mp.isConnected) {
      this.cbs.onNotice('Kendaraan sedang dikemudikan pemain lain.');
      return;
    }
    this.isSeatedBench = false;
    this.isCrouching = false;
    this.physics.setCrouch(false);
    this.audio.unlock();

    const side: 'left' | 'right' = 'left';
    const waypoints = this.computeApproachWaypoints(v, this.playerPos, side);
    const finalStand = waypoints[waypoints.length - 1];
    const distToDoor = Math.hypot(this.playerPos.x - finalStand.x, this.playerPos.z - finalStand.z);
    const startAtDoor = distToDoor < 0.42 && waypoints.length === 1;

    if (startAtDoor) {
      v.driverSessionId = this.mp.sessionId;
      this.mp.sendVehicleEnter(v.id);
      const soundProfile = VEHICLE_SOUND_PROFILES[v.soundProfile];
      const sirenHint = soundProfile.sirenMode !== 'none' ? ' · [J] Sirine' : '';
      this.cbs.onNotice(
        `Mengemudikan ${v.plate} (${soundProfile.shortLabel}) — [WASD] Jalan · [H] Klakson · [L] Lampu${sirenHint} · [V] Kamera · [F] Turun`,
      );
    }

    this.vehTransition = {
      mode: 'enter',
      stage: startAtDoor ? 'door' : 'approach',
      vehicle: v,
      side,
      t: 0,
      waypoints,
      waypointIdx: 0,
      startPos: this.playerPos.clone(),
      startYaw: this.playerYaw,
      exitWorldPos: finalStand.clone(),
      doorSoundPlayed: false,
      closeSoundPlayed: false,
      enterClaimed: startAtDoor,
    };
  }

  private exitVehicle(): void {
    if (!this.activeVehicle || this.vehTransition) return;
    const v = this.activeVehicle;
    const target = this.computeVehicleExitTarget(v);
    v.throttle = 0;
    v.brake = 1;
    v.steerAngle = 0;
    v.speed = 0;
    if (this.cameraMode === 'cockpit') this.cameraMode = 'third_person';
    this.audio.setHornActive(false);
    this.localChar.root.visible = true;
    this.activeVehicle = null;
    this.vehTransition = {
      mode: 'exit',
      stage: 'door',
      vehicle: v,
      side: target.side,
      t: 0,
      waypoints: [],
      waypointIdx: 0,
      startPos: this.localChar.root.position.clone(),
      startYaw: v.yaw,
      exitWorldPos: target.worldPos,
      doorSoundPlayed: false,
      closeSoundPlayed: false,
      enterClaimed: false,
    };
    this.mp.sendVehicleExit();
  }

  private exitVehicleImmediate(): void {
    if (!this.activeVehicle) return;
    const v = this.activeVehicle;
    const target = this.computeVehicleExitTarget(v);
    this.playerPos.copy(target.worldPos);
    this.playerYaw = v.yaw;
    this.physics.teleportCharacter(this.playerPos.x, this.playerPos.y, this.playerPos.z);
    this.localChar.root.rotation.order = 'XYZ';
    this.localChar.root.rotation.set(0, v.yaw, 0);
    this.localChar.root.visible = true;
    if (this.cameraMode === 'cockpit') this.cameraMode = 'third_person';
    v.throttle = 0;
    v.brake = 1;
    v.steerAngle = 0;
    v.speed = 0;
    v.driverSessionId = '';
    this.activeVehicle = null;
    this.audio.setHornActive(false);
    this.mp.sendVehicleExit();
  }

  private onWindowBlur = () => {
    this.keys.clear();
    this.clearTouchControls();
    this.audio.setHornActive(false);
    this.isPointerDragging = false;
    this.activeTouches.clear();
    this.lastPinchDist = 0;
  };

  private onVisibilityChange = () => {
    if (document.hidden) this.onWindowBlur();
  };

  private onContextMenu = (e: MouseEvent) => e.preventDefault();

  private onWebGLContextLost = (e: Event) => {
    e.preventDefault();
    this.cbs.onNotice('Konteks grafis 3D sempat terputus — mencoba memulihkan...');
  };

  private bindEvents(): void {
    window.addEventListener('resize', this.onResize);
    window.addEventListener('keydown', this.onKeyDown);
    window.addEventListener('keyup', this.onKeyUp);
    window.addEventListener('blur', this.onWindowBlur);
    document.addEventListener('visibilitychange', this.onVisibilityChange);
    const el = this.renderer.domElement;
    el.style.touchAction = 'none';
    el.addEventListener('webglcontextlost', this.onWebGLContextLost);
    el.addEventListener('mousedown', this.onMouseDown);
    window.addEventListener('mouseup', this.onMouseUp);
    window.addEventListener('mousemove', this.onMouseMove);
    el.addEventListener('touchstart', this.onTouchStart, { passive: false });
    el.addEventListener('touchmove', this.onTouchMove, { passive: false });
    el.addEventListener('touchend', this.onTouchEnd);
    el.addEventListener('touchcancel', this.onTouchEnd);
    el.addEventListener('wheel', this.onWheel, { passive: true });
    el.addEventListener('contextmenu', this.onContextMenu);
  }

  public setTouchMove(x: number, y: number): void {
    this.touchMoveX = THREE.MathUtils.clamp(x, -1, 1);
    this.touchMoveY = THREE.MathUtils.clamp(y, -1, 1);
  }

  public setTouchActions(partial: {
    sprint?: boolean;
    jump?: boolean;
    throttle?: number;
    brake?: number;
    steer?: number;
    handbrake?: boolean;
  }): void {
    if (typeof partial.sprint === 'boolean') this.touchSprint = partial.sprint;
    if (typeof partial.jump === 'boolean') this.touchJump = partial.jump;
    if (typeof partial.throttle === 'number') {
      this.touchThrottle = THREE.MathUtils.clamp(partial.throttle, 0, 1);
    }
    if (typeof partial.brake === 'number') {
      this.touchBrake = THREE.MathUtils.clamp(partial.brake, 0, 1);
    }
    if (typeof partial.steer === 'number') {
      this.touchSteer = THREE.MathUtils.clamp(partial.steer, -1, 1);
    }
    if (typeof partial.handbrake === 'boolean') this.touchHandbrake = partial.handbrake;
  }

  public clearTouchControls(): void {
    this.touchMoveX = 0;
    this.touchMoveY = 0;
    this.touchSprint = false;
    this.touchJump = false;
    this.touchThrottle = 0;
    this.touchBrake = 0;
    this.touchSteer = 0;
    this.touchHandbrake = false;
  }

  public triggerEnterExitVehicle(): void {
    if (this.activeVehicle) this.exitVehicle();
    else {
      const nearVeh = this.findNearestVehicle(4.4);
      if (nearVeh) this.enterVehicle(nearVeh);
    }
  }

  public triggerInteract(): void {
    if (this.isSeatedBench) {
      this.isSeatedBench = false;
      this.playerPos.z -= 0.7;
      this.physics.teleportCharacter(this.playerPos.x, this.playerPos.y, this.playerPos.z);
      return;
    }
    const spot = this.findNearestInteractable();
    if (!spot) return;
    if (this.activeVehicle && spot.kind !== 'gas_station') return;
    this.interactTimer = 0.65;
    if (spot.kind === 'bench') {
      this.isSeatedBench = true;
      this.playerPos.set(spot.x, spot.y, spot.z);
      this.playerYaw = spot.facingYaw ?? Math.PI;
      this.physics.teleportCharacter(this.playerPos.x, this.playerPos.y, this.playerPos.z);
    }
    this.cbs.onInteractSpot(spot);
  }

  public triggerContextAction(): void {
    if (this.activeVehicle) {
      this.exitVehicle();
      return;
    }
    const nearVeh = this.findNearestVehicle(4.4);
    if (nearVeh) {
      this.enterVehicle(nearVeh);
      return;
    }
    this.triggerInteract();
  }

  public toggleCrouch(): void {
    if (this.activeVehicle) return;
    const next = !this.isCrouching;
    this.isCrouching = this.physics.setCrouch(next);
  }

  private setCombatHint(msg: string, duration = 2.6): void {
    this.combatHint = msg;
    this.combatHintTimer = duration;
  }

  private loadWeaponState(): void {
    try {
      const raw = localStorage.getItem('nusantara_weapons_v1');
      if (!raw) return;
      const parsed = JSON.parse(raw) as Partial<{
        pistolOwned: boolean;
        pistolEquipped: boolean;
        ammoInMag: number;
        ammoReserve: number;
      }>;
      this.pistolOwned = Boolean(parsed.pistolOwned);
      this.ammoInMag = Math.max(0, Math.min(15, Number(parsed.ammoInMag ?? 0)));
      this.ammoReserve = Math.max(0, Math.min(300, Number(parsed.ammoReserve ?? 0)));
      this.pistolEquipped = this.pistolOwned && Boolean(parsed.pistolEquipped);
      this.localChar.setPistolEquipped(this.pistolEquipped);
    } catch {
      // ignore corrupted local cache
    }
  }

  private saveWeaponState(): void {
    try {
      localStorage.setItem(
        'nusantara_weapons_v1',
        JSON.stringify({
          pistolOwned: this.pistolOwned,
          pistolEquipped: this.pistolEquipped,
          ammoInMag: this.ammoInMag,
          ammoReserve: this.ammoReserve,
        }),
      );
    } catch {
      // ignore storage quota failures
    }
  }

  private spawnCombatNpcs(): void {
    const specs: {
      name: string;
      outfit: OutfitId;
      x: number;
      z: number;
      yaw: number;
      role: string;
      isSeller: boolean;
    }[] = [
      {
        name: 'Penjual Senjata',
        outfit: 'civilian',
        x: 2955.4,
        z: 42,
        yaw: -Math.PI * 0.5,
        role: 'Penjual Pasar Gelap',
        isSeller: true,
      },
      {
        name: 'Preman Plaza',
        outfit: 'civilian',
        x: 4,
        z: 28,
        yaw: Math.PI * 0.85,
        role: 'Warga',
        isSeller: false,
      },
      {
        name: 'Petarung Kota',
        outfit: 'civilian',
        x: -6,
        z: 26,
        yaw: Math.PI * 0.15,
        role: 'Warga',
        isSeller: false,
      },
      {
        name: 'Penjaga Gurun',
        outfit: 'police',
        x: 2939,
        z: 38,
        yaw: -Math.PI * 0.35,
        role: 'Penjaga Gurun',
        isSeller: false,
      },
    ];
    for (const sp of specs) {
      const ch = new HumanoidCharacter(this.texFactory, sp.name);
      ch.setOutfit(sp.outfit);
      ch.root.position.set(sp.x, 0, sp.z);
      ch.root.rotation.y = sp.yaw;
      this.scene.add(ch.root);
      this.combatNpcs.push({
        char: ch,
        pos: new THREE.Vector3(sp.x, 0, sp.z),
        yaw: sp.yaw,
        hp: 100,
        state: 'alive',
        downTimer: 0,
        fallT: 0,
        role: sp.role,
        isSeller: sp.isSeller,
      });
    }
  }

  public setPistolEquipped(eq: boolean): void {
    if (eq && !this.pistolOwned) {
      this.setCombatHint('Belum punya Pistol 9mm — beli di Toko Senjata Gurun.');
      return;
    }
    this.pistolEquipped = eq;
    this.localChar.setPistolEquipped(eq);
    this.saveWeaponState();
    this.setCombatHint(eq ? `Pistol 9mm siap (${this.ammoInMag}/${this.ammoReserve}).` : 'Tangan kosong aktif.');
  }

  public grantGunShopPurchase(itemId: 'pistol_9mm' | 'ammo_9mm'): void {
    if (itemId === 'pistol_9mm') {
      this.pistolOwned = true;
      this.ammoInMag = 15;
      this.ammoReserve = Math.min(300, this.ammoReserve + 15);
      this.pistolEquipped = true;
      this.localChar.setPistolEquipped(true);
      this.setCombatHint('Pistol 9mm dibeli & terpasang (+15 peluru mag +15 cadangan).');
    } else {
      this.ammoReserve = Math.min(300, this.ammoReserve + 15);
      if (this.ammoInMag === 0 && this.pistolOwned) {
        this.reloadPistol();
      } else {
        this.setCombatHint(`+15 Peluru 9mm dibeli (cadangan: ${this.ammoReserve}).`);
      }
    }
    this.saveWeaponState();
  }

  public teleportToGunShop(): void {
    if (this.activeVehicle) this.exitVehicle();
    this.isSeatedBench = false;
    this.isCrouching = false;
    this.physics.setCrouch(false);
    this.playerPos.set(2934, 0.05, 42);
    this.playerYaw = Math.PI * 0.5;
    this.camYaw = Math.PI * 1.5;
    this.physics.teleportCharacter(this.playerPos.x, this.playerPos.y, this.playerPos.z);
    this.localChar.root.position.copy(this.playerPos);
    this.localChar.root.rotation.y = this.playerYaw;
    this.setCombatHint('Tiba di depan Toko Senjata Gurun — masuk lewat pintu depan!');
    this.cbs.onNotice('Tiba di depan Toko Senjata Gurun (Kota Oasis). Masuk ke dalam & bicara dengan penjual!');
  }

  public reloadPistol(): void {
    if (!this.pistolOwned || !this.pistolEquipped) return;
    if (this.ammoInMag >= 15) {
      this.setCombatHint('Magasen sudah penuh (15/15).', 1.6);
      return;
    }
    if (this.ammoReserve <= 0) {
      this.setCombatHint('Peluru cadangan habis! Beli di Toko Senjata Gurun.', 2.4);
      return;
    }
    const need = 15 - this.ammoInMag;
    const take = Math.min(need, this.ammoReserve);
    this.ammoInMag += take;
    this.ammoReserve -= take;
    this.saveWeaponState();
    this.setCombatHint(`Reload selesai: ${this.ammoInMag}/${this.ammoReserve}`, 1.8);
  }

  public triggerPunch(): void {
    if (this.activeVehicle || this.isSeatedBench || this.attackTimer > 0.08) return;
    const fwdX = Math.sin(this.playerYaw);
    const fwdZ = Math.cos(this.playerYaw);

    // Check for downed NPC within stomp range first
    let stompTarget: (typeof this.combatNpcs)[number] | null = null;
    let bestDist = 2.8;
    for (const npc of this.combatNpcs) {
      if (npc.isSeller || npc.state !== 'down') continue;
      const d = Math.hypot(npc.pos.x - this.playerPos.x, npc.pos.z - this.playerPos.z);
      if (d < bestDist) {
        bestDist = d;
        stompTarget = npc;
      }
    }

    if (stompTarget) {
      this.attackAnim = 'stomp';
      this.attackDuration = 0.56;
      this.attackTimer = 0.56;
      this.comboStep = 0;
      this.comboWindow = 0;
      stompTarget.hp = Math.max(0, stompTarget.hp - 36);
      stompTarget.downTimer = Math.max(stompTarget.downTimer, 3.2);
      if (stompTarget.hp <= 0) {
        stompTarget.state = 'ko';
        stompTarget.downTimer = 6.0;
        this.setCombatHint(`INJAK! ${stompTarget.role} KO!`, 2.4);
      } else {
        this.setCombatHint(`INJAK! (${Math.round(stompTarget.hp)} HP tersisa)`, 1.8);
      }
      return;
    }

    // 3-hit combo: jab -> cross -> hook (knockdown)
    if (this.comboWindow <= 0) this.comboStep = 0;
    const step = this.comboStep;
    this.comboStep = (this.comboStep + 1) % 3;
    this.comboWindow = 1.15;

    let dmg = 22;
    let knockdown = false;
    let label = 'Jab Kiri';
    if (step === 0) {
      this.attackAnim = 'punch_jab';
      this.attackDuration = 0.3;
      dmg = 22;
      label = 'Jab Kiri';
    } else if (step === 1) {
      this.attackAnim = 'punch_cross';
      this.attackDuration = 0.34;
      dmg = 26;
      label = 'Cross Kanan';
    } else {
      this.attackAnim = 'punch_hook';
      this.attackDuration = 0.44;
      dmg = 34;
      knockdown = true;
      label = 'Hook Kuat!';
    }
    this.attackTimer = this.attackDuration;

    // Hit check against nearest standing non-seller NPC in front cone
    let hitNpc: (typeof this.combatNpcs)[number] | null = null;
    let hitDist = 2.7;
    for (const npc of this.combatNpcs) {
      if (npc.isSeller || npc.state === 'ko') continue;
      const dx = npc.pos.x - this.playerPos.x;
      const dz = npc.pos.z - this.playerPos.z;
      const d = Math.hypot(dx, dz);
      if (d > hitDist || d < 0.01) continue;
      const dot = (dx / d) * fwdX + (dz / d) * fwdZ;
      if (dot > 0.25) {
        hitDist = d;
        hitNpc = npc;
      }
    }

    if (hitNpc) {
      hitNpc.hp = Math.max(0, hitNpc.hp - dmg);
      if (knockdown || hitNpc.hp <= 0) {
        hitNpc.state = hitNpc.hp <= 0 ? 'ko' : 'down';
        hitNpc.downTimer = hitNpc.hp <= 0 ? 6.0 : 4.8;
        this.setCombatHint(`${label} — Lawan jatuh! Dekati & Pukul untuk MENGINJAK!`, 2.8);
      } else {
        this.setCombatHint(`${label} mengenai target (${Math.round(hitNpc.hp)} HP)`, 1.5);
      }
    } else {
      this.setCombatHint(`Kombo: ${label}`, 0.9);
    }
  }

  public triggerShoot(): void {
    if (this.activeVehicle || this.isSeatedBench) return;
    if (!this.pistolOwned || !this.pistolEquipped) {
      this.setCombatHint('Keluarkan Pistol 9mm dari Tas dahulu!');
      return;
    }
    if (this.attackTimer > 0.14) return;
    if (this.ammoInMag <= 0) {
      if (this.ammoReserve > 0) {
        this.reloadPistol();
      } else {
        this.setCombatHint('Amunisi habis! Beli peluru di Toko Senjata Gurun.');
      }
      return;
    }

    this.ammoInMag -= 1;
    this.saveWeaponState();
    this.attackAnim = 'pistol_shoot';
    this.attackDuration = 0.22;
    this.attackTimer = 0.22;
    this.localChar.flashMuzzle();
    this.playGunshotSfx();

    const origin = new THREE.Vector3();
    this.localChar.getMuzzleWorldPos(origin);
    const dir = new THREE.Vector3(Math.sin(this.playerYaw), 0, Math.cos(this.playerYaw)).normalize();
    let maxDist = 42;
    let hitNpc: (typeof this.combatNpcs)[number] | null = null;

    for (const npc of this.combatNpcs) {
      if (npc.isSeller || npc.state === 'ko') continue;
      const toNpcX = npc.pos.x - origin.x;
      const toNpcZ = npc.pos.z - origin.z;
      const proj = toNpcX * dir.x + toNpcZ * dir.z;
      if (proj < 0.4 || proj > maxDist) continue;
      const perp = Math.abs(toNpcX * -dir.z + toNpcZ * dir.x);
      if (perp <= 0.65) {
        maxDist = proj;
        hitNpc = npc;
      }
    }

    const endPt = origin.clone().addScaledVector(dir, maxDist);
    this.spawnTracer(origin, endPt);

    if (hitNpc) {
      hitNpc.hp = Math.max(0, hitNpc.hp - 48);
      hitNpc.state = hitNpc.hp <= 0 ? 'ko' : 'down';
      hitNpc.downTimer = hitNpc.hp <= 0 ? 6.0 : 4.8;
      this.setCombatHint(
        hitNpc.hp <= 0
          ? `Tembakan KO! (${this.ammoInMag}/${this.ammoReserve})`
          : `Tembakan kena! Lawan jatuh (${Math.round(hitNpc.hp)} HP) — ${this.ammoInMag}/${this.ammoReserve}`,
        2.2,
      );
    } else {
      this.setCombatHint(`DOR! (${this.ammoInMag}/${this.ammoReserve})`, 1.0);
    }
  }

  private playGunshotSfx(): void {
    try {
      const AC =
        window.AudioContext ||
        (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
      if (!AC) return;
      if (!this.weaponAudioCtx) this.weaponAudioCtx = new AC();
      const ctx = this.weaponAudioCtx;
      if (ctx.state === 'suspended') void ctx.resume();
      const now = ctx.currentTime;

      const bufLen = Math.floor(ctx.sampleRate * 0.14);
      const buf = ctx.createBuffer(1, bufLen, ctx.sampleRate);
      const data = buf.getChannelData(0);
      for (let i = 0; i < bufLen; i++) {
        data[i] = (Math.random() * 2 - 1) * Math.exp(-i / (ctx.sampleRate * 0.032));
      }
      const noise = ctx.createBufferSource();
      noise.buffer = buf;
      const nGain = ctx.createGain();
      nGain.gain.setValueAtTime(0.32, now);
      nGain.gain.exponentialRampToValueAtTime(0.001, now + 0.14);
      noise.connect(nGain).connect(ctx.destination);
      noise.start(now);

      const osc = ctx.createOscillator();
      osc.type = 'triangle';
      osc.frequency.setValueAtTime(160, now);
      osc.frequency.exponentialRampToValueAtTime(38, now + 0.11);
      const oGain = ctx.createGain();
      oGain.gain.setValueAtTime(0.28, now);
      oGain.gain.exponentialRampToValueAtTime(0.001, now + 0.12);
      osc.connect(oGain).connect(ctx.destination);
      osc.start(now);
      osc.stop(now + 0.13);
    } catch {
      // ignore blocked audio
    }
  }

  private spawnTracer(start: THREE.Vector3, end: THREE.Vector3): void {
    const dist = start.distanceTo(end);
    if (dist < 0.2) return;
    const mat = new THREE.MeshBasicMaterial({
      color: 0xffd166,
      transparent: true,
      opacity: 0.9,
      depthWrite: false,
    });
    const geom = new THREE.BoxGeometry(0.035, 0.035, dist);
    const mesh = new THREE.Mesh(geom, mat);
    mesh.position.copy(start).lerp(end, 0.5);
    mesh.lookAt(end);
    this.scene.add(mesh);
    this.tracers.push({ mesh, life: 0.1, maxLife: 0.1 });
  }

  private updateCombat(dt: number): void {
    if (this.attackTimer > 0) {
      this.attackTimer = Math.max(0, this.attackTimer - dt);
      if (this.attackTimer === 0) this.attackAnim = null;
    }
    if (this.comboWindow > 0) {
      this.comboWindow = Math.max(0, this.comboWindow - dt);
      if (this.comboWindow === 0) this.comboStep = 0;
    }
    if (this.combatHintTimer > 0) {
      this.combatHintTimer = Math.max(0, this.combatHintTimer - dt);
      if (this.combatHintTimer === 0) this.combatHint = '';
    }

    for (let i = this.tracers.length - 1; i >= 0; i--) {
      const tr = this.tracers[i];
      tr.life -= dt;
      const mat = tr.mesh.material as THREE.MeshBasicMaterial;
      mat.opacity = Math.max(0, tr.life / tr.maxLife);
      if (tr.life <= 0) {
        this.scene.remove(tr.mesh);
        tr.mesh.geometry.dispose();
        mat.dispose();
        this.tracers.splice(i, 1);
      }
    }

    for (const npc of this.combatNpcs) {
      let cAnim:
        | 'punch_jab'
        | 'punch_cross'
        | 'punch_hook'
        | 'stomp'
        | 'knockdown'
        | 'pistol_aim'
        | 'pistol_shoot'
        | undefined;
      let cProg = 0;
      if (npc.state === 'down' || npc.state === 'ko') {
        npc.fallT = Math.min(1, npc.fallT + dt * 4.5);
        npc.downTimer -= dt;
        cAnim = 'knockdown';
        cProg = npc.fallT;
        if (npc.downTimer <= 0) {
          npc.state = 'alive';
          npc.hp = 100;
          npc.fallT = 0;
        }
      }
      npc.char.update(
        dt,
        {
          moveSpeedNorm: 0,
          strafeX: 0,
          forwardZ: 0,
          yawRate: 0,
          isGrounded: true,
          isCrouching: false,
          isSeated: false,
          isDriving: false,
          isInteracting: false,
          lookYaw: 0,
          lookPitch: 0,
          vy: 0,
          combatAnim: cAnim,
          combatProgress: cProg,
        },
        this.physics,
      );
    }
  }

  public cycleCameraMode(): void {
    if (this.activeVehicle) {
      this.cameraMode =
        this.cameraMode === 'third_person'
          ? 'cockpit'
          : this.cameraMode === 'cockpit'
            ? 'orbit_inspect'
            : 'third_person';
    } else {
      this.cameraMode =
        this.cameraMode === 'third_person' ? 'orbit_inspect' : 'third_person';
    }
  }

  public toggleHeadlights(): void {
    if (!this.activeVehicle) return;
    this.activeVehicle.headlightsOn = !this.activeVehicle.headlightsOn;
  }

  public toggleSiren(): void {
    if (!this.activeVehicle) return;
    const profile = VEHICLE_SOUND_PROFILES[this.activeVehicle.soundProfile];
    if (profile.sirenMode === 'none') {
      this.cbs.onNotice('Sirine hanya tersedia pada kendaraan Polisi & Ambulans.');
      return;
    }
    this.audio.unlock();
    this.activeVehicle.sirenOn = !this.activeVehicle.sirenOn;
  }

  public setHornActive(active: boolean): void {
    if (!this.activeVehicle && active) return;
    this.audio.setHornActive(active);
  }

  public toggleAudioMuted(): boolean {
    const next = this.audio.toggleMuted();
    if (!next) this.audio.unlock();
    this.pushHudSnapshot();
    return next;
  }

  public setVehicleSoundProfile(vehicleId: string, profileId: VehicleSoundProfileId): void {
    this.vehicles.setSoundProfile(vehicleId, profileId);
    const v = this.vehicles.vehicles.get(vehicleId);
    if (v && VEHICLE_SOUND_PROFILES[profileId].sirenMode === 'none') {
      v.sirenOn = false;
    }
    this.audio.previewProfile(profileId);
    this.pushHudSnapshot();
  }

  public previewVehicleSound(profileId: VehicleSoundProfileId): void {
    this.audio.previewProfile(profileId);
  }

  public toggleSignal(side: -1 | 1): void {
    if (!this.activeVehicle) return;
    this.audio.unlock();
    this.activeVehicle.signalState = this.activeVehicle.signalState === side ? 0 : side;
  }

  public resetActiveVehicle(): void {
    if (!this.activeVehicle) return;
    const v = this.activeVehicle;
    v.speed = 0;
    v.throttle = 0;
    v.brake = 0;
    v.steerAngle = 0;
    v.pitch = 0;
    v.roll = 0;
    v.bodyTilt.rotation.x = 0;
    v.bodyTilt.rotation.z = 0;
    if (v.customGlbGroup) {
      v.customGlbGroup.rotation.x = 0;
      v.customGlbGroup.rotation.z = 0;
    }
    v.steeringWheel.rotation.z = 0;
    if (v.customSteeringWheel) v.customSteeringWheel.rotation.z = 0;
    const gHit = this.physics.raycastDown(v.root.position.x, v.root.position.y + 3.0, v.root.position.z, 6.0);
    v.root.position.y = gHit ? Math.max(0, gHit.pointY) : 0;
  }

  private onResize = () => {
    const w = this.container.clientWidth || window.innerWidth;
    const h = this.container.clientHeight || window.innerHeight;
    if (w <= 0 || h <= 0) return;
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
    this.renderer.setSize(w, h);
    this.composer?.setPixelRatio(this.renderer.getPixelRatio());
    this.composer?.setSize(w, h);
  };

  private onKeyDown = (e: KeyboardEvent) => {
    // Ignore game keys while typing in inputs/chat/selects
    const target = e.target as HTMLElement | null;
    const tag = target?.tagName;
    if (tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT' || target?.isContentEditable) return;

    this.audio.unlock();
    const code = e.code;
    this.keys.add(code);
    if (e.repeat) return;

    if (code === 'KeyF') {
      if (this.activeVehicle || this.findNearestVehicle(4.4)) {
        this.triggerEnterExitVehicle();
      } else {
        this.triggerPunch();
      }
    } else if (code === 'KeyG' && !this.activeVehicle) {
      this.triggerShoot();
    } else if (code === 'KeyE') {
      this.triggerInteract();
    } else if (code === 'KeyC' && !this.activeVehicle) {
      this.toggleCrouch();
    } else if (code === 'KeyV') {
      this.cycleCameraMode();
    } else if (code === 'KeyL' && this.activeVehicle) {
      this.toggleHeadlights();
    } else if (code === 'KeyJ' && this.activeVehicle) {
      this.toggleSiren();
    } else if (code === 'KeyH' && this.activeVehicle) {
      this.audio.setHornActive(true);
    } else if (code === 'KeyZ' && this.activeVehicle) {
      this.toggleSignal(-1);
    } else if (code === 'KeyX' && this.activeVehicle) {
      this.toggleSignal(1);
    } else if (code === 'KeyR') {
      if (this.activeVehicle) this.resetActiveVehicle();
      else this.reloadPistol();
    }
  };

  private onKeyUp = (e: KeyboardEvent) => {
    this.keys.delete(e.code);
    if (e.code === 'KeyH') {
      this.audio.setHornActive(false);
    }
  };

  private onMouseDown = (e: MouseEvent) => {
    this.audio.unlock();
    if (e.button === 0 || e.button === 2) {
      this.isPointerDragging = true;
      this.lastPointerX = e.clientX;
      this.lastPointerY = e.clientY;
    }
  };

  private onMouseUp = () => {
    this.isPointerDragging = false;
  };

  private onMouseMove = (e: MouseEvent) => {
    if (!this.isPointerDragging) return;
    const dx = e.clientX - this.lastPointerX;
    const dy = e.clientY - this.lastPointerY;
    this.lastPointerX = e.clientX;
    this.lastPointerY = e.clientY;
    if (this.qcFocus !== 'none') {
      this.qcOrbitYaw -= dx * 0.0055;
      this.qcOrbitPitch = THREE.MathUtils.clamp(this.qcOrbitPitch + dy * 0.0045, -0.04, 1.05);
    } else {
      this.camYaw -= dx * 0.0055;
      this.camPitch = THREE.MathUtils.clamp(this.camPitch + dy * 0.0045, -0.08, 1.15);
    }
  };

  private onWheel = (e: WheelEvent) => {
    this.camDistance = THREE.MathUtils.clamp(this.camDistance + e.deltaY * 0.005, 3.0, 14.0);
  };

  private onTouchStart = (e: TouchEvent) => {
    this.audio.unlock();
    e.preventDefault();
    for (let i = 0; i < e.changedTouches.length; i++) {
      const t = e.changedTouches[i];
      this.activeTouches.set(t.identifier, { x: t.clientX, y: t.clientY });
    }
    this.isPointerDragging = this.activeTouches.size > 0;
    if (this.activeTouches.size === 2) {
      const pts = Array.from(this.activeTouches.values());
      this.lastPinchDist = Math.hypot(pts[1].x - pts[0].x, pts[1].y - pts[0].y);
    }
  };

  private onTouchMove = (e: TouchEvent) => {
    e.preventDefault();
    if (this.activeTouches.size === 1 && e.touches.length === 1) {
      const t = e.touches[0];
      const prev = this.activeTouches.get(t.identifier);
      if (prev) {
        const dx = t.clientX - prev.x;
        const dy = t.clientY - prev.y;
        if (this.qcFocus !== 'none') {
          this.qcOrbitYaw -= dx * 0.0068;
          this.qcOrbitPitch = THREE.MathUtils.clamp(this.qcOrbitPitch + dy * 0.0055, -0.04, 1.05);
        } else {
          this.camYaw -= dx * 0.0068;
          this.camPitch = THREE.MathUtils.clamp(this.camPitch + dy * 0.0055, -0.08, 1.15);
        }
        this.activeTouches.set(t.identifier, { x: t.clientX, y: t.clientY });
      }
      return;
    }

    for (let i = 0; i < e.changedTouches.length; i++) {
      const t = e.changedTouches[i];
      this.activeTouches.set(t.identifier, { x: t.clientX, y: t.clientY });
    }
    if (this.activeTouches.size >= 2) {
      const pts = Array.from(this.activeTouches.values());
      const dist = Math.hypot(pts[1].x - pts[0].x, pts[1].y - pts[0].y);
      if (this.lastPinchDist > 0) {
        const delta = this.lastPinchDist - dist;
        this.camDistance = THREE.MathUtils.clamp(this.camDistance + delta * 0.02, 3.0, 14.0);
      }
      this.lastPinchDist = dist;
    }
  };

  private onTouchEnd = (e: TouchEvent) => {
    for (let i = 0; i < e.changedTouches.length; i++) {
      this.activeTouches.delete(e.changedTouches[i].identifier);
    }
    if (this.activeTouches.size < 2) {
      this.lastPinchDist = 0;
    }
    this.isPointerDragging = this.activeTouches.size > 0;
  };

  private loop = (now: number): void => {
    if (this.disposed) return;
    const dt = Math.min(0.05, Math.max(0.001, (now - this.lastTime) / 1000));
    this.lastTime = now;
    this.elapsed += dt;
    this.frameCounter++;

    this.fpsAccum += dt;
    this.fpsFrames++;
    this.frameTimeMs = THREE.MathUtils.lerp(this.frameTimeMs, dt * 1000, 0.12);
    if (this.fpsAccum >= 0.5) {
      this.currentFps = Math.round(this.fpsFrames / this.fpsAccum);
      this.fpsAccum = 0;
      this.fpsFrames = 0;
    }

    this.updateCityAnimations();
    this.vehicles.vehicles.forEach((veh) => {
      this.vehicles.updateDoors(veh, dt);
      if (veh !== this.activeVehicle) {
        this.vehicles.updateLights(veh, this.elapsed);
        if (veh.wheels[0]) veh.wheels[0].rotation.y = veh.steerAngle;
        if (veh.wheels[1]) veh.wheels[1].rotation.y = veh.steerAngle;
        veh.steeringWheel.rotation.z = veh.steerAngle * 4.2;
        if (veh.customWheels) {
          veh.customWheels.forEach((cw) => {
            if (cw.isFront) cw.steerPivot.rotation.y = veh.steerAngle;
            if (Math.abs(veh.speed) > 0.05) {
              cw.spinPivot.rotation.x += (veh.speed / cw.radius) * dt;
            }
          });
        }
        if (Math.abs(veh.speed) > 0.05) {
          const spin = (veh.speed / veh.wheelRadius) * dt;
          veh.wheelSpinMeshes.forEach((w) => (w.rotation.x += spin));
        }
      }
    });
    this.placedCustomModels.forEach((m) => {
      if (m.mixer) m.mixer.update(dt);
      else if (m.animator) m.animator.applyIdle(dt);
    });
    this.updateLocalPlayerAndVehicle(dt);
    this.updateRemotePlayers(dt);
    this.updateCombat(dt);
    this.updateCamera(dt);
    this.updateVehicleAudio(dt);
    this.updateInteriorOcclusion();
    this.activeLodLevel = this.vehicles.updateLODs(this.camera);

    // Update hero car reflections periodically when enabled
    if (this.settings.showReflections) {
      this.vehicles.refreshHeroReflections(this.renderer, this.scene);
    }

    // Push 20 Hz multiplayer updates
    if (now - this.lastNetPush >= 50) {
      this.lastNetPush = now;
      this.pushNetworkState();
    }

    // Periodic Firestore position persistence (every 12s)
    if (now - this.lastPersistPush >= 12000) {
      this.lastPersistPush = now;
      this.cbs.onPersistPosition(
        this.playerPos.x,
        this.playerPos.y,
        this.playerPos.z,
        this.playerYaw,
      );
    }

    // Push throttled UI HUD snapshot (10 Hz)
    if (now - this.lastHudPush >= 100) {
      this.lastHudPush = now;
      this.pushHudSnapshot();
    }

    if (this.composer && !this.isSoftwareGl && this.settings.showPostProcess) {
      this.composer.render();
    } else {
      this.renderer.render(this.scene, this.camera);
    }

    this.rafId = requestAnimationFrame(this.loop);
  };

  private updateCityAnimations(): void {
    // Live cycling traffic lights (12s cycle)
    const cycle = this.elapsed % 12;
    for (const head of this.city.trafficLightHeads) {
      const local = (cycle + head.phaseOffset * 6) % 12;
      head.red.emissiveIntensity = local < 6 ? 1.55 : 0.06;
      head.green.emissiveIntensity = local >= 6 && local < 10.5 ? 1.55 : 0.06;
      head.yellow.emissiveIntensity = local >= 10.5 ? 1.65 : 0.06;
    }
    if (this.city.helipadBeacon) {
      this.city.helipadBeacon.emissiveIntensity = Math.sin(this.elapsed * 4.5) > 0.2 ? 1.85 : 0.08;
    }
    if (this.city.fountainWater) {
      this.city.fountainWater.position.y = 0.72 + Math.sin(this.elapsed * 2.4) * 0.014;
    }
  }

  private updateLocalPlayerAndVehicle(dt: number): void {
    const keyF = (this.keys.has('KeyW') || this.keys.has('ArrowUp') ? 1 : 0) -
      (this.keys.has('KeyS') || this.keys.has('ArrowDown') ? 1 : 0);
    const keyR = (this.keys.has('KeyD') || this.keys.has('ArrowRight') ? 1 : 0) -
      (this.keys.has('KeyA') || this.keys.has('ArrowLeft') ? 1 : 0);
    const f = THREE.MathUtils.clamp(keyF + this.touchMoveY, -1, 1);
    const r = THREE.MathUtils.clamp(keyR + this.touchMoveX, -1, 1);
    const sprint = this.keys.has('ShiftLeft') || this.keys.has('ShiftRight') || this.touchSprint;
    const jumpPressed = this.keys.has('Space') || this.touchJump;

    if (this.interactTimer > 0) this.interactTimer -= dt;

    if (this.vehTransition) {
      const vt = this.vehTransition;
      const v = vt.vehicle;
      v.root.updateMatrixWorld(true);
      const isLowCoupe = v.customRoofMaxY !== undefined ? v.customRoofMaxY < 1.42 : v.modelId === 'gtr_hero';
      const seatWorld = v.customSeatLocal
        ? v.customSeatLocal.clone().applyMatrix4(v.root.matrixWorld)
        : v.driverSeatLocal.clone().applyMatrix4(v.bodyTilt.matrixWorld).add(new THREE.Vector3(0, -0.5, 0));
      const standLocal = this.computeDriverStandLocal(v, vt.side);
      const standWorld = standLocal.applyMatrix4(v.root.matrixWorld);
      const gStand = this.physics.raycastDown(standWorld.x, v.root.position.y + 2.0, standWorld.z, 4.0);
      standWorld.y = gStand ? Math.max(0.02, gStand.pointY) : v.root.position.y;
      const facingDoorYaw = v.yaw + (vt.side === 'left' ? -Math.PI * 0.5 : Math.PI * 0.5);

      const lerpAngle = (a: number, b: number, k: number) => {
        let d = b - a;
        while (d > Math.PI) d -= Math.PI * 2;
        while (d < -Math.PI) d += Math.PI * 2;
        return a + d * k;
      };

      // Stage 1 (Approach): Walk naturally on the ground around the car to the driver's door before touching it
      if (vt.mode === 'enter' && vt.stage === 'approach') {
        if (Math.abs(f) > 0.15 || Math.abs(r) > 0.15) {
          this.cancelVehicleTransition(false);
          return;
        }
        if (v.driverSessionId && v.driverSessionId !== this.mp.sessionId && this.mp.isConnected) {
          this.cancelVehicleTransition(false);
          this.cbs.onNotice('Kendaraan sedang dikemudikan pemain lain.');
          return;
        }
        // Keep the door closed until the character actually reaches the driver handle
        this.vehicles.setDoorTarget(v, vt.side, 0);

        const targetWp = vt.waypoints[vt.waypointIdx] ?? standWorld;
        const dx = targetWp.x - this.playerPos.x;
        const dz = targetWp.z - this.playerPos.z;
        const dist = Math.hypot(dx, dz);
        const walkSpeed = 3.4;

        if (dist < 0.24) {
          if (vt.waypointIdx < vt.waypoints.length - 1) {
            vt.waypointIdx++;
          } else {
            // Reached driver door cleanly -> snap smoothly onto handle mark & start door-grab choreography
            vt.stage = 'door';
            vt.t = 0;
            vt.startPos.copy(this.playerPos);
            vt.startYaw = this.playerYaw;
            if (!vt.enterClaimed) {
              vt.enterClaimed = true;
              v.driverSessionId = this.mp.sessionId;
              this.mp.sendVehicleEnter(v.id);
              const soundProfile = VEHICLE_SOUND_PROFILES[v.soundProfile];
              const sirenHint = soundProfile.sirenMode !== 'none' ? ' · [J] Sirine' : '';
              this.cbs.onNotice(
                `Mengemudikan ${v.plate} (${soundProfile.shortLabel}) — [WASD] Jalan · [H] Klakson · [L] Lampu${sirenHint} · [V] Kamera · [F] Turun`,
              );
            }
          }
        } else {
          const step = Math.min(dist, walkSpeed * dt);
          const dirX = dx / dist;
          const dirZ = dz / dist;
          const wallHit = this.physics.raycastSegment(
            this.playerPos.x,
            this.playerPos.y + 0.9,
            this.playerPos.z,
            dirX,
            0,
            dirZ,
            step + 0.35,
          );
          if (wallHit !== null) {
            this.cancelVehicleTransition(false);
            return;
          }
          const nx = this.playerPos.x + dirX * step;
          const nz = this.playerPos.z + dirZ * step;
          const gHit = this.physics.raycastDown(nx, this.playerPos.y + 1.8, nz, 4.0);
          const ny = gHit ? Math.max(0.02, gHit.pointY) : this.playerPos.y;
          const targetYaw = Math.atan2(dx, dz);
          const prevYaw = this.playerYaw;
          this.playerPos.set(nx, ny, nz);
          this.playerYaw = lerpAngle(this.playerYaw, targetYaw, Math.min(1, dt * 11));
          this.physics.teleportCharacter(nx, ny, nz);
          this.localChar.root.position.set(nx, ny, nz);
          this.localChar.root.rotation.order = 'XYZ';
          this.localChar.root.rotation.set(0, this.playerYaw, 0);
          this.localChar.root.visible = true;

          let yawDiff = this.playerYaw - prevYaw;
          while (yawDiff > Math.PI) yawDiff -= Math.PI * 2;
          while (yawDiff < -Math.PI) yawDiff += Math.PI * 2;

          this.localChar.update(
            dt,
            {
              moveSpeedNorm: 0.56,
              strafeX: 0,
              forwardZ: 1,
              yawRate: yawDiff / Math.max(0.001, dt),
              isGrounded: true,
              isCrouching: false,
              isSeated: false,
              isDriving: false,
              isInteracting: false,
              lookYaw: 0,
              lookPitch: 0,
              vy: 0,
            },
            this.physics,
          );
          return;
        }
      }

      vt.t += dt;
      let doorPhase: VehicleDoorAnimPhase = 'reach';
      let doorProgress = 0;

      if (vt.mode === 'enter') {
        if (vt.t < 0.36) {
          // 1. Face driver door handle & reach hand forward to grip it (already standing right beside door)
          doorPhase = 'reach';
          doorProgress = Math.min(1, vt.t / 0.36);
          const e = doorProgress * doorProgress * (3 - 2 * doorProgress);
          this.localChar.root.position.lerpVectors(vt.startPos, standWorld, e);
          this.localChar.root.rotation.order = 'XYZ';
          this.localChar.root.rotation.set(0, lerpAngle(vt.startYaw, facingDoorYaw, e), 0);
          this.vehicles.setDoorTarget(v, vt.side, 0);
        } else if (vt.t < 0.72) {
          // 2. Pull door handle open smoothly while swinging door outward
          if (!vt.doorSoundPlayed) {
            vt.doorSoundPlayed = true;
            this.audio.playDoor('open');
          }
          doorPhase = 'pull';
          doorProgress = Math.min(1, (vt.t - 0.36) / 0.36);
          const e = doorProgress * doorProgress * (3 - 2 * doorProgress);
          this.localChar.root.position.copy(standWorld);
          this.localChar.root.rotation.order = 'XYZ';
          this.localChar.root.rotation.set(0, lerpAngle(facingDoorYaw, v.yaw - 0.35, e * 0.4), 0);
          this.vehicles.setDoorTarget(v, vt.side, e);
        } else if (vt.t < 1.26) {
          // 3. Duck under roof frame, lift legs cleanly over sill into bucket seat
          doorPhase = 'enter';
          doorProgress = Math.min(1, (vt.t - 0.72) / 0.54);
          const e = doorProgress * doorProgress * (3 - 2 * doorProgress);
          this.localChar.root.position.lerpVectors(standWorld, seatWorld, e);
          this.localChar.root.rotation.order = 'YXZ';
          this.localChar.root.rotation.set(0, lerpAngle(facingDoorYaw, v.yaw, e), 0);
          this.vehicles.setDoorTarget(v, vt.side, 1);
        } else if (vt.t < 1.66) {
          // 4. Seated inside: reach out and pull door shut
          doorPhase = 'close';
          doorProgress = Math.min(1, (vt.t - 1.26) / 0.4);
          const e = doorProgress * doorProgress * (3 - 2 * doorProgress);
          this.localChar.root.position.copy(seatWorld);
          this.localChar.root.rotation.order = 'YXZ';
          this.localChar.root.rotation.set(v.pitch * 0.7, v.yaw, v.roll * 0.7);
          this.vehicles.setDoorTarget(v, vt.side, 1 - e);
          if (!vt.closeSoundPlayed && doorProgress > 0.76) {
            vt.closeSoundPlayed = true;
            this.audio.playDoor('close');
          }
        } else {
          // Complete entry: hand control to driving immediately
          this.vehicles.setDoorTarget(v, vt.side, 0);
          this.activeVehicle = v;
          this.vehTransition = null;
          this.playerPos.copy(v.root.position);
          this.playerYaw = v.yaw;
          return;
        }
        this.localChar.root.visible = this.cameraMode !== 'cockpit';
        this.playerPos.copy(v.root.position);
        this.playerYaw = v.yaw;
      } else {
        // Exit choreography: push door open -> swing legs out & stand -> push door closed
        if (vt.t < 0.34) {
          if (!vt.doorSoundPlayed) {
            vt.doorSoundPlayed = true;
            this.audio.playDoor('open');
          }
          doorPhase = 'exit_push';
          doorProgress = Math.min(1, vt.t / 0.34);
          const e = doorProgress * doorProgress * (3 - 2 * doorProgress);
          this.localChar.root.position.copy(seatWorld);
          this.localChar.root.rotation.order = 'YXZ';
          this.localChar.root.rotation.set(0, v.yaw, 0);
          this.vehicles.setDoorTarget(v, vt.side, e);
        } else if (vt.t < 0.92) {
          doorPhase = 'exit_step';
          doorProgress = Math.min(1, (vt.t - 0.34) / 0.58);
          const e = doorProgress * doorProgress * (3 - 2 * doorProgress);
          this.localChar.root.position.lerpVectors(seatWorld, vt.exitWorldPos, e);
          this.localChar.root.rotation.order = 'XYZ';
          this.localChar.root.rotation.set(0, lerpAngle(v.yaw, facingDoorYaw, e), 0);
          this.vehicles.setDoorTarget(v, vt.side, 1);
        } else if (vt.t < 1.32) {
          doorPhase = 'exit_close';
          doorProgress = Math.min(1, (vt.t - 0.92) / 0.4);
          const e = doorProgress * doorProgress * (3 - 2 * doorProgress);
          this.localChar.root.position.copy(vt.exitWorldPos);
          this.localChar.root.rotation.order = 'XYZ';
          this.localChar.root.rotation.set(0, facingDoorYaw, 0);
          this.vehicles.setDoorTarget(v, vt.side, 1 - e);
          if (!vt.closeSoundPlayed && doorProgress > 0.7) {
            vt.closeSoundPlayed = true;
            this.audio.playDoor('close');
          }
        } else {
          this.vehicles.setDoorTarget(v, vt.side, 0);
          v.driverSessionId = '';
          this.playerPos.copy(vt.exitWorldPos);
          this.playerYaw = v.yaw;
          this.physics.teleportCharacter(this.playerPos.x, this.playerPos.y, this.playerPos.z);
          this.localChar.root.rotation.order = 'XYZ';
          this.localChar.root.rotation.set(0, v.yaw, 0);
          this.localChar.root.visible = true;
          this.vehTransition = null;
          return;
        }
        this.playerPos.copy(this.localChar.root.position);
        this.playerYaw = this.localChar.root.rotation.y;
      }

      this.localChar.update(dt, {
        moveSpeedNorm: 0,
        strafeX: 0,
        forwardZ: 0,
        yawRate: 0,
        isGrounded: true,
        isCrouching: false,
        isSeated: vt.mode === 'enter' && vt.t >= 1.28,
        isDriving: false,
        isInteracting: true,
        isLowCoupe,
        doorPhase,
        doorProgress,
        lookYaw: 0,
        lookPitch: 0,
        vy: 0,
      });
      return;
    }

    if (this.activeVehicle) {
      const v = this.activeVehicle;
      const isLowCoupe = v.customRoofMaxY !== undefined ? v.customRoofMaxY < 1.42 : v.modelId === 'gtr_hero';
      const throttle =
        keyF > 0 ? 1 : this.touchThrottle > 0 ? this.touchThrottle : this.touchMoveY > 0.15 ? this.touchMoveY : 0;
      const brake =
        keyF < 0 ? 1 : this.touchBrake > 0 ? this.touchBrake : this.touchMoveY < -0.15 ? -this.touchMoveY : 0;
      const steerInput =
        keyR !== 0
          ? -keyR
          : Math.abs(this.touchSteer) > 0.01
            ? -this.touchSteer
            : -this.touchMoveX;
      this.vehicles.stepDrivenVehicle(
        v,
        this.physics,
        {
          throttle,
          brake,
          steer: steerInput,
          handbrake: jumpPressed || this.touchHandbrake,
        },
        dt,
        this.elapsed,
      );

      // Anchor character cleanly inside driver cabin (uses measured custom GLB roof & floor clearance)
      v.root.updateMatrixWorld(true);
      if (v.customSeatLocal) {
        const seatWorld = v.customSeatLocal.clone().applyMatrix4(v.root.matrixWorld);
        this.localChar.root.position.set(seatWorld.x, seatWorld.y, seatWorld.z);
        this.localChar.root.rotation.order = 'YXZ';
        this.localChar.root.rotation.set(v.pitch * 0.7, v.yaw, v.roll * 0.7);
      } else {
        const seatWorld = v.driverSeatLocal.clone().applyMatrix4(v.bodyTilt.matrixWorld);
        this.localChar.root.position.set(seatWorld.x, seatWorld.y - 0.5, seatWorld.z);
        this.localChar.root.rotation.order = 'XYZ';
        this.localChar.root.rotation.set(0, v.yaw, 0);
      }
      this.localChar.root.visible = this.cameraMode !== 'cockpit';

      const grips = this.vehicles.getSteeringWheelGripPoints(v);
      this.localChar.update(dt, {
        moveSpeedNorm: 0,
        strafeX: -r,
        forwardZ: f,
        yawRate: 0,
        isGrounded: true,
        isCrouching: false,
        isSeated: true,
        isDriving: true,
        isInteracting: false,
        isLowCoupe,
        lookYaw: 0,
        lookPitch: 0,
        vy: 0,
        steeringGrips: grips,
      });

      this.playerPos.copy(v.root.position);
      this.playerYaw = v.yaw;
      // Gently align chase camera behind vehicle while moving
      if (!this.isPointerDragging && Math.abs(v.speed) > 1.2 && this.cameraMode === 'third_person') {
        const behind = v.yaw + Math.PI;
        let diff = behind - this.camYaw;
        while (diff > Math.PI) diff -= Math.PI * 2;
        while (diff < -Math.PI) diff += Math.PI * 2;
        this.camYaw += diff * Math.min(1, dt * 3.8);
      }
      return;
    }

    // On-foot movement relative to camera yaw
    if (this.isSeatedBench && (f !== 0 || r !== 0)) {
      this.isSeatedBench = false;
      this.playerPos.z -= 0.7;
      this.physics.teleportCharacter(this.playerPos.x, this.playerPos.y, this.playerPos.z);
    }

    let moveX = 0;
    let moveZ = 0;
    let speedMag = 0;
    const prevYaw = this.playerYaw;

    if (!this.isSeatedBench && (Math.abs(f) > 0.08 || Math.abs(r) > 0.08)) {
      const fwd = new THREE.Vector3(-Math.sin(this.camYaw), 0, -Math.cos(this.camYaw));
      const right = new THREE.Vector3(Math.cos(this.camYaw), 0, -Math.sin(this.camYaw));
      const rawWish = fwd.multiplyScalar(f).add(right.multiplyScalar(r));
      const analogMag = Math.min(1, rawWish.length());
      const wish = rawWish.normalize();
      const maxSpeed = this.isCrouching ? 2.4 : sprint ? 7.6 : 4.2;
      const targetSpeed = maxSpeed * analogMag;
      moveX = wish.x * targetSpeed;
      moveZ = wish.z * targetSpeed;
      speedMag = targetSpeed;

      // Smoothly face movement direction
      const targetYaw = Math.atan2(wish.x, wish.z);
      let diff = targetYaw - this.playerYaw;
      while (diff > Math.PI) diff -= Math.PI * 2;
      while (diff < -Math.PI) diff += Math.PI * 2;
      this.playerYaw += diff * Math.min(1, dt * 11);
    }

    if (this.isGrounded) {
      this.playerVel.y = jumpPressed && !this.isSeatedBench ? 6.2 : -1.5;
    } else {
      this.playerVel.y = Math.max(-24, this.playerVel.y - 16.5 * dt);
    }

    const res = this.physics.moveCharacter(moveX * dt, this.playerVel.y * dt, moveZ * dt);
    this.playerPos.set(res.feetX, res.feetY, res.feetZ);
    this.isGrounded = res.grounded;
    this.playerVel.x = moveX;
    this.playerVel.z = moveZ;

    this.localChar.root.position.copy(this.playerPos);
    this.localChar.root.rotation.y = this.playerYaw;
    this.localChar.root.visible = true;

    let yawDiff = this.playerYaw - prevYaw;
    while (yawDiff > Math.PI) yawDiff -= Math.PI * 2;
    while (yawDiff < -Math.PI) yawDiff += Math.PI * 2;
    const yawRate = yawDiff / Math.max(0.001, dt);
    const rawLookYaw = this.camYaw + Math.PI - this.playerYaw;
    const wrappedLookYaw = ((((rawLookYaw + Math.PI) % (Math.PI * 2)) + Math.PI * 2) % (Math.PI * 2)) - Math.PI;
    const activeCombatAnim:
      | 'punch_jab'
      | 'punch_cross'
      | 'punch_hook'
      | 'stomp'
      | 'knockdown'
      | 'pistol_aim'
      | 'pistol_shoot'
      | undefined = this.attackAnim
      ? this.attackAnim
      : this.pistolEquipped
        ? 'pistol_aim'
        : undefined;
    const activeCombatProgress = this.attackAnim
      ? 1 - this.attackTimer / Math.max(0.01, this.attackDuration)
      : 0;
    this.localChar.update(
      dt,
      {
        moveSpeedNorm: speedMag / 7.2,
        strafeX: r,
        forwardZ: f,
        yawRate,
        isGrounded: this.isGrounded,
        isCrouching: this.isCrouching,
        isSeated: this.isSeatedBench,
        isDriving: false,
        isInteracting: this.interactTimer > 0,
        lookYaw: wrappedLookYaw,
        lookPitch: -this.camPitch * 0.4,
        vy: this.playerVel.y,
        combatAnim: activeCombatAnim,
        combatProgress: activeCombatProgress,
      },
      this.physics,
    );
  }

  private updateRemotePlayers(dt: number): void {
    this.remotePlayers.forEach((vis) => {
      vis.char.root.position.lerp(vis.targetPos, Math.min(1, dt * 10));
      let dYaw = vis.targetYaw - vis.char.root.rotation.y;
      while (dYaw > Math.PI) dYaw -= Math.PI * 2;
      while (dYaw < -Math.PI) dYaw += Math.PI * 2;
      vis.char.root.rotation.y += dYaw * Math.min(1, dt * 10);

      vis.char.update(dt, {
        moveSpeedNorm: vis.snap.moveSpeedNorm,
        strafeX: vis.snap.strafeX,
        forwardZ: vis.snap.forwardZ,
        yawRate: dYaw * 4,
        isGrounded: vis.snap.isGrounded,
        isCrouching: vis.snap.isCrouching,
        isSeated: vis.snap.isSeated,
        isDriving: vis.snap.animState === 'drive',
        isInteracting: vis.snap.animState === 'interact',
        lookYaw: vis.snap.lookYaw,
        lookPitch: vis.snap.lookPitch,
        vy: vis.snap.vy,
      });
    });
  }

  private updateCamera(dt: number): void {
    // Dynamic FOV punch at high driving/sprint speed
    const isSprintingNow =
      (this.keys.has('ShiftLeft') || this.keys.has('ShiftRight') || this.touchSprint) &&
      (this.keys.has('KeyW') || this.keys.has('KeyS') || Math.hypot(this.touchMoveX, this.touchMoveY) > 0.2);
    const targetFov = this.activeVehicle
      ? 58 + Math.min(16, Math.abs(this.activeVehicle.speed) * 0.45)
      : isSprintingNow
        ? 63
        : 58;
    if (Math.abs(this.camera.fov - targetFov) > 0.05) {
      this.camera.fov = THREE.MathUtils.lerp(this.camera.fov, targetFov, Math.min(1, dt * 6));
      this.camera.updateProjectionMatrix();
    }

    // Dedicated Quality Control (QC) Inspection Camera Studio Views
    if (this.qcFocus !== 'none') {
      const hero = this.vehicles.vehicles.get('gtr_hero_1');
      if (this.qcFocus === 'vehicle_int' && hero) {
        hero.root.updateMatrixWorld(true);
        const eyeLocal = hero.customCockpitEyeLocal
          ? hero.customCockpitEyeLocal.clone()
          : new THREE.Vector3(0.05, 1.08, -0.22);
        const lookLocal = hero.customCockpitEyeLocal
          ? new THREE.Vector3(eyeLocal.x, eyeLocal.y - 0.14, eyeLocal.z + 0.95)
          : new THREE.Vector3(0.28, 0.92, 0.72);
        const mat = hero.customCockpitEyeLocal ? hero.root.matrixWorld : hero.bodyTilt.matrixWorld;
        const eye = eyeLocal.applyMatrix4(mat);
        const look = lookLocal.applyMatrix4(mat);
        this.camera.position.lerp(eye, Math.min(1, dt * 8));
        this.camera.lookAt(look);
        return;
      }

      let center = new THREE.Vector3();
      let radius = 5.4;
      if (this.qcFocus === 'vehicle_ext' && hero) {
        center.set(hero.root.position.x, hero.root.position.y + 0.85, hero.root.position.z);
        radius = 4.9;
      } else if (this.qcFocus === 'character') {
        center.set(this.playerPos.x, this.playerPos.y + 1.08, this.playerPos.z);
        radius = 2.65;
      } else if (this.qcFocus === 'hospital') {
        center.set(-50, 8.2, -48);
        radius = 38;
      } else if (this.qcFocus === 'police') {
        center.set(50, 6.8, -48);
        radius = 34;
      } else if (this.qcFocus === 'bank') {
        center.set(-50, 7.2, 48);
        radius = 34;
      }

      const desired = new THREE.Vector3(
        center.x + Math.sin(this.qcOrbitYaw) * Math.cos(this.qcOrbitPitch) * radius,
        Math.max(1.2, center.y + Math.sin(this.qcOrbitPitch) * radius),
        center.z + Math.cos(this.qcOrbitYaw) * Math.cos(this.qcOrbitPitch) * radius,
      );
      this.camPosSmooth.lerp(desired, Math.min(1, dt * 8));
      this.camera.position.copy(this.camPosSmooth);
      this.camera.lookAt(center);
      // Keep sun shadow frustum centered near inspected asset
      this.sunLight.target.position.copy(center);
      const angle = ((this.settings.timeOfDay - 6) / 12) * Math.PI;
      const sunDir = new THREE.Vector3(Math.cos(angle) * 0.85, Math.max(0.14, Math.sin(angle)), 0.42).normalize();
      this.sunLight.position.set(
        center.x + sunDir.x * 65,
        Math.max(22, sunDir.y * 82),
        center.z + sunDir.z * 65,
      );
      return;
    }

    if (this.activeVehicle && this.cameraMode === 'cockpit') {
      const v = this.activeVehicle;
      v.root.updateMatrixWorld(true);
      const eyeLocal = v.customCockpitEyeLocal || v.cockpitEyeLocal;
      const mat = v.customCockpitEyeLocal ? v.root.matrixWorld : v.bodyTilt.matrixWorld;
      const eye = eyeLocal.clone().applyMatrix4(mat);
      const look = eye
        .clone()
        .add(new THREE.Vector3(Math.sin(v.yaw) * 18, -0.4, Math.cos(v.yaw) * 18));
      this.camera.position.copy(eye);
      this.camera.lookAt(look);
      return;
    }

    const focusY = this.activeVehicle ? 1.55 : this.isCrouching ? 0.86 : 1.48;
    const focus = new THREE.Vector3(this.playerPos.x, this.playerPos.y + focusY, this.playerPos.z);
    const dist = this.activeVehicle ? Math.max(6.2, this.camDistance + 1.4) : this.camDistance;

    if (this.cameraMode === 'orbit_inspect' && !this.isPointerDragging) {
      this.camYaw += dt * 0.22;
    }

    const offset = new THREE.Vector3(
      Math.sin(this.camYaw) * Math.cos(this.camPitch) * dist,
      Math.sin(this.camPitch) * dist + 0.55,
      Math.cos(this.camYaw) * Math.cos(this.camPitch) * dist,
    );
    const desired = focus.clone().add(offset);

    // Camera wall collision pull-in via Rapier3D segment raycast
    const dir = desired.clone().sub(focus);
    const hitDist = this.physics.raycastSegment(
      focus.x,
      focus.y,
      focus.z,
      dir.x,
      dir.y,
      dir.z,
      dir.length(),
    );
    if (hitDist !== null && hitDist < dir.length() - 0.3) {
      desired.copy(focus).add(dir.normalize().multiplyScalar(Math.max(1.8, hitDist - 0.35)));
    }
    desired.y = Math.max(0.65, desired.y);

    this.camPosSmooth.lerp(desired, Math.min(1, dt * 10));
    this.camera.position.copy(this.camPosSmooth);
    this.camera.lookAt(focus);

    // Always keep atmospheric sky dome centered on camera across the 10km x 10km world
    if (this.skyMesh) {
      this.skyMesh.position.copy(this.camera.position);
    }
    // Smooth regional atmospheric fog tinting (Forest misty green, Desert warm haze, City neutral blue)
    if (this.scene.fog instanceof THREE.FogExp2) {
      this.fogTintTarget.copy(this.baseFogColor);
      if (this.playerPos.x < -1600) {
        this.fogTintTarget.lerp(new THREE.Color(0x9fb89f), 0.24);
      } else if (this.playerPos.x > 1600) {
        this.fogTintTarget.lerp(new THREE.Color(0xdcc296), 0.34);
      }
      this.scene.fog.color.lerp(this.fogTintTarget, Math.min(1, dt * 2.0));
    }

    // Keep shadow frustum centered around active player
    this.sunLight.target.position.copy(this.playerPos);
    const angle = ((this.settings.timeOfDay - 6) / 12) * Math.PI;
    const sunDir = new THREE.Vector3(Math.cos(angle) * 0.85, Math.max(0.14, Math.sin(angle)), 0.42).normalize();
    this.sunLight.position.set(
      this.playerPos.x + sunDir.x * 65,
      this.playerPos.y + Math.max(20, sunDir.y * 82),
      this.playerPos.z + sunDir.z * 65,
    );
  }

  /** Feeds live RPM, gear, turbo, tire slip, horn, and 3D attenuated sirens into Web Audio engine. */
  private updateVehicleAudio(dt: number): void {
    const sirens: {
      id: string;
      profileId: VehicleSoundProfileId;
      distance: number;
      active: boolean;
    }[] = [];
    this.vehicles.vehicles.forEach((veh) => {
      if (veh.sirenOn) {
        const dist = this.camera.position.distanceTo(veh.root.position);
        sirens.push({
          id: veh.id,
          profileId: veh.soundProfile,
          distance: dist,
          active: true,
        });
      }
    });

    if (this.activeVehicle) {
      const v = this.activeVehicle;
      const speedKmh = Math.abs(v.speed) * 3.6;
      const gear =
        Math.abs(v.speed) < 0.4
          ? 0
          : v.speed < 0
            ? -1
            : Math.min(6, Math.floor(speedKmh / 24) + 1);
      const rpmNorm =
        gear <= 0
          ? Math.min(1, 0.12 + v.throttle * 0.28 + (speedKmh / 48) * 0.45)
          : gear >= 6
            ? Math.min(1, 0.45 + Math.max(0, speedKmh - 120) / 100)
            : Math.min(1, 0.22 + ((speedKmh % 24) / 24) * 0.72);
      const handbrake = this.keys.has('Space') || this.touchHandbrake;
      this.audio.update({
        activeVehicle: {
          id: v.id,
          profileId: v.soundProfile,
          speed: v.speed,
          throttle: v.throttle,
          brake: v.brake,
          steerAngle: v.steerAngle,
          handbrake,
          gear,
          rpmNorm,
          signalState: v.signalState,
          isCockpit: this.cameraMode === 'cockpit',
        },
        sirens,
        elapsed: this.elapsed,
        dt,
      });
    } else {
      this.audio.update({
        activeVehicle: null,
        sirens,
        elapsed: this.elapsed,
        dt,
      });
    }
  }

  /** Distance / Portal Interior Occlusion Culling & Interior Exposure Adjustment. */
  private updateInteriorOcclusion(): void {
    let found: string | null = null;
    for (const z of this.city.interiorZones) {
      const grp = this.city.interiorGroups.get(z.id);
      const cx = (z.minX + z.maxX) * 0.5;
      const cz = (z.minZ + z.maxZ) * 0.5;
      const dist = Math.hypot(this.playerPos.x - cx, this.playerPos.z - cz);
      if (grp) grp.visible = dist < 48; // Occlude interior meshes when far outside
      if (
        this.playerPos.x >= z.minX &&
        this.playerPos.x <= z.maxX &&
        this.playerPos.z >= z.minZ &&
        this.playerPos.z <= z.maxZ &&
        this.playerPos.y <= z.maxY
      ) {
        found = z.name;
      }
    }
    this.activeInteriorId = found;
    const targetExp = found ? this.settings.exposure + 0.08 : this.settings.exposure;
    this.renderer.toneMappingExposure = THREE.MathUtils.lerp(
      this.renderer.toneMappingExposure,
      targetExp,
      0.06,
    );
  }

  private pushNetworkState(): void {
    if (!this.mp.isConnected) return;
    this.mp.sendMove({
      x: this.playerPos.x,
      y: this.playerPos.y,
      z: this.playerPos.z,
      yaw: this.playerYaw,
      vx: this.playerVel.x,
      vy: this.playerVel.y,
      vz: this.playerVel.z,
      animState: this.localChar.animState,
      moveSpeedNorm: Math.hypot(this.playerVel.x, this.playerVel.z) / 7.2,
      strafeX: THREE.MathUtils.clamp(
        (this.keys.has('KeyD') || this.keys.has('ArrowRight') ? 1 : 0) -
          (this.keys.has('KeyA') || this.keys.has('ArrowLeft') ? 1 : 0) +
          this.touchMoveX,
        -1,
        1,
      ),
      forwardZ: THREE.MathUtils.clamp(
        (this.keys.has('KeyW') || this.keys.has('ArrowUp') ? 1 : 0) -
          (this.keys.has('KeyS') || this.keys.has('ArrowDown') ? 1 : 0) +
          this.touchMoveY,
        -1,
        1,
      ),
      isGrounded: this.isGrounded,
      isCrouching: this.isCrouching,
      lookYaw: 0,
      lookPitch: 0,
    });

    if (this.activeVehicle) {
      const v = this.activeVehicle;
      const q = v.root.quaternion;
      this.mp.sendVehicleUpdate({
        vehicleId: v.id,
        x: v.root.position.x,
        y: v.root.position.y,
        z: v.root.position.z,
        qx: q.x,
        qy: q.y,
        qz: q.z,
        qw: q.w,
        speed: v.speed,
        steer: v.steerAngle,
        throttle: v.throttle,
        brake: v.brake,
        headlights: v.headlightsOn,
        siren: v.sirenOn,
        signal: v.signalState,
      });
    }
  }

  private pushHudSnapshot(): void {
    const nearVeh = !this.activeVehicle ? this.findNearestVehicle(4.4) : null;
    const rawSpot = this.findNearestInteractable();
    const nearSpot = this.activeVehicle ? (rawSpot?.kind === 'gas_station' ? rawSpot : null) : rawSpot;
    let nearPrompt: HudSnapshot['nearPrompt'] = null;
    if (nearVeh) {
      nearPrompt = { key: 'F', label: `Masuk ${nearVeh.plate}` };
    } else if (nearSpot) {
      nearPrompt = { key: nearSpot.keyHint, label: nearSpot.label };
    }

    const minimapEntities: MinimapEntity[] = [
      {
        id: 'self',
        x: this.playerPos.x,
        z: this.playerPos.z,
        yaw: this.playerYaw,
        kind: 'self',
      },
    ];
    this.remotePlayers.forEach((rp, id) => {
      minimapEntities.push({
        id,
        x: rp.char.root.position.x,
        z: rp.char.root.position.z,
        yaw: rp.char.root.rotation.y,
        kind: 'player',
      });
    });
    this.vehicles.vehicles.forEach((v) => {
      minimapEntities.push({
        id: v.id,
        x: v.root.position.x,
        z: v.root.position.z,
        yaw: v.yaw,
        kind:
          v.modelId === 'police_cruiser'
            ? 'police_veh'
            : v.modelId === 'ambulance'
              ? 'ambulance'
              : 'vehicle',
      });
    });

    const speedKmh = this.activeVehicle ? Math.abs(this.activeVehicle.speed) * 3.6 : 0;
    const gear =
      !this.activeVehicle || Math.abs(this.activeVehicle.speed) < 0.4
        ? 0
        : this.activeVehicle.speed < 0
          ? -1
          : Math.min(6, Math.floor(speedKmh / 24) + 1);
    const rpmNorm = !this.activeVehicle
      ? 0
      : gear <= 0
        ? Math.min(1, 0.12 + this.activeVehicle.throttle * 0.28 + (speedKmh / 48) * 0.45)
        : gear >= 6
          ? Math.min(1, 0.45 + Math.max(0, speedKmh - 120) / 100)
          : Math.min(1, 0.22 + ((speedKmh % 24) / 24) * 0.72);

    this.cbs.onHudUpdate({
      fps: this.currentFps,
      pingMs: this.pingMs,
      frameTimeMs: Math.round(this.frameTimeMs * 10) / 10,
      drawCalls: this.renderer.info.render.calls,
      triangles: this.renderer.info.render.triangles,
      vramMB: this.texFactory.getEstimatedVRAMMB(),
      activeLodLevel: this.activeLodLevel,
      processedPbrCount: this.processedPbrCount,
      qcFocus: this.qcFocus,
      animState: this.localChar.animState,
      speedKmh: Math.round(speedKmh),
      gear,
      rpmNorm,
      headlights: this.activeVehicle?.headlightsOn ?? false,
      siren: this.activeVehicle?.sirenOn ?? false,
      signal: this.activeVehicle?.signalState ?? 0,
      inVehicleId: this.activeVehicle?.id ?? null,
      inVehiclePlate: this.activeVehicle?.plate ?? '',
      inVehicleSoundLabel: this.activeVehicle
        ? VEHICLE_SOUND_PROFILES[this.activeVehicle.soundProfile].shortLabel
        : '',
      inVehicleHasSiren: this.activeVehicle
        ? VEHICLE_SOUND_PROFILES[this.activeVehicle.soundProfile].sirenMode !== 'none'
        : false,
      audioMuted: this.audio.isMuted(),
      activeInterior: this.activeInteriorId,
      activeBiome: this.getActiveBiomeLabel(),
      nearPrompt,
      onlineCount: this.remotePlayers.size + 1,
      isConnected: this.mp.isConnected,
      isSoftwareGl: this.isSoftwareGl,
      cameraMode: this.cameraMode,
      playerX: this.playerPos.x,
      playerZ: this.playerPos.z,
      playerYaw: this.playerYaw,
      timeOfDay: this.settings.timeOfDay,
      minimapEntities,
      activeTaskLabel: this.activeTaskLabel,
      pistolOwned: this.pistolOwned,
      pistolEquipped: this.pistolEquipped,
      ammoInMag: this.ammoInMag,
      ammoReserve: this.ammoReserve,
      combatHint: this.combatHint || undefined,
    });
  }

  private startPingProbe(): void {
    if (this.pingTimer !== null) return;
    const measure = async () => {
      if (this.disposed) return;
      if (typeof navigator !== 'undefined' && !navigator.onLine) {
        this.pingMs = null;
        return;
      }
      const ctrl = new AbortController();
      const timeout = window.setTimeout(() => ctrl.abort(), 4000);
      const t0 = performance.now();
      try {
        const resp = await fetch(`/api/health?t=${Date.now()}`, {
          cache: 'no-store',
          signal: ctrl.signal,
        });
        if (!resp.ok) {
          this.pingMs = null;
        } else {
          this.pingMs = Math.max(1, Math.round(performance.now() - t0));
        }
      } catch {
        this.pingMs = null;
      } finally {
        window.clearTimeout(timeout);
      }
    };
    void measure();
    this.pingTimer = window.setInterval(() => {
      void measure();
    }, 3000);
  }

  public dispose(): void {
    this.disposed = true;
    if (this.pingTimer !== null) {
      window.clearInterval(this.pingTimer);
      this.pingTimer = null;
    }
    cancelAnimationFrame(this.rafId);
    window.removeEventListener('resize', this.onResize);
    window.removeEventListener('keydown', this.onKeyDown);
    window.removeEventListener('keyup', this.onKeyUp);
    window.removeEventListener('mouseup', this.onMouseUp);
    window.removeEventListener('mousemove', this.onMouseMove);
    window.removeEventListener('blur', this.onWindowBlur);
    document.removeEventListener('visibilitychange', this.onVisibilityChange);
    const el = this.renderer?.domElement;
    if (el) {
      el.removeEventListener('webglcontextlost', this.onWebGLContextLost);
      el.removeEventListener('mousedown', this.onMouseDown);
      el.removeEventListener('touchstart', this.onTouchStart);
      el.removeEventListener('touchmove', this.onTouchMove);
      el.removeEventListener('touchend', this.onTouchEnd);
      el.removeEventListener('touchcancel', this.onTouchEnd);
      el.removeEventListener('wheel', this.onWheel);
      el.removeEventListener('contextmenu', this.onContextMenu);
      el.remove();
    }
    void this.mp.disconnect();
    this.texFactory?.dispose();
    this.assetPipeline?.dispose();
    this.vehicles?.dispose();
    this.audio.dispose();
    this.placedCustomModels.forEach((m) => {
      if (m.mixer) {
        m.mixer.stopAllAction();
        m.mixer.uncacheRoot(m.group);
      }
    });
    this.placedCustomModels.clear();
    this.permanentCharTemplate = null;
    this.vehTransition = null;
    this.localChar?.dispose();
    this.combatNpcs.forEach((n) => n.char.dispose());
    this.tracers.forEach((t) => {
      t.mesh.geometry.dispose();
      (t.mesh.material as THREE.Material).dispose();
    });
    if (this.weaponAudioCtx) {
      void this.weaponAudioCtx.close();
      this.weaponAudioCtx = null;
    }
    this.remotePlayers.forEach((r) => r.char.dispose());
    this.composer?.dispose();
    this.pmrem?.dispose();
    this.physics?.dispose();
    this.renderer?.dispose();
  }
}
