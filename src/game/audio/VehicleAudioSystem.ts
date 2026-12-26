export type VehicleSoundProfileId =
  | 'hero_sport'
  | 'hero_sedan'
  | 'hero_suv'
  | 'police_suv'
  | 'police_sedan'
  | 'police_sport'
  | 'ambulance_van'
  | 'ambulance_box'
  | 'ambulance_suv';

export type SirenMode = 'none' | 'police_wail_yelp' | 'ambulance_hilo';

export interface VehicleSoundProfile {
  id: VehicleSoundProfileId;
  group: 'hero' | 'police' | 'ambulance';
  label: string;
  shortLabel: string;
  // Base engine frequency (Hz) at idle -> redline
  idleFreq: number;
  maxFreq: number;
  osc1Type: OscillatorType;
  osc2Type: OscillatorType;
  osc2Ratio: number;
  osc2Gain: number;
  subGain: number;
  // Lowpass filter frequency range (Hz)
  filterIdle: number;
  filterMax: number;
  filterQ: number;
  // Character traits
  idleLopeRate: number; // subtle idle pulse Hz (diesel chug / cam lope)
  idleLopeDepth: number;
  turboAmount: number; // 0..1 turbo whistle + BOV
  exhaustPop: boolean; // crackle/pop on upshift & lift-off
  airBrake: boolean; // heavy truck pneumatic hiss on hard brake
  engineVolume: number; // normalized profile gain
  // Horn dual tones (Hz)
  hornFreqA: number;
  hornFreqB: number;
  hornType: OscillatorType;
  hornGain: number;
  // Siren behavior
  sirenMode: SirenMode;
  sirenLowHz: number;
  sirenHighHz: number;
}

