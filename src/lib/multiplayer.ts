import { Client, type Room } from '@colyseus/sdk';
import type { ChatMessage, JobCode, OutfitId } from '../game/types.ts';

export interface RemotePlayerSnapshot {
  id: string;
  name: string;
  x: number;
  y: number;
  z: number;
  yaw: number;
  vx: number;
  vy: number;
  vz: number;
  animState: string;
  moveSpeedNorm: number;
  strafeX: number;
  forwardZ: number;
  isGrounded: boolean;
  isCrouching: boolean;
  isSeated: boolean;
  vehicleId: string;
  seatIndex: number;
  lookYaw: number;
  lookPitch: number;
  jobCode: string;
  isOnDuty: boolean;
  outfitId: string;
}

export interface RemoteVehicleSnapshot {
  id: string;
  modelId: string;
  plate: string;
  paintColor: string;
  interiorTheme: string;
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
  driverId: string;
}

export interface MultiplayerCallbacks {
  onConnected: (sessionId: string) => void;
  onDisconnected: () => void;
  onStateSnapshot: (
    players: Map<string, RemotePlayerSnapshot>,
    vehicles: Map<string, RemoteVehicleSnapshot>,
    timeOfDay: number,
  ) => void;
  onChat: (msg: ChatMessage) => void;
  onNotice: (text: string) => void;
}

/**
 * Authoritative Colyseus 0.18 WebSocket Client connecting to the same-origin
 * Node.js server (`/nusantara_downtown` room) with 20 Hz telemetry relay.
 */
export class MultiplayerClient {
  private client: Client;
  private room: Room | null = null;
  public sessionId = '';
  public isConnected = false;
  private disposed = false;

  constructor() {
    const protocol = window.location.protocol === 'https:' ? 'wss' : 'ws';
    const host = window.location.host;
    this.client = new Client(`${protocol}://${host}`);
  }

  async connect(
    options: {
      name: string;
      uid: string;
      jobCode: JobCode;
      isOnDuty: boolean;
      outfitId: OutfitId;
      x: number;
      y: number;
      z: number;
      yaw: number;
    },
    cbs: MultiplayerCallbacks,
  ): Promise<boolean> {
    if (this.room) {
      await this.disconnect();
    }
    this.disposed = false;
    try {
      const joined = await this.client.joinOrCreate('nusantara_downtown', options);
      if (this.disposed) {
        void joined.leave();
        return false;
      }
      this.room = joined;
      this.sessionId = this.room.sessionId;
      this.isConnected = true;
      cbs.onConnected(this.sessionId);

      this.room.onMessage('chat', (msg: ChatMessage) => {
        if (this.disposed) return;
        cbs.onChat(msg);
      });

      this.room.onMessage('system_notice', (payload: { text?: string }) => {
        if (this.disposed) return;
        if (payload?.text) cbs.onNotice(payload.text);
      });

      this.room.onStateChange((state: any) => {
        if (this.disposed || !this.isConnected) return;
        const players = new Map<string, RemotePlayerSnapshot>();
        const vehicles = new Map<string, RemoteVehicleSnapshot>();
        if (state?.players?.forEach) {
          state.players.forEach((p: any, key: string) => {
            players.set(key, {
              id: p.id || key,
              name: p.name || 'Warga',
              x: Number(p.x ?? 0),
              y: Number(p.y ?? 0),
              z: Number(p.z ?? 0),
              yaw: Number(p.yaw ?? 0),
              vx: Number(p.vx ?? 0),
              vy: Number(p.vy ?? 0),
              vz: Number(p.vz ?? 0),
              animState: p.animState || 'idle',
              moveSpeedNorm: Number(p.moveSpeedNorm ?? 0),
              strafeX: Number(p.strafeX ?? 0),
              forwardZ: Number(p.forwardZ ?? 0),
              isGrounded: Boolean(p.isGrounded ?? true),
              isCrouching: Boolean(p.isCrouching ?? false),
              isSeated: Boolean(p.isSeated ?? false),
              vehicleId: p.vehicleId || '',
              seatIndex: Number(p.seatIndex ?? -1),
              lookYaw: Number(p.lookYaw ?? 0),
              lookPitch: Number(p.lookPitch ?? 0),
              jobCode: p.jobCode || 'citizen',
              isOnDuty: Boolean(p.isOnDuty),
              outfitId: p.outfitId || 'civilian',
            });
          });
        }
        if (state?.vehicles?.forEach) {
          state.vehicles.forEach((v: any, key: string) => {
            vehicles.set(key, {
              id: v.id || key,
              modelId: v.modelId || 'gtr_hero',
              plate: v.plate || 'B 1945 NRP',
              paintColor: v.paintColor || '#b91c1c',
              interiorTheme: v.interiorTheme || 'obsidian_red',
              x: Number(v.x ?? 0),
              y: Number(v.y ?? 0.0),
              z: Number(v.z ?? 0),
              qx: Number(v.qx ?? 0),
              qy: Number(v.qy ?? 0),
              qz: Number(v.qz ?? 0),
              qw: Number(v.qw ?? 1),
              speed: Number(v.speed ?? 0),
              steer: Number(v.steer ?? 0),
              throttle: Number(v.throttle ?? 0),
              brake: Number(v.brake ?? 0),
              headlights: Boolean(v.headlights),
              siren: Boolean(v.siren),
              signal: Number(v.signal ?? 0),
              driverId: v.driverId || '',
            });
          });
        }
        cbs.onStateSnapshot(players, vehicles, Number(state?.timeOfDay ?? 15.6));
      });

      this.room.onError((code, message) => {
        console.warn('Multiplayer room error:', code, message);
      });

      this.room.onLeave(() => {
        this.isConnected = false;
        this.room = null;
        if (this.disposed) return;
        cbs.onDisconnected();
      });

      return true;
    } catch (err) {
      console.warn('Multiplayer connection failed:', err);
      this.isConnected = false;
      cbs.onDisconnected();
      return false;
    }
  }

