import { Room, type Client } from 'colyseus';
import {
  NusantaraRoomState,
  PlayerNetState,
  VehicleNetState,
} from './schema.ts';

interface JoinOptions {
  name?: string;
  uid?: string;
  jobCode?: string;
  isOnDuty?: boolean;
  outfitId?: string;
  paintColor?: string;
  interiorTheme?: string;
  x?: number;
  y?: number;
  z?: number;
  yaw?: number;
}

interface PlayerMoveMsg {
  x: number;
  y: number;
  z: number;
  yaw: number;
  vx?: number;
  vy?: number;
  vz?: number;
  animState?: string;
  moveSpeedNorm?: number;
  strafeX?: number;
  forwardZ?: number;
  isGrounded?: boolean;
  isCrouching?: boolean;
  lookYaw?: number;
  lookPitch?: number;
  event?: string;
}

interface VehicleUpdateMsg {
  vehicleId: string;
  x: number;
  y: number;
  z: number;
  qx: number;
  qy: number;
  qz: number;
  qw: number;
  speed: number;
  steer: number;
  throttle: number;
  brake: number;
  headlights: boolean;
  siren: boolean;
  signal: number;
}

const WORLD_BOUND = 4900;
const VALID_JOBS = new Set(['citizen', 'police', 'nurse']);
const VALID_OUTFITS = new Set(['civilian', 'police', 'nurse']);
const VALID_ANIM = new Set([
  'idle',
  'turn',
  'walk',
  'jog',
  'sprint',
  'strafe',
  'jump',
  'fall',
  'land',
  'crouch',
  'crouch_walk',
  'sit',
  'drive',
  'interact',
]);
const HEX_RE = /^#[0-9A-Fa-f]{6}$/;

function clamp(v: number, min: number, max: number): number {
  if (!Number.isFinite(v)) return min;
  return Math.max(min, Math.min(max, v));
}

function wrapAngle(rad: number): number {
  if (!Number.isFinite(rad)) return 0;
  return ((((rad + Math.PI) % (Math.PI * 2)) + Math.PI * 2) % (Math.PI * 2)) - Math.PI;
}

export class NusantaraRoom extends Room<{ state: NusantaraRoomState }> {
  maxClients = 32;
  private lastMoveTimestamp = new Map<string, number>();