export const VEHICLE_SOUND_PROFILES: Record<VehicleSoundProfileId, VehicleSoundProfile> = {
  hero_sport: {
    id: 'hero_sport',
    group: 'hero',
    label: 'Hero Sport Coupe (Twin-Turbo)',
    shortLabel: 'Sport Turbo',
    idleFreq: 56,
    maxFreq: 310,
    osc1Type: 'sawtooth',
    osc2Type: 'sawtooth',
    osc2Ratio: 1.5,
    osc2Gain: 0.42,
    subGain: 0.34,
    filterIdle: 260,
    filterMax: 2400,
    filterQ: 2.2,
    idleLopeRate: 11.5,
    idleLopeDepth: 0.14,
    turboAmount: 0.72,
    exhaustPop: true,
    airBrake: false,
    engineVolume: 0.24,
    hornFreqA: 440,
    hornFreqB: 554.37,
    hornType: 'sawtooth',
    hornGain: 0.16,
    sirenMode: 'none',
    sirenLowHz: 0,
    sirenHighHz: 0,
  },
  hero_sedan: {
    id: 'hero_sedan',
    group: 'hero',
    label: 'Hero Sedan Eksekutif (Halus V6)',
    shortLabel: 'Sedan V6',
    idleFreq: 46,
    maxFreq: 205,
    osc1Type: 'triangle',
    osc2Type: 'sawtooth',
    osc2Ratio: 2.0,
    osc2Gain: 0.2,
    subGain: 0.3,
    filterIdle: 180,
    filterMax: 980,
    filterQ: 1.2,
    idleLopeRate: 7.5,
    idleLopeDepth: 0.06,
    turboAmount: 0.08,
    exhaustPop: false,
    airBrake: false,
    engineVolume: 0.19,
    hornFreqA: 392,
    hornFreqB: 493.88,
    hornType: 'triangle',
    hornGain: 0.18,
    sirenMode: 'none',
    sirenLowHz: 0,
    sirenHighHz: 0,
  },
  hero_suv: {
    id: 'hero_suv',
    group: 'hero',
    label: 'Hero SUV Mewah (V8 Berat)',
    shortLabel: 'SUV V8',
    idleFreq: 38,
    maxFreq: 168,
    osc1Type: 'sawtooth',
    osc2Type: 'triangle',
    osc2Ratio: 1.25,
    osc2Gain: 0.35,
    subGain: 0.55,
    filterIdle: 170,
    filterMax: 920,
    filterQ: 1.5,
    idleLopeRate: 8.5,
    idleLopeDepth: 0.16,
    turboAmount: 0.15,
    exhaustPop: false,
    airBrake: false,
    engineVolume: 0.23,
    hornFreqA: 329.63,
    hornFreqB: 415.3,
    hornType: 'sawtooth',
    hornGain: 0.15,
    sirenMode: 'none',
    sirenLowHz: 0,
    sirenHighHz: 0,
  },
  police_suv: {
    id: 'police_suv',
    group: 'police',
    label: 'Polisi SUV Patroli (Diesel V6)',
    shortLabel: 'Polisi SUV',
    idleFreq: 40,
    maxFreq: 176,
    osc1Type: 'sawtooth',
    osc2Type: 'square',
    osc2Ratio: 1.5,
    osc2Gain: 0.18,
    subGain: 0.52,
    filterIdle: 190,
    filterMax: 1120,
    filterQ: 1.6,
    idleLopeRate: 9.0,
    idleLopeDepth: 0.18,
    turboAmount: 0.26,
    exhaustPop: false,
    airBrake: true,
    engineVolume: 0.22,
    hornFreqA: 349.23,
    hornFreqB: 440,
    hornType: 'sawtooth',
    hornGain: 0.17,
    sirenMode: 'police_wail_yelp',
    sirenLowHz: 600,
    sirenHighHz: 1380,
  },
  police_sedan: {
    id: 'police_sedan',
    group: 'police',
    label: 'Polisi Sedan Patroli (Cruiser)',
    shortLabel: 'Polisi Sedan',
    idleFreq: 48,
    maxFreq: 224,
    osc1Type: 'sawtooth',
    osc2Type: 'triangle',
    osc2Ratio: 1.5,
    osc2Gain: 0.3,
    subGain: 0.38,
    filterIdle: 215,
    filterMax: 1450,
    filterQ: 1.8,
    idleLopeRate: 9.5,
    idleLopeDepth: 0.1,
    turboAmount: 0.22,
    exhaustPop: false,
    airBrake: false,
    engineVolume: 0.21,
    hornFreqA: 370,
    hornFreqB: 466.16,
    hornType: 'sawtooth',
    hornGain: 0.16,
    sirenMode: 'police_wail_yelp',
    sirenLowHz: 650,
    sirenHighHz: 1450,
  },
  police_sport: {
    id: 'police_sport',
    group: 'police',
    label: 'Polisi Sport Interceptor (Turbo)',
    shortLabel: 'Polisi Sport',
    idleFreq: 54,
    maxFreq: 295,
    osc1Type: 'sawtooth',
    osc2Type: 'sawtooth',
    osc2Ratio: 1.5,
    osc2Gain: 0.38,
    subGain: 0.34,
    filterIdle: 250,
    filterMax: 2250,
    filterQ: 2.1,
    idleLopeRate: 11.0,
    idleLopeDepth: 0.13,
    turboAmount: 0.65,
    exhaustPop: true,
    airBrake: false,
    engineVolume: 0.23,
    hornFreqA: 415.3,
    hornFreqB: 523.25,
    hornType: 'sawtooth',
    hornGain: 0.16,
    sirenMode: 'police_wail_yelp',
    sirenLowHz: 680,
    sirenHighHz: 1520,
  },
  ambulance_van: {
    id: 'ambulance_van',
    group: 'ambulance',
    label: 'Ambulans Van Medis (Turbodiesel)',
    shortLabel: 'Ambulans Van',
    idleFreq: 35,
    maxFreq: 148,
    osc1Type: 'sawtooth',
    osc2Type: 'square',
    osc2Ratio: 1.0,
    osc2Gain: 0.16,
    subGain: 0.56,
    filterIdle: 170,
    filterMax: 940,
    filterQ: 1.4,
    idleLopeRate: 10.5,
    idleLopeDepth: 0.24,
    turboAmount: 0.3,
    exhaustPop: false,
    airBrake: false,
    engineVolume: 0.21,
    hornFreqA: 311.13,
    hornFreqB: 392,
    hornType: 'sawtooth',
    hornGain: 0.17,
    sirenMode: 'ambulance_hilo',
    sirenLowHz: 670,
    sirenHighHz: 900,
  },
  ambulance_box: {
    id: 'ambulance_box',
    group: 'ambulance',
    label: 'Ambulans Box IGD (Truk Diesel)',
    shortLabel: 'Ambulans Box',
    idleFreq: 29,
    maxFreq: 126,
    osc1Type: 'sawtooth',
    osc2Type: 'square',
    osc2Ratio: 0.5,
    osc2Gain: 0.22,
    subGain: 0.65,
    filterIdle: 145,
    filterMax: 780,
    filterQ: 1.6,
    idleLopeRate: 9.2,
    idleLopeDepth: 0.3,
    turboAmount: 0.38,
    exhaustPop: false,
    airBrake: true,
    engineVolume: 0.24,
    hornFreqA: 246.94,
    hornFreqB: 311.13,
    hornType: 'sawtooth',
    hornGain: 0.19,
    sirenMode: 'ambulance_hilo',
    sirenLowHz: 610,
    sirenHighHz: 820,
  },
  ambulance_suv: {
    id: 'ambulance_suv',
    group: 'ambulance',
    label: 'Ambulans SUV Tanggap Darurat',
    shortLabel: 'Ambulans SUV',
    idleFreq: 40,
    maxFreq: 180,
    osc1Type: 'sawtooth',
    osc2Type: 'triangle',
    osc2Ratio: 1.5,
    osc2Gain: 0.28,
    subGain: 0.48,
    filterIdle: 195,
    filterMax: 1180,
    filterQ: 1.5,
    idleLopeRate: 8.8,
    idleLopeDepth: 0.16,
    turboAmount: 0.24,
    exhaustPop: false,
    airBrake: false,
    engineVolume: 0.22,
    hornFreqA: 349.23,
    hornFreqB: 440,
    hornType: 'sawtooth',
    hornGain: 0.17,
    sirenMode: 'ambulance_hilo',
    sirenLowHz: 690,
    sirenHighHz: 930,
  },
};

export const VEHICLE_SOUND_PROFILE_LIST: VehicleSoundProfile[] = [
  VEHICLE_SOUND_PROFILES.hero_sport,
  VEHICLE_SOUND_PROFILES.hero_sedan,
  VEHICLE_SOUND_PROFILES.hero_suv,
  VEHICLE_SOUND_PROFILES.police_suv,
  VEHICLE_SOUND_PROFILES.police_sedan,
  VEHICLE_SOUND_PROFILES.police_sport,
  VEHICLE_SOUND_PROFILES.ambulance_van,
  VEHICLE_SOUND_PROFILES.ambulance_box,
  VEHICLE_SOUND_PROFILES.ambulance_suv,
];

