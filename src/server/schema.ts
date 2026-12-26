import { schema, t, type SchemaType } from '@colyseus/schema';

export const PlayerNetState = schema(
  {
    id: t.string().default(''),
    name: t.string().default('Warga'),
    x: t.float32().default(0),
    y: t.float32().default(0),
    z: t.float32().default(34),
    yaw: t.float32().default(Math.PI),
    vx: t.float32().default(0),
    vy: t.float32().default(0),
    vz: t.float32().default(0),
    animState: t.string().default('idle'),
    moveSpeedNorm: t.float32().default(0),
    strafeX: t.float32().default(0),
    forwardZ: t.float32().default(0),
    isGrounded: t.boolean().default(true),
    isCrouching: t.boolean().default(false),
    isSeated: t.boolean().default(false),
    vehicleId: t.string().default(''),
    seatIndex: t.int8().default(-1),
    lookYaw: t.float32().default(0),
    lookPitch: t.float32().default(0),
    jobCode: t.string().default('citizen'),
    isOnDuty: t.boolean().default(false),
    outfitId: t.string().default('civilian'),
    lastEventSeq: t.uint16().default(0),
    lastEvent: t.string().default(''),
  },
  'PlayerNetState',
);
export type PlayerNetState = SchemaType<typeof PlayerNetState>;

export const VehicleNetState = schema(
  {
    id: t.string().default(''),
    modelId: t.string().default('gtr_hero'),
    plate: t.string().default('B 1945 NRP'),
    paintColor: t.string().default('#b91c1c'),
    interiorTheme: t.string().default('obsidian_red'),
    x: t.float32().default(0),
    y: t.float32().default(0.0),
    z: t.float32().default(0),
    qx: t.float32().default(0),
    qy: t.float32().default(0),
    qz: t.float32().default(0),
    qw: t.float32().default(1),
    speed: t.float32().default(0),
    steer: t.float32().default(0),
    throttle: t.float32().default(0),
    brake: t.float32().default(0),
    headlights: t.boolean().default(false),
    siren: t.boolean().default(false),
    signal: t.int8().default(0), // -1 left, 0 off, 1 right
    driverId: t.string().default(''),
  },
  'VehicleNetState',
);
export type VehicleNetState = SchemaType<typeof VehicleNetState>;

export const NusantaraRoomState = schema(
  {
    players: t.map(PlayerNetState),
    vehicles: t.map(VehicleNetState),
    timeOfDay: t.float32().default(15.6), // Golden afternoon benchmark default (0-24)
    tickCount: t.uint32().default(0),
  },
  'NusantaraRoomState',
);
export type NusantaraRoomState = SchemaType<typeof NusantaraRoomState>;