  onCreate(): void {
    this.state = new NusantaraRoomState();

    // Seed benchmark district vehicles with server-authoritative IDs
    const gtr = new VehicleNetState();
    gtr.id = 'gtr_hero_1';
    gtr.modelId = 'gtr_hero';
    gtr.plate = 'B 1945 NRP';
    gtr.paintColor = '#b91c1c';
    gtr.interiorTheme = 'obsidian_red';
    gtr.x = 22;
    gtr.y = 0.0;
    gtr.z = 25;
    gtr.qy = Math.sin(Math.PI * 0.39);
    gtr.qw = Math.cos(Math.PI * 0.39);
    this.state.vehicles.set(gtr.id, gtr);

    const patrol = new VehicleNetState();
    patrol.id = 'police_cruiser_1';
    patrol.modelId = 'police_cruiser';
    patrol.plate = 'POLRI 101';
    patrol.paintColor = '#0f172a';
    patrol.interiorTheme = 'carbon_slate';
    patrol.x = 34;
    patrol.y = 0.0;
    patrol.z = -18;
    patrol.qy = Math.sin(Math.PI * 0.5);
    patrol.qw = Math.cos(Math.PI * 0.5);
    this.state.vehicles.set(patrol.id, patrol);

    const amb = new VehicleNetState();
    amb.id = 'ambulance_1';
    amb.modelId = 'ambulance';
    amb.plate = 'RSN 911';
    amb.paintColor = '#f8fafc';
    amb.interiorTheme = 'carbon_slate';
    amb.x = -34;
    amb.y = 0.0;
    amb.z = -18;
    amb.qy = Math.sin(-Math.PI * 0.5);
    amb.qw = Math.cos(-Math.PI * 0.5);
    this.state.vehicles.set(amb.id, amb);

    // 20 Hz server simulation tick
    this.setSimulationInterval(() => {
      this.state.tickCount = (this.state.tickCount + 1) >>> 0;
    }, 50);

    // Player movement + animation telemetry (rate-validated & bounds-clamped)
    this.onMessage('move', (client, msg: PlayerMoveMsg) => {
      const p = this.state.players.get(client.sessionId);
      if (!p || !msg) return;

      const now = Date.now();
      const prevT = this.lastMoveTimestamp.get(client.sessionId) || now - 50;
      const dt = Math.max(0.016, Math.min(0.5, (now - prevT) / 1000));
      this.lastMoveTimestamp.set(client.sessionId, now);

      const targetX = clamp(msg.x, -WORLD_BOUND, WORLD_BOUND);
      const targetY = clamp(msg.y, 0, 48);
      const targetZ = clamp(msg.z, -WORLD_BOUND, WORLD_BOUND);

      // Server anti-cheat speed envelope check (relaxed for highway driving)
      const maxSpeed = p.isSeated ? 78 : 16;
      const dx = targetX - p.x;
      const dz = targetZ - p.z;
      const dist = Math.hypot(dx, dz);
      if (dist > maxSpeed * dt + 4.5) {
        // Snap correction hint for client reconciliation
        const scale = (maxSpeed * dt + 2.0) / Math.max(0.001, dist);
        p.x += dx * scale;
        p.z += dz * scale;
      } else {
        p.x = targetX;
        p.z = targetZ;
      }
      p.y = targetY;
      p.yaw = wrapAngle(msg.yaw);
      p.vx = clamp(msg.vx ?? 0, -60, 60);
      p.vy = clamp(msg.vy ?? 0, -30, 30);
      p.vz = clamp(msg.vz ?? 0, -60, 60);
      p.animState = msg.animState && VALID_ANIM.has(msg.animState) ? msg.animState : p.animState;
      p.moveSpeedNorm = clamp(msg.moveSpeedNorm ?? 0, 0, 1.5);
      p.strafeX = clamp(msg.strafeX ?? 0, -1, 1);
      p.forwardZ = clamp(msg.forwardZ ?? 0, -1, 1);
      p.isGrounded = Boolean(msg.isGrounded ?? true);
      p.isCrouching = Boolean(msg.isCrouching ?? false);
      p.lookYaw = clamp(msg.lookYaw ?? 0, -1.6, 1.6);
      p.lookPitch = clamp(msg.lookPitch ?? 0, -1.0, 1.0);

      if (msg.event && typeof msg.event === 'string' && msg.event.length <= 24) {
        p.lastEvent = msg.event;
        p.lastEventSeq = (p.lastEventSeq + 1) & 0xffff;
      }
    });

    // Server-authoritative vehicle seat enter/exit lock
    this.onMessage('vehicle_enter', (client, payload: { vehicleId?: string }) => {
      const p = this.state.players.get(client.sessionId);
      const vId = payload?.vehicleId;
      if (!p || !vId) return;
      const v = this.state.vehicles.get(vId);
      if (!v) return;
      // Only 1 driver per vehicle
      if (v.driverId && v.driverId !== client.sessionId) {
        client.send('system_notice', { text: 'Kendaraan sedang dikemudikan pemain lain.' });
        return;
      }
      if (p.vehicleId && p.vehicleId !== vId) {
        const old = this.state.vehicles.get(p.vehicleId);
        if (old && old.driverId === client.sessionId) {
          old.driverId = '';
          old.throttle = 0;
          old.brake = 1;
          old.speed = 0;
        }
      }
      v.driverId = client.sessionId;
      p.vehicleId = vId;
      p.seatIndex = 0;
      p.isSeated = true;
      p.animState = 'drive';
    });

    this.onMessage('vehicle_exit', (client) => {
      const p = this.state.players.get(client.sessionId);
      if (!p) return;
      if (p.vehicleId) {
        const v = this.state.vehicles.get(p.vehicleId);
        if (v && v.driverId === client.sessionId) {
          v.driverId = '';
          v.throttle = 0;
          v.brake = 1;
          v.speed = 0;
        }
      }
      p.vehicleId = '';
      p.seatIndex = -1;
      p.isSeated = false;
      p.animState = 'idle';
    });

    this.onMessage('vehicle_update', (client, msg: VehicleUpdateMsg) => {
      if (!msg?.vehicleId) return;
      const v = this.state.vehicles.get(msg.vehicleId);
      if (!v || v.driverId !== client.sessionId) return;
      v.x = clamp(msg.x, -WORLD_BOUND, WORLD_BOUND);
      v.y = clamp(msg.y, -2, 20);
      v.z = clamp(msg.z, -WORLD_BOUND, WORLD_BOUND);
      const qx = clamp(msg.qx, -1, 1);
      const qy = clamp(msg.qy, -1, 1);
      const qz = clamp(msg.qz, -1, 1);
      const qw = clamp(msg.qw, -1, 1);
      const qLen = Math.hypot(qx, qy, qz, qw);
      if (qLen > 0.001) {
        v.qx = qx / qLen;
        v.qy = qy / qLen;
        v.qz = qz / qLen;
        v.qw = qw / qLen;
      }
      v.speed = clamp(msg.speed, -35, 80);
      v.steer = clamp(msg.steer, -1, 1);
      v.throttle = clamp(msg.throttle, 0, 1);
      v.brake = clamp(msg.brake, 0, 1);
      v.headlights = Boolean(msg.headlights);
      v.siren = Boolean(msg.siren);
      v.signal = clamp(Math.round(msg.signal || 0), -1, 1);
    });

    this.onMessage(
      'vehicle_paint',
      (client, msg: { vehicleId?: string; paintColor?: string; interiorTheme?: string }) => {
        const v = msg?.vehicleId ? this.state.vehicles.get(msg.vehicleId) : undefined;
        if (!v) return;
        let changed = false;
        if (msg.paintColor && HEX_RE.test(msg.paintColor)) {
          v.paintColor = msg.paintColor;
          changed = true;
        }
        if (
          msg.interiorTheme &&
          ['obsidian_red', 'tan_executive', 'carbon_slate'].includes(msg.interiorTheme)
        ) {
          v.interiorTheme = msg.interiorTheme;
          changed = true;
        }
        if (changed) {
          this.broadcast('system_notice', {
            text: `${this.state.players.get(client.sessionId)?.name || 'Pemain'} memperbarui warna ${v.plate}.`,
          });
        }
      },
    );

    // Server-authoritative 1-Job-Per-Character Duty Lock
    this.onMessage(
      'job_duty',
      (client, msg: { jobCode?: string; isOnDuty?: boolean }) => {
        const p = this.state.players.get(client.sessionId);
        if (!p || !msg?.jobCode || !VALID_JOBS.has(msg.jobCode)) return;

        const nextJob = msg.jobCode;
        const nextDuty = Boolean(msg.isOnDuty);

        // Enforce 1 active job rule: cannot jump from police -> nurse without resigning to citizen
        if (p.jobCode !== 'citizen' && nextJob !== 'citizen' && nextJob !== p.jobCode) {
          client.send('system_notice', {
            text: `Ditolak: lepaskan pekerjaan ${p.jobCode.toUpperCase()} terlebih dahulu sebelum mengambil ${nextJob.toUpperCase()}.`,
          });
          return;
        }

        p.jobCode = nextJob;
        p.isOnDuty = nextJob === 'citizen' ? false : nextDuty;
        p.outfitId = !p.isOnDuty
          ? 'civilian'
          : p.jobCode === 'police'
            ? 'police'
            : p.jobCode === 'nurse'
              ? 'nurse'
              : 'civilian';

        this.broadcast('chat', {
          sender: 'DISPATCH',
          role: 'system',
          text: p.isOnDuty
            ? `${p.name} mulai bertugas sebagai ${p.jobCode === 'police' ? 'Polisi Polres Metro' : 'Perawat RS Nusantara'}.`
            : `${p.name} selesai bertugas (Off Duty).`,
          ts: Date.now(),
        });
      },
    );

    // Shared RP time-of-day sync
    this.onMessage('set_time', (_client, msg: { timeOfDay?: number }) => {
      if (typeof msg?.timeOfDay === 'number' && Number.isFinite(msg.timeOfDay)) {
        this.state.timeOfDay = ((msg.timeOfDay % 24) + 24) % 24;
      }
    });

    // RP radio/chat broadcast
    this.onMessage('chat', (client, msg: { text?: string }) => {
      const p = this.state.players.get(client.sessionId);
      if (!p || typeof msg?.text !== 'string') return;
      const text = msg.text.trim().slice(0, 180);
      if (!text) return;
      this.broadcast('chat', {
        sender: p.name,
        role: p.isOnDuty ? p.jobCode : 'citizen',
        text,
        ts: Date.now(),
      });
    });

    // RP task announcement (ticket / arrest / triage)
    this.onMessage('rp_action', (client, msg: { action?: string; detail?: string }) => {
      const p = this.state.players.get(client.sessionId);
      if (!p || typeof msg?.action !== 'string') return;
      const action = msg.action.trim().slice(0, 60);
      if (!action) return;
      const detail = typeof msg.detail === 'string' ? msg.detail.trim().slice(0, 120) : '';
      this.broadcast('chat', {
        sender: p.isOnDuty ? (p.jobCode === 'police' ? 'POLRES' : 'IGD RSN') : p.name,
        role: p.isOnDuty ? p.jobCode : 'citizen',
        text: `${p.name}: ${action}${detail ? ` — ${detail}` : ''}`,
        ts: Date.now(),
      });
    });
  }