export function getDefaultSoundProfileForModel(
  modelId: 'gtr_hero' | 'police_cruiser' | 'ambulance',
): VehicleSoundProfileId {
  if (modelId === 'police_cruiser') return 'police_sedan';
  if (modelId === 'ambulance') return 'ambulance_van';
  return 'hero_sport';
}

export function getSoundProfileForSlot(slot: string): VehicleSoundProfileId | null {
  switch (slot) {
    case 'gtr_hero':
      return 'hero_sport';
    case 'hero_sedan':
      return 'hero_sedan';
    case 'hero_suv':
      return 'hero_suv';
    case 'police_suv':
      return 'police_suv';
    case 'police_sedan':
    case 'police_cruiser':
      return 'police_sedan';
    case 'police_sport':
      return 'police_sport';
    case 'ambulance_van':
    case 'ambulance':
      return 'ambulance_van';
    case 'ambulance_box':
      return 'ambulance_box';
    case 'ambulance_suv':
      return 'ambulance_suv';
    default:
      return null;
  }
}

export interface VehicleAudioFrameInput {
  activeVehicle: {
    id: string;
    profileId: VehicleSoundProfileId;
    speed: number;
    throttle: number;
    brake: number;
    steerAngle: number;
    handbrake: boolean;
    gear: number;
    rpmNorm: number;
    signalState: number;
    isCockpit: boolean;
  } | null;
  sirens: {
    id: string;
    profileId: VehicleSoundProfileId;
    distance: number;
    active: boolean;
  }[];
  elapsed: number;
  dt: number;
}

interface SirenChannel {
  osc: OscillatorNode;
  subOsc: OscillatorNode;
  filter: BiquadFilterNode;
  gain: GainNode;
  mode: SirenMode;
  lowHz: number;
  highHz: number;
  inactiveAt: number | null;
}

const MUTE_STORAGE_KEY = 'nrp_audio_muted';

export class VehicleAudioSystem {
  private ctx: AudioContext | null = null;
  private masterGain: GainNode | null = null;
  private compressor: DynamicsCompressorNode | null = null;
  private noiseBuffer: AudioBuffer | null = null;

  // Active engine synthesis nodes
  private engineOsc1: OscillatorNode | null = null;
  private engineOsc2: OscillatorNode | null = null;
  private engineOsc2Gain: GainNode | null = null;
  private engineSubOsc: OscillatorNode | null = null;
  private engineSubGain: GainNode | null = null;
  private engineLfo: OscillatorNode | null = null;
  private engineLfoGain: GainNode | null = null;
  private engineFilter: BiquadFilterNode | null = null;
  private engineGain: GainNode | null = null;
  private turboOsc: OscillatorNode | null = null;
  private turboGain: GainNode | null = null;
  private cabinFilter: BiquadFilterNode | null = null;

  // Tire screech loop
  private tireSource: AudioBufferSourceNode | null = null;
  private tireFilter: BiquadFilterNode | null = null;
  private tireGain: GainNode | null = null;

  // Horn loop (held)
  private hornOscA: OscillatorNode | null = null;
  private hornOscB: OscillatorNode | null = null;
  private hornFilter: BiquadFilterNode | null = null;
  private hornGain: GainNode | null = null;
  private hornHeld = false;

  // Per-vehicle siren channels (supports active + nearby multiplayer/parked vehicles)
  private sirenChannels = new Map<string, SirenChannel>();
  private pendingTimers = new Set<number>();

  private currentProfileId: VehicleSoundProfileId | null = null;
  private currentVehicleId: string | null = null;
  private lastGear = 0;
  private lastThrottle = 0;
  private lastRpm = 0;
  private lastBlinkParity = -1;
  private airBrakeCooldown = 0;
  private muted = false;
  private disposed = false;

  constructor() {
    try {
      this.muted = localStorage.getItem(MUTE_STORAGE_KEY) === '1';
    } catch {
      this.muted = false;
    }
  }

  public isMuted(): boolean {
    return this.muted;
  }

  public setMuted(muted: boolean): void {
    this.muted = muted;
    try {
      localStorage.setItem(MUTE_STORAGE_KEY, muted ? '1' : '0');
    } catch {
      // ignore storage errors
    }
    if (this.masterGain && this.ctx) {
      this.masterGain.gain.setTargetAtTime(muted ? 0 : 0.72, this.ctx.currentTime, 0.04);
    }
    if (muted) {
      this.hornHeld = false;
    }
  }

  public toggleMuted(): boolean {
    this.setMuted(!this.muted);
    return this.muted;
  }

  public unlock(): void {
    if (this.disposed) return;
    if (!this.ctx) {
      const AudioCtor =
        window.AudioContext ||
        (window as unknown as { webkitAudioContext?: typeof AudioContext }).webkitAudioContext;
      if (!AudioCtor) return;
      try {
        this.ctx = new AudioCtor();
        this.setupGraph();
      } catch {
        this.ctx = null;
        return;
      }
    }
    if (this.ctx.state === 'suspended') {
      void this.ctx.resume().catch(() => {
        // browser may still block until next direct gesture
      });
    }
  }

  private createNoiseBuffer(ctx: AudioContext): AudioBuffer {
    const length = ctx.sampleRate * 2;
    const buffer = ctx.createBuffer(1, length, ctx.sampleRate);
    const data = buffer.getChannelData(0);
    for (let i = 0; i < length; i++) {
      data[i] = Math.random() * 2 - 1;
    }
    return buffer;
  }