  sendMove(payload: {
    x: number;
    y: number;
    z: number;
    yaw: number;
    vx: number;
    vy: number;
    vz: number;
    animState: string;
    moveSpeedNorm: number;
    strafeX: number;
    forwardZ: number;
    isGrounded: boolean;
    isCrouching: boolean;
    lookYaw: number;
    lookPitch: number;
    event?: string;
  }): void {
    if (!this.isConnected) return;
    this.room?.send('move', payload);
  }

  sendVehicleEnter(vehicleId: string): void {
    if (!this.isConnected) return;
    this.room?.send('vehicle_enter', { vehicleId });
  }

  sendVehicleExit(): void {
    if (!this.isConnected) return;
    this.room?.send('vehicle_exit', {});
  }

  sendVehicleUpdate(payload: {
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
  }): void {
    if (!this.isConnected) return;
    this.room?.send('vehicle_update', payload);
  }

  sendVehiclePaint(vehicleId: string, paintColor: string, interiorTheme: string): void {
    if (!this.isConnected) return;
    this.room?.send('vehicle_paint', { vehicleId, paintColor, interiorTheme });
  }

  sendJobDuty(jobCode: JobCode, isOnDuty: boolean): void {
    if (!this.isConnected) return;
    this.room?.send('job_duty', { jobCode, isOnDuty });
  }

  sendChat(text: string): void {
    if (!this.isConnected) return;
    this.room?.send('chat', { text });
  }

  sendTimeOfDay(timeOfDay: number): void {
    if (!this.isConnected) return;
    this.room?.send('set_time', { timeOfDay });
  }

  sendRPAction(action: string, detail?: string): void {
    if (!this.isConnected) return;
    this.room?.send('rp_action', { action, detail });
  }

  async disconnect(): Promise<void> {
    this.disposed = true;
    if (this.room) {
      await this.room.leave();
      this.room = null;
    }
    this.isConnected = false;
  }
}