  onJoin(client: Client, options?: JoinOptions): void {
    const p = new PlayerNetState();
    p.id = client.sessionId;
    p.name =
      typeof options?.name === 'string' && options.name.trim().length >= 2
        ? options.name.trim().slice(0, 40)
        : `Warga-${client.sessionId.slice(0, 4)}`;
    p.x = clamp(options?.x ?? 0, -WORLD_BOUND, WORLD_BOUND);
    p.y = clamp(options?.y ?? 0, 0, 10);
    p.z = clamp(options?.z ?? 34, -WORLD_BOUND, WORLD_BOUND);
    p.yaw = wrapAngle(options?.yaw ?? Math.PI);
    p.jobCode = options?.jobCode && VALID_JOBS.has(options.jobCode) ? options.jobCode : 'citizen';
    p.isOnDuty = p.jobCode === 'citizen' ? false : Boolean(options?.isOnDuty);
    p.outfitId =
      options?.outfitId && VALID_OUTFITS.has(options.outfitId)
        ? options.outfitId
        : p.isOnDuty
          ? p.jobCode === 'police'
            ? 'police'
            : 'nurse'
          : 'civilian';

    this.state.players.set(client.sessionId, p);
    this.broadcast('chat', {
      sender: 'KOTA',
      role: 'system',
      text: `${p.name} bergabung ke Distrik Pusat Nusantara.`,
      ts: Date.now(),
    });
  }

  onLeave(client: Client): void {
    const p = this.state.players.get(client.sessionId);
    if (p) {
      if (p.vehicleId) {
        const v = this.state.vehicles.get(p.vehicleId);
        if (v && v.driverId === client.sessionId) {
          v.driverId = '';
          v.throttle = 0;
          v.brake = 1;
          v.speed = 0;
        }
      }
      this.broadcast('chat', {
        sender: 'KOTA',
        role: 'system',
        text: `${p.name} meninggalkan kota.`,
        ts: Date.now(),
      });
    }
    this.lastMoveTimestamp.delete(client.sessionId);
    this.state.players.delete(client.sessionId);
  }
}