  private setupGraph(): void {
    const ctx = this.ctx;
    if (!ctx) return;

    this.compressor = ctx.createDynamicsCompressor();
    this.compressor.threshold.value = -16;
    this.compressor.knee.value = 18;
    this.compressor.ratio.value = 5;
    this.compressor.attack.value = 0.008;
    this.compressor.release.value = 0.14;

    this.masterGain = ctx.createGain();
    this.masterGain.gain.value = this.muted ? 0 : 0.72;

    this.compressor.connect(this.masterGain);
    this.masterGain.connect(ctx.destination);

    this.noiseBuffer = this.createNoiseBuffer(ctx);

    // Cabin filter simulates interior sound dampening in cockpit camera
    this.cabinFilter = ctx.createBiquadFilter();
    this.cabinFilter.type = 'lowpass';
    this.cabinFilter.frequency.value = 9500;
    this.cabinFilter.Q.value = 0.6;
    this.cabinFilter.connect(this.compressor);

    // Engine rig
    this.engineFilter = ctx.createBiquadFilter();
    this.engineFilter.type = 'lowpass';
    this.engineFilter.frequency.value = 240;
    this.engineFilter.Q.value = 1.6;

    this.engineGain = ctx.createGain();
    this.engineGain.gain.value = 0;

    this.engineFilter.connect(this.engineGain);
    this.engineGain.connect(this.cabinFilter);

    this.engineOsc1 = ctx.createOscillator();
    this.engineOsc1.type = 'sawtooth';
    this.engineOsc1.frequency.value = 50;
    this.engineOsc1.connect(this.engineFilter);

    this.engineOsc2 = ctx.createOscillator();
    this.engineOsc2.type = 'triangle';
    this.engineOsc2.frequency.value = 75;
    this.engineOsc2Gain = ctx.createGain();
    this.engineOsc2Gain.gain.value = 0.3;
    this.engineOsc2.connect(this.engineOsc2Gain);
    this.engineOsc2Gain.connect(this.engineFilter);

    this.engineSubOsc = ctx.createOscillator();
    this.engineSubOsc.type = 'sine';
    this.engineSubOsc.frequency.value = 25;
    this.engineSubGain = ctx.createGain();
    this.engineSubGain.gain.value = 0.35;
    this.engineSubOsc.connect(this.engineSubGain);
    this.engineSubGain.connect(this.engineFilter);

    // Subtle idle lope / diesel chug LFO
    this.engineLfo = ctx.createOscillator();
    this.engineLfo.type = 'sine';
    this.engineLfo.frequency.value = 9;
    this.engineLfoGain = ctx.createGain();
    this.engineLfoGain.gain.value = 0;
    this.engineLfo.connect(this.engineLfoGain);
    this.engineLfoGain.connect(this.engineFilter.frequency);

    // Turbo spool whistle
    this.turboOsc = ctx.createOscillator();
    this.turboOsc.type = 'sine';
    this.turboOsc.frequency.value = 1400;
    this.turboGain = ctx.createGain();
    this.turboGain.gain.value = 0;
    this.turboOsc.connect(this.turboGain);
    this.turboGain.connect(this.cabinFilter);

    this.engineOsc1.start();
    this.engineOsc2.start();
    this.engineSubOsc.start();
    this.engineLfo.start();
    this.turboOsc.start();

    // Continuous tire screech noise
    this.tireSource = ctx.createBufferSource();
    this.tireSource.buffer = this.noiseBuffer;
    this.tireSource.loop = true;
    this.tireFilter = ctx.createBiquadFilter();
    this.tireFilter.type = 'bandpass';
    this.tireFilter.frequency.value = 1750;
    this.tireFilter.Q.value = 7.5;
    this.tireGain = ctx.createGain();
    this.tireGain.gain.value = 0;
    this.tireSource.connect(this.tireFilter);
    this.tireFilter.connect(this.tireGain);
    this.tireGain.connect(this.cabinFilter);
    this.tireSource.start();

    // Dual-tone horn rig
    this.hornFilter = ctx.createBiquadFilter();
    this.hornFilter.type = 'lowpass';
    this.hornFilter.frequency.value = 2100;
    this.hornFilter.Q.value = 1.1;
    this.hornGain = ctx.createGain();
    this.hornGain.gain.value = 0;
    this.hornFilter.connect(this.hornGain);
    this.hornGain.connect(this.compressor);

    this.hornOscA = ctx.createOscillator();
    this.hornOscB = ctx.createOscillator();
    this.hornOscA.type = 'sawtooth';
    this.hornOscB.type = 'sawtooth';
    this.hornOscA.frequency.value = 400;
    this.hornOscB.frequency.value = 500;
    this.hornOscA.connect(this.hornFilter);
    this.hornOscB.connect(this.hornFilter);
    this.hornOscA.start();
    this.hornOscB.start();
  }

  private applyEngineProfile(profile: VehicleSoundProfile): void {
    if (!this.ctx || !this.engineOsc1 || !this.engineOsc2 || !this.engineOsc2Gain || !this.engineSubGain || !this.engineFilter || !this.engineLfo || !this.hornOscA || !this.hornOscB) {
      return;
    }
    this.currentProfileId = profile.id;
    this.engineOsc1.type = profile.osc1Type;
    this.engineOsc2.type = profile.osc2Type;
    this.engineOsc2Gain.gain.setTargetAtTime(profile.osc2Gain, this.ctx.currentTime, 0.04);
    this.engineSubGain.gain.setTargetAtTime(profile.subGain, this.ctx.currentTime, 0.04);
    this.engineFilter.Q.value = profile.filterQ;
    this.engineLfo.frequency.value = profile.idleLopeRate;
    this.hornOscA.type = profile.hornType;
    this.hornOscB.type = profile.hornType;
    this.hornOscA.frequency.setTargetAtTime(profile.hornFreqA, this.ctx.currentTime, 0.02);
    this.hornOscB.frequency.setTargetAtTime(profile.hornFreqB, this.ctx.currentTime, 0.02);
  }

