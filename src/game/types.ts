export type JobCode = 'citizen' | 'police' | 'nurse';
export type OutfitId = 'civilian' | 'police' | 'nurse';
export type VehicleModelId = 'gtr_hero' | 'police_cruiser' | 'ambulance';
export type InteriorThemeId = 'obsidian_red' | 'tan_executive' | 'carbon_slate';
export type QualityPreset = 'medium' | 'high' | 'ultra';
export type CameraMode = 'third_person' | 'cockpit' | 'orbit_inspect';
export type LightingPreset = 'day' | 'sunset' | 'night';
export type VehicleLODOverride = 'auto' | 0 | 1 | 2;
export type QCFocusTarget =
  | 'none'
  | 'vehicle_ext'
  | 'vehicle_int'
  | 'character'
  | 'hospital'
  | 'police'
  | 'bank';

export type AnimStateName =
  | 'idle'
  | 'turn'
  | 'walk'
  | 'jog'
  | 'sprint'
  | 'strafe'
  | 'jump'
  | 'fall'
  | 'land'
  | 'crouch'
  | 'crouch_walk'
  | 'sit'
  | 'drive'
  | 'interact'
  | 'punch_jab'
  | 'punch_cross'
  | 'punch_hook'
  | 'stomp'
  | 'knockdown'
  | 'pistol_aim'
  | 'pistol_shoot';

export interface GraphicsSettings {
  preset: QualityPreset;
  timeOfDay: number; // 0..24
  exposure: number;
  showReflections: boolean;
  showShadows: boolean;
  showPostProcess: boolean;
}

export interface InteractableSpot {
  id: string;
  label: string;
  keyHint: string;
  kind:
    | 'police_duty'
    | 'nurse_duty'
    | 'bank_teller'
    | 'atm'
    | 'patrol_point'
    | 'triage_bed'
    | 'bench'
    | 'showroom_car'
    | 'restaurant'
    | 'gas_station'
    | 'gun_shop';
  x: number;
  y: number;
  z: number;
  radius: number;
  facingYaw?: number;
}

export interface StaticColliderBox {
  hx: number;
  hy: number;
  hz: number;
  x: number;
  y: number;
  z: number;
  rotY?: number;
}

export interface InteriorZone {
  id: string;
  name: string;
  minX: number;
  maxX: number;
  minZ: number;
  maxZ: number;
  maxY: number;
  exposureOffset: number;
}

export interface ChatMessage {
  sender: string;
  role: string;
  text: string;
  ts: number;
}

export interface MinimapEntity {
  id: string;
  x: number;
  z: number;
  yaw: number;
  kind: 'self' | 'player' | 'vehicle' | 'police_veh' | 'ambulance' | 'waypoint';
  label?: string;
}

export interface HudSnapshot {
  fps: number;
  pingMs: number | null;
  frameTimeMs: number;
  drawCalls: number;
  triangles: number;
  vramMB: number;
  activeLodLevel: number;
  processedPbrCount: number;
  qcFocus: QCFocusTarget;
  animState: AnimStateName;
  speedKmh: number;
  gear: number;
  rpmNorm: number;
  headlights: boolean;
  siren: boolean;
  signal: number;
  inVehicleId: string | null;
  inVehiclePlate: string;
  inVehicleSoundLabel: string;
  inVehicleHasSiren: boolean;
  audioMuted: boolean;
  activeInterior: string | null;
  activeBiome: string;
  nearPrompt: { label: string; key: string } | null;
  onlineCount: number;
  isConnected: boolean;
  isSoftwareGl: boolean;
  cameraMode: CameraMode;
  playerX: number;
  playerZ: number;
  playerYaw: number;
  timeOfDay: number;
  minimapEntities: MinimapEntity[];
  activeTaskLabel: string | null;
  pistolOwned?: boolean;
  pistolEquipped?: boolean;
  ammoInMag?: number;
  ammoReserve?: number;
  combatHint?: string | null;
}

export interface AssetSlotSpec {
  id: string;
  category: 'vehicle' | 'character' | 'building' | 'texture';
  label: string;
  expectedFormat: string;
  recommendedSource: string;
  targetTriangles: string;
  textureBudget: string;
  requiredNodesOrMaps: string[];
  targetPath: string;
}