  public setHornActive(active: boolean): void {
    if (active) this.unlock();
    this.hornHeld = active;
  }

  public playDoor(kind: 'open' | 'close'): void {
    this.unlock();
    const ctx = this.ctx;
    if (!ctx || !this.compressor || this.muted || ctx.state !== 'running') return;
    const now = ctx.currentTime;

    // Mechanical latch click
    const clickOsc = ctx.createOscillator();
    const clickGain = ctx.createGain();
    clickOsc.type = 'triangle';
    clickOsc.frequency.setValueAtTime(kind === 'open' ? 680 : 420, now);
    clickOsc.frequency.exponentialRampToValueAtTime(kind === 'open' ? 220 : 120, now + 0.045);
    clickGain.gain.setValueAtTime(0.14, now);
    clickGain.gain.exponentialRampToValueAtTime(0.001, now + 0.055);
    clickOsc.connect(clickGain);
    clickGain.connect(this.compressor);
    clickOsc.start(now);
    clickOsc.stop(now + 0.06);

    // Door body thump
    const thumpDelay = kind === 'close' ? 0.02 : 0.045;
    const thumpOsc = ctx.createOscillator();
    const thumpGain = ctx.createGain();
    thumpOsc.type = 'sine';
    thumpOsc.frequency.setValueAtTime(kind === 'close' ? 115 : 88, now + thumpDelay);
    thumpOsc.frequency.exponentialRampToValueAtTime(34, now + thumpDelay + 0.14);
    thumpGain.gain.setValueAtTime(kind === 'close' ? 0.28 : 0.14, now + thumpDelay);
    thumpGain.gain.exponentialRampToValueAtTime(0.001, now + thumpDelay + 0.15);
    thumpOsc.connect(thumpGain);
    thumpGain.connect(this.compressor);
    thumpOsc.start(now + thumpDelay);
    thumpOsc.stop(now + thumpDelay + 0.16);
  }

  private playExhaustPop(): void {
    const ctx = this.ctx;
    if (!ctx || !this.cabinFilter || !this.noiseBuffer || this.muted || ctx.state !== 'running') return;
    const now = ctx.currentTime;
    const src = ctx.createBufferSource();
    src.buffer = this.noiseBuffer;
    const bp = ctx.createBiquadFilter();
    bp.type = 'bandpass';
    bp.frequency.setValueAtTime(340 + Math.random() * 240, now);
    bp.Q.value = 1.6;
    const g = ctx.createGain();
    g.gain.setValueAtTime(0.24, now);
    g.gain.exponentialRampToValueAtTime(0.001, now + 0.075);
    src.connect(bp);
    bp.connect(g);
    g.connect(this.cabinFilter);
    src.start(now);
    src.stop(now + 0.085);
  }

  private playTurboBov(amount: number): void {
    const ctx = this.ctx;
    if (!ctx || !this.cabinFilter || !this.noiseBuffer || this.muted || ctx.state !== 'running') return;
    const now = ctx.currentTime;
    const src = ctx.createBufferSource();
    src.buffer = this.noiseBuffer;
    const hp = ctx.createBiquadFilter();
    hp.type = 'bandpass';
    hp.frequency.setValueAtTime(2800, now);
    hp.frequency.exponentialRampToValueAtTime(1100, now + 0.22);
    hp.Q.value = 2.6;
    const g = ctx.createGain();
    g.gain.setValueAtTime(0.11 * amount, now);
    g.gain.exponentialRampToValueAtTime(0.001, now + 0.24);
    src.connect(hp);
    hp.connect(g);
    g.connect(this.cabinFilter);
    src.start(now);
    src.stop(now + 0.26);
  }

  private playAirBrakeHiss(): void {
    const ctx = this.ctx;
    if (!ctx || !this.cabinFilter || !this.noiseBuffer || this.muted || ctx.state !== 'running') return;
    const now = ctx.currentTime;
    const src = ctx.createBufferSource();
    src.buffer = this.noiseBuffer;
    const hp = ctx.createBiquadFilter();
    hp.type = 'highpass';
    hp.frequency.value = 2400;
    const g = ctx.createGain();
    g.gain.setValueAtTime(0.001, now);
    g.gain.linearRampToValueAtTime(0.13, now + 0.03);
    g.gain.exponentialRampToValueAtTime(0.001, now + 0.34);
    src.connect(hp);
    hp.connect(g);
    g.connect(this.cabinFilter);
    src.start(now);
    src.stop(now + 0.36);
  }

  private playSignalTick(on: boolean): void {
    const ctx = this.ctx;
    if (!ctx || !this.compressor || this.muted || ctx.state !== 'running') return;
    const now = ctx.currentTime;
    const osc = ctx.createOscillator();
    const g = ctx.createGain();
    osc.type = 'square';
    osc.frequency.value = on ? 1280 : 940;
    g.gain.setValueAtTime(0.035, now);
    g.gain.exponentialRampToValueAtTime(0.001, now + 0.022);
    osc.connect(g);
    g.connect(this.compressor);
    osc.start(now);
    osc.stop(now + 0.025);
  }

  /** Plays a short demo rev + optional horn/siren preview for the selected vehicle sound category. */
  public previewProfile(profileId: VehicleSoundProfileId): void {
    this.unlock();
    const ctx = this.ctx;
    if (!ctx || !this.compressor || this.muted) return;
    if (ctx.state === 'suspended') {
      void ctx.resume();
    }
    const profile = VEHICLE_SOUND_PROFILES[profileId];
    const now = ctx.currentTime;

    // 1. Short rev sweep
    const revOsc1 = ctx.createOscillator();
    const revOsc2 = ctx.createOscillator();
    const revSub = ctx.createOscillator();
    const revFilter = ctx.createBiquadFilter();
    const revGain = ctx.createGain();

    revOsc1.type = profile.osc1Type;
    revOsc2.type = profile.osc2Type;
    revSub.type = 'sine';
    revFilter.type = 'lowpass';
    revFilter.Q.value = profile.filterQ;

    const peakFreq = profile.idleFreq + (profile.maxFreq - profile.idleFreq) * 0.72;
    revOsc1.frequency.setValueAtTime(profile.idleFreq, now);
    revOsc1.frequency.exponentialRampToValueAtTime(peakFreq, now + 0.42);
    revOsc1.frequency.exponentialRampToValueAtTime(profile.idleFreq * 1.15, now + 0.92);

    revOsc2.frequency.setValueAtTime(profile.idleFreq * profile.osc2Ratio, now);
    revOsc2.frequency.exponentialRampToValueAtTime(peakFreq * profile.osc2Ratio, now + 0.42);
    revOsc2.frequency.exponentialRampToValueAtTime(profile.idleFreq * 1.15 * profile.osc2Ratio, now + 0.92);

    revSub.frequency.setValueAtTime(profile.idleFreq * 0.5, now);
    revSub.frequency.exponentialRampToValueAtTime(peakFreq * 0.5, now + 0.42);
    revSub.frequency.exponentialRampToValueAtTime(profile.idleFreq * 0.57, now + 0.92);

    revFilter.frequency.setValueAtTime(profile.filterIdle, now);
    revFilter.frequency.exponentialRampToValueAtTime(profile.filterMax * 0.85, now + 0.42);
    revFilter.frequency.exponentialRampToValueAtTime(profile.filterIdle * 1.2, now + 0.92);

    revGain.gain.setValueAtTime(0.001, now);
    revGain.gain.linearRampToValueAtTime(profile.engineVolume, now + 0.08);
    revGain.gain.setValueAtTime(profile.engineVolume * 1.08, now + 0.42);
    revGain.gain.exponentialRampToValueAtTime(0.001, now + 0.98);

    const o2g = ctx.createGain();
    o2g.gain.value = profile.osc2Gain;
    const sg = ctx.createGain();
    sg.gain.value = profile.subGain;

    revOsc1.connect(revFilter);
    revOsc2.connect(o2g);
    o2g.connect(revFilter);
    revSub.connect(sg);
    sg.connect(revFilter);
    revFilter.connect(revGain);
    revGain.connect(this.compressor);

    revOsc1.start(now);
    revOsc2.start(now);
    revSub.start(now);
    revOsc1.stop(now + 1.0);
    revOsc2.stop(now + 1.0);
    revSub.stop(now + 1.0);

    if (profile.exhaustPop) {
      const t1 = window.setTimeout(() => {
        this.pendingTimers.delete(t1);
        this.playExhaustPop();
      }, 480);
      const t2 = window.setTimeout(() => {
        this.pendingTimers.delete(t2);
        this.playExhaustPop();
      }, 620);
      this.pendingTimers.add(t1);
      this.pendingTimers.add(t2);
    }
    if (profile.turboAmount > 0.35) {
      const tb = window.setTimeout(() => {
        this.pendingTimers.delete(tb);
        this.playTurboBov(profile.turboAmount);
      }, 450);
      this.pendingTimers.add(tb);
    }

    // 2. Short horn beep or emergency siren chirp after rev
    const t2 = now + 0.98;
    if (profile.sirenMode !== 'none') {
      const sOsc = ctx.createOscillator();
      const sGain = ctx.createGain();
      sOsc.type = profile.sirenMode === 'police_wail_yelp' ? 'sawtooth' : 'square';
      const sFilter = ctx.createBiquadFilter();
      sFilter.type = 'bandpass';
      sFilter.frequency.value = (profile.sirenLowHz + profile.sirenHighHz) * 0.5;
      sFilter.Q.value = 1.4;
      if (profile.sirenMode === 'police_wail_yelp') {
        sOsc.frequency.setValueAtTime(profile.sirenLowHz, t2);
        sOsc.frequency.linearRampToValueAtTime(profile.sirenHighHz, t2 + 0.28);
        sOsc.frequency.linearRampToValueAtTime(profile.sirenLowHz, t2 + 0.56);
      } else {
        sOsc.frequency.setValueAtTime(profile.sirenLowHz, t2);
        sOsc.frequency.setValueAtTime(profile.sirenHighHz, t2 + 0.28);
      }
      sGain.gain.setValueAtTime(0.001, t2);
      sGain.gain.linearRampToValueAtTime(0.11, t2 + 0.03);
      sGain.gain.setValueAtTime(0.11, t2 + 0.5);
      sGain.gain.exponentialRampToValueAtTime(0.001, t2 + 0.58);
      sOsc.connect(sFilter);
      sFilter.connect(sGain);
      sGain.connect(this.compressor);
      sOsc.start(t2);
      sOsc.stop(t2 + 0.6);
    } else {
      const hA = ctx.createOscillator();
      const hB = ctx.createOscillator();
      const hF = ctx.createBiquadFilter();
      const hG = ctx.createGain();
      hA.type = profile.hornType;
      hB.type = profile.hornType;
      hA.frequency.value = profile.hornFreqA;
      hB.frequency.value = profile.hornFreqB;
      hF.type = 'lowpass';
      hF.frequency.value = 2100;
      hG.gain.setValueAtTime(0.001, t2);
      hG.gain.linearRampToValueAtTime(profile.hornGain, t2 + 0.02);
      hG.gain.setValueAtTime(profile.hornGain, t2 + 0.28);
      hG.gain.exponentialRampToValueAtTime(0.001, t2 + 0.36);
      hA.connect(hF);
      hB.connect(hF);
      hF.connect(hG);
      hG.connect(this.compressor);
      hA.start(t2);
      hB.start(t2);
      hA.stop(t2 + 0.38);
      hB.stop(t2 + 0.38);
    }
  }

  private getOrCreateSirenChannel(id: string, profile: VehicleSoundProfile): SirenChannel | null {
    const existing = this.sirenChannels.get(id);
    if (existing) {
      existing.mode = profile.sirenMode;
      existing.lowHz = profile.sirenLowHz;
      existing.highHz = profile.sirenHighHz;
      return existing;
    }
    if (!this.ctx || !this.cabinFilter) return null;
    const osc = this.ctx.createOscillator();
    const subOsc = this.ctx.createOscillator();
    const filter = this.ctx.createBiquadFilter();
    const gain = this.ctx.createGain();

    osc.type = profile.sirenMode === 'police_wail_yelp' ? 'sawtooth' : 'square';
    subOsc.type = 'triangle';
    filter.type = 'bandpass';
    filter.frequency.value = (profile.sirenLowHz + profile.sirenHighHz) * 0.5;
    filter.Q.value = 1.3;
    gain.gain.value = 0;

    osc.connect(filter);
    subOsc.connect(filter);
    filter.connect(gain);
    gain.connect(this.cabinFilter);
    osc.start();
    subOsc.start();

    const ch: SirenChannel = {
      osc,
      subOsc,
      filter,
      gain,
      mode: profile.sirenMode,
      lowHz: profile.sirenLowHz,
      highHz: profile.sirenHighHz,
      inactiveAt: null,
    };
    this.sirenChannels.set(id, ch);
    return ch;
  }

  public update(input: VehicleAudioFrameInput): void {
    const ctx = this.ctx;
    if (!ctx || ctx.state !== 'running' || !this.engineGain || !this.engineOsc1 || !this.engineOsc2 || !this.engineSubOsc || !this.engineFilter || !this.engineLfoGain || !this.turboOsc || !this.turboGain || !this.tireGain || !this.tireFilter || !this.hornGain || !this.cabinFilter) {
      return;
    }
    const now = ctx.currentTime;
    if (this.airBrakeCooldown > 0) this.airBrakeCooldown -= input.dt;

    if (input.activeVehicle) {
      const av = input.activeVehicle;
      const profile = VEHICLE_SOUND_PROFILES[av.profileId];
      if (this.currentProfileId !== profile.id) {
        this.applyEngineProfile(profile);
      }
      if (this.currentVehicleId !== av.id) {
        this.currentVehicleId = av.id;
        this.lastGear = av.gear;
        this.lastThrottle = av.throttle;
        this.lastRpm = av.rpmNorm;
        this.lastBlinkParity = -1;
      }

      // Cockpit interior dampening vs bright exterior chase camera
      this.cabinFilter.frequency.setTargetAtTime(av.isCockpit ? 2400 : 10500, now, 0.08);

      // Compute smooth pitch & load
      const throttleLoad = Math.max(av.throttle, Math.abs(av.speed) < 0.2 ? 0 : 0.14);
      const revTarget = Math.min(1, Math.max(0.04, av.rpmNorm * 0.85 + throttleLoad * 0.28));
      const baseFreq = profile.idleFreq + (profile.maxFreq - profile.idleFreq) * Math.pow(revTarget, 1.15);

      this.engineOsc1.frequency.setTargetAtTime(baseFreq, now, 0.055);
      this.engineOsc2.frequency.setTargetAtTime(baseFreq * profile.osc2Ratio, now, 0.055);
      this.engineSubOsc.frequency.setTargetAtTime(baseFreq * 0.5, now, 0.055);

      const cutoff = profile.filterIdle + (profile.filterMax - profile.filterIdle) * Math.pow(revTarget, 1.05) + throttleLoad * 280;
      this.engineFilter.frequency.setTargetAtTime(cutoff, now, 0.06);

      // Idle lope / diesel chug stronger at low RPM
      const lopeAmount = profile.idleLopeDepth * cutoff * (1 - revTarget * 0.72);
      this.engineLfoGain.gain.setTargetAtTime(lopeAmount, now, 0.08);

      const engGain = profile.engineVolume * (0.58 + revTarget * 0.42 + av.throttle * 0.18);
      this.engineGain.gain.setTargetAtTime(engGain, now, 0.06);

      // Turbo spool whistle
      if (profile.turboAmount > 0.05) {
        const spool = Math.max(0, revTarget - 0.34) * (0.35 + av.throttle * 0.9);
        this.turboOsc.frequency.setTargetAtTime(1150 + revTarget * 2100, now, 0.07);
        this.turboGain.gain.setTargetAtTime(spool * 0.042 * profile.turboAmount, now, 0.08);
      } else {
        this.turboGain.gain.setTargetAtTime(0, now, 0.08);
      }

      // Upshift pop & turbo BOV on throttle lift-off
      if (av.gear > this.lastGear && av.gear >= 2 && profile.exhaustPop) {
        this.playExhaustPop();
      }
      if (this.lastThrottle > 0.55 && av.throttle < 0.1 && this.lastRpm > 0.52) {
        if (profile.turboAmount > 0.3) this.playTurboBov(profile.turboAmount);
        if (profile.exhaustPop) this.playExhaustPop();
      }

      // Air brake hiss for heavy trucks/SUVs
      if (profile.airBrake && av.brake > 0.75 && Math.abs(av.speed) > 4.5 && this.airBrakeCooldown <= 0) {
        this.playAirBrakeHiss();
        this.airBrakeCooldown = 1.6;
      }

      // Tire screech on handbrake, hard brake at speed, or sharp high-speed cornering
      const speedAbs = Math.abs(av.speed);
      const slipBrake = (av.handbrake || av.brake > 0.85) && speedAbs > 4.0 ? Math.min(1, (speedAbs - 3) / 14) : 0;
      const slipCorner = speedAbs > 9 ? Math.min(1, Math.max(0, Math.abs(av.speed * av.steerAngle) - 3.6) / 4.2) : 0;
      const slip = Math.max(slipBrake, slipCorner * 0.8);
      this.tireGain.gain.setTargetAtTime(slip * 0.11, now, 0.04);
      this.tireFilter.frequency.setTargetAtTime(1550 + slip * 550, now, 0.05);

      // Horn
      this.hornGain.gain.setTargetAtTime(this.hornHeld ? profile.hornGain : 0, now, 0.015);

      // Turn signal dashboard relay click
      if (av.signalState !== 0) {
        const parity = Math.floor(input.elapsed * 2.4) % 2;
        if (parity !== this.lastBlinkParity) {
          this.lastBlinkParity = parity;
          this.playSignalTick(parity === 0);
        }
      } else {
        this.lastBlinkParity = -1;
      }

      this.lastGear = av.gear;
      this.lastThrottle = av.throttle;
      this.lastRpm = av.rpmNorm;
    } else {
      // On foot: silence engine/tire/horn cleanly
      this.engineGain.gain.setTargetAtTime(0, now, 0.1);
      this.turboGain.gain.setTargetAtTime(0, now, 0.08);
      this.tireGain.gain.setTargetAtTime(0, now, 0.06);
      this.hornGain.gain.setTargetAtTime(0, now, 0.02);
      this.cabinFilter.frequency.setTargetAtTime(10500, now, 0.1);
      this.hornHeld = false;
      this.currentVehicleId = null;
      this.lastGear = 0;
      this.lastThrottle = 0;
      this.lastRpm = 0;
      this.lastBlinkParity = -1;
    }

    // Update 3D distance-attenuated sirens (active + nearby remote/parked vehicles)
    const activeIds = new Set<string>();
    for (const s of input.sirens) {
      const profile = VEHICLE_SOUND_PROFILES[s.profileId];
      if (!s.active || profile.sirenMode === 'none' || s.distance > 68) continue;
      activeIds.add(s.id);
      const ch = this.getOrCreateSirenChannel(s.id, profile);
      if (!ch) continue;
      ch.inactiveAt = null;
      const distNorm = Math.max(0, Math.min(1, s.distance / 68));
      const attenuation = (1 - distNorm) * (1 - distNorm);
      let freq = ch.lowHz;
      if (ch.mode === 'police_wail_yelp') {
        // Alternate Patwal Wail (slow sweep) & Yelp (fast sweep) every 5s
        const seg = input.elapsed % 10;
        const t = seg < 5 ? (Math.sin(input.elapsed * 2.4) * 0.5 + 0.5) : (Math.sin(input.elapsed * 11.5) * 0.5 + 0.5);
        freq = ch.lowHz + (ch.highHz - ch.lowHz) * t;
        ch.osc.type = 'sawtooth';
      } else {
        // Authentic Ambulance Hi-Lo two-tone
        const hi = Math.floor(input.elapsed * 1.65) % 2 === 0;
        freq = hi ? ch.highHz : ch.lowHz;
        ch.osc.type = 'square';
      }
      ch.osc.frequency.setTargetAtTime(freq, now, ch.mode === 'ambulance_hilo' ? 0.015 : 0.03);
      ch.subOsc.frequency.setTargetAtTime(freq * 0.5, now, 0.03);
      ch.filter.frequency.setTargetAtTime(Math.max(700, freq * 1.08), now, 0.04);
      ch.gain.gain.setTargetAtTime(attenuation * 0.115, now, 0.06);
    }

    // Fade down & clean inactive siren channels smoothly
    this.sirenChannels.forEach((ch, id) => {
      if (!activeIds.has(id)) {
        if (ch.inactiveAt === null) {
          ch.inactiveAt = now;
          ch.gain.gain.setTargetAtTime(0, now, 0.07);
        }
        if (now - ch.inactiveAt >= 0.42) {
          try {
            ch.osc.stop();
            ch.subOsc.stop();
            ch.osc.disconnect();
            ch.subOsc.disconnect();
            ch.filter.disconnect();
            ch.gain.disconnect();
          } catch {
            // already stopped
          }
          this.sirenChannels.delete(id);
        }
      }
    });
  }

  public dispose(): void {
    this.disposed = true;
    this.pendingTimers.forEach((id) => window.clearTimeout(id));
    this.pendingTimers.clear();
    this.sirenChannels.forEach((ch) => {
      try {
        ch.osc.stop();
        ch.subOsc.stop();
      } catch {
        // ignore
      }
    });
    this.sirenChannels.clear();
    if (this.ctx) {
      void this.ctx.close().catch(() => {
        // ignore
      });
      this.ctx = null;
    }
  }
}
