import { useEffect, useRef, useState } from 'react';
import {
  ArrowLeft,
  ArrowRight,
  Camera,
  ChevronLeft,
  ChevronRight,
  DoorOpen,
  Lightbulb,
  Megaphone,
  Octagon,
  RotateCcw,
  Siren,
  Zap,
} from 'lucide-react';
import type { HudSnapshot } from '../game/types.ts';

interface MobileControlsProps {
  hud: HudSnapshot;
  onMove: (x: number, y: number) => void;
  onActions: (partial: {
    sprint?: boolean;
    jump?: boolean;
    throttle?: number;
    brake?: number;
    steer?: number;
    handbrake?: boolean;
  }) => void;
  onClear: () => void;
  onContextAction: () => void;
  onToggleCrouch: () => void;
  onCycleCamera: () => void;
  onToggleHeadlights: () => void;
  onToggleSiren: () => void;
  onHornChange: (active: boolean) => void;
  onToggleSignal: (side: -1 | 1) => void;
  onResetVehicle: () => void;
  onPunch?: () => void;
  onShoot?: () => void;
  onReload?: () => void;
}

const JOY_MAX_RADIUS = 38;

export function MobileControls({
  hud,
  onMove,
  onActions,
  onClear,
  onContextAction,
  onToggleCrouch,
  onCycleCamera,
  onToggleHeadlights,
  onToggleSiren,
  onHornChange,
  onToggleSignal,
  onResetVehicle,
  onPunch,
  onShoot,
  onReload,
}: MobileControlsProps) {
  const inVehicle = Boolean(hud.inVehicleId);

  // Analog joystick state (on-foot)
  const joyBaseRef = useRef<HTMLDivElement | null>(null);
  const joyPointerId = useRef<number | null>(null);
  const [knob, setKnob] = useState({ x: 0, y: 0, active: false });

  // Hold button visual states
  const [sprintHeld, setSprintHeld] = useState(false);
  const [jumpHeld, setJumpHeld] = useState(false);
  const [leftHeld, setLeftHeld] = useState(false);
  const [rightHeld, setRightHeld] = useState(false);
  const [gasHeld, setGasHeld] = useState(false);
  const [brakeHeld, setBrakeHeld] = useState(false);
  const [handbrakeHeld, setHandbrakeHeld] = useState(false);
  const [hornHeld, setHornHeld] = useState(false);

  // Ensure steering stays accurate when sliding or releasing one side
  const steerRef = useRef({ left: false, right: false });
  const pushSteer = (left: boolean, right: boolean) => {
    steerRef.current = { left, right };
    setLeftHeld(left);
    setRightHeld(right);
    onActions({ steer: (right ? 1 : 0) - (left ? 1 : 0) });
  };

  // Clear stuck inputs when switching vehicle mode or unmounting
  useEffect(() => {
    joyPointerId.current = null;
    setKnob({ x: 0, y: 0, active: false });
    setSprintHeld(false);
    setJumpHeld(false);
    setLeftHeld(false);
    setRightHeld(false);
    setGasHeld(false);
    setBrakeHeld(false);
    setHandbrakeHeld(false);
    setHornHeld(false);
    onHornChange(false);
    steerRef.current = { left: false, right: false };
    onClear();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [inVehicle]);

  useEffect(() => {
    return () => {
      onHornChange(false);
      onClear();
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const updateJoystickFromEvent = (clientX: number, clientY: number) => {
    const el = joyBaseRef.current;
    if (!el) return;
    const rect = el.getBoundingClientRect();
    const cx = rect.left + rect.width * 0.5;
    const cy = rect.top + rect.height * 0.5;
    const dx = clientX - cx;
    const dy = clientY - cy;
    const dist = Math.hypot(dx, dy);
    const clamped = Math.min(JOY_MAX_RADIUS, dist);
    const angle = Math.atan2(dy, dx);
    const kx = dist > 0 ? Math.cos(angle) * clamped : 0;
    const ky = dist > 0 ? Math.sin(angle) * clamped : 0;

    setKnob({ x: kx, y: ky, active: true });

    const nx = kx / JOY_MAX_RADIUS;
    const ny = -ky / JOY_MAX_RADIUS; // up on screen = forward (+1)
    const mag = Math.hypot(nx, ny);
    if (mag < 0.12) {
      onMove(0, 0);
    } else {
      onMove(nx, ny);
    }
  };

  const resetJoystick = () => {
    joyPointerId.current = null;
    setKnob({ x: 0, y: 0, active: false });
    onMove(0, 0);
  };

  const makeHoldHandlers = (onDown: () => void, onUp: () => void) => ({
    onPointerDown: (e: React.PointerEvent<HTMLButtonElement>) => {
      e.preventDefault();
      e.stopPropagation();
      try {
        e.currentTarget.setPointerCapture(e.pointerId);
      } catch {
        // ignore if unsupported
      }
      onDown();
    },
    onPointerUp: (e: React.PointerEvent<HTMLButtonElement>) => {
      e.preventDefault();
      e.stopPropagation();
      onUp();
    },
    onPointerCancel: (e: React.PointerEvent<HTMLButtonElement>) => {
      e.preventDefault();
      e.stopPropagation();
      onUp();
    },
    onLostPointerCapture: () => {
      onUp();
    },
  });

  const isCrouching = hud.animState === 'crouch' || hud.animState === 'crouch_walk';

  if (inVehicle) {
    return (
      <div className="pointer-events-none fixed inset-x-0 bottom-12 z-20 flex items-end justify-between px-3 sm:px-5">
        {/* Left side: Signals + Steering Left/Right */}
        <div className="pointer-events-auto flex flex-col gap-2">
          <div className="flex items-center gap-1.5">
            <button
              type="button"
              onClick={() => onToggleSignal(-1)}
              className={`flex h-9 w-12 touch-none items-center justify-center rounded-lg border text-xs font-semibold active:scale-95 ${
                hud.signal === -1
                  ? 'border-amber-400 bg-amber-500/80 text-neutral-950'
                  : 'border-white/20 bg-neutral-950/60 text-neutral-200'
              }`}
              aria-label="Sein Kiri"
            >
              <ArrowLeft className="h-4 w-4" />
            </button>
            <button
              type="button"
              onClick={() => onToggleSignal(1)}
              className={`flex h-9 w-12 touch-none items-center justify-center rounded-lg border text-xs font-semibold active:scale-95 ${
                hud.signal === 1
                  ? 'border-amber-400 bg-amber-500/80 text-neutral-950'
                  : 'border-white/20 bg-neutral-950/60 text-neutral-200'
              }`}
              aria-label="Sein Kanan"
            >
              <ArrowRight className="h-4 w-4" />
            </button>
          </div>
          <div className="flex items-center gap-2.5">
            <button
              type="button"
              {...makeHoldHandlers(
                () => pushSteer(true, steerRef.current.right),
                () => pushSteer(false, steerRef.current.right),
              )}
              className={`flex h-16 w-16 touch-none select-none items-center justify-center rounded-xl border transition ${
                leftHeld
                  ? 'border-amber-400 bg-amber-500/75 text-neutral-950 scale-95'
                  : 'border-white/25 bg-neutral-950/60 text-white'
              }`}
              aria-label="Belok Kiri"
            >
              <ChevronLeft className="h-8 w-8" />
            </button>
            <button
              type="button"
              {...makeHoldHandlers(
                () => pushSteer(steerRef.current.left, true),
                () => pushSteer(steerRef.current.left, false),
              )}
              className={`flex h-16 w-16 touch-none select-none items-center justify-center rounded-xl border transition ${
                rightHeld
                  ? 'border-amber-400 bg-amber-500/75 text-neutral-950 scale-95'
                  : 'border-white/25 bg-neutral-950/60 text-white'
              }`}
              aria-label="Belok Kanan"
            >
              <ChevronRight className="h-8 w-8" />
            </button>
          </div>
        </div>

        {/* Right side: Vehicle utilities + Brake/Handbrake/Gas pedals */}
        <div className="pointer-events-auto flex flex-col items-end gap-2">
          <div className="flex items-center gap-1.5">
            <button
              type="button"
              onClick={onResetVehicle}
              className="flex h-9 w-9 touch-none items-center justify-center rounded-lg border border-white/20 bg-neutral-950/60 text-neutral-200 active:scale-95"
              aria-label="Reset Kendaraan"
              title="Reset Posisi"
            >
              <RotateCcw className="h-4 w-4" />
            </button>
            <button
              type="button"
              {...makeHoldHandlers(
                () => {
                  setHornHeld(true);
                  onHornChange(true);
                },
                () => {
                  setHornHeld(false);
                  onHornChange(false);
                },
              )}
              className={`flex h-9 w-9 touch-none select-none items-center justify-center rounded-lg border active:scale-95 ${
                hornHeld
                  ? 'border-amber-300 bg-amber-500/85 text-neutral-950'
                  : 'border-white/20 bg-neutral-950/60 text-neutral-200'
              }`}
              aria-label="Klakson"
              title="Klakson"
            >
              <Megaphone className="h-4 w-4" />
            </button>
            <button
              type="button"
              onClick={onToggleHeadlights}
              className={`flex h-9 w-9 touch-none items-center justify-center rounded-lg border active:scale-95 ${
                hud.headlights
                  ? 'border-sky-400 bg-sky-500/75 text-neutral-950'
                  : 'border-white/20 bg-neutral-950/60 text-neutral-200'
              }`}
              aria-label="Lampu"
            >
              <Lightbulb className="h-4 w-4" />
            </button>
            {hud.inVehicleHasSiren && (
              <button
                type="button"
                onClick={onToggleSiren}
                className={`flex h-9 w-9 touch-none items-center justify-center rounded-lg border active:scale-95 ${
                  hud.siren
                    ? 'border-red-400 bg-red-600/85 text-white'
                    : 'border-white/20 bg-neutral-950/60 text-neutral-200'
                }`}
                aria-label="Sirine"
              >
                <Siren className="h-4 w-4" />
              </button>
            )}
            <button
              type="button"
              onClick={onCycleCamera}
              className="flex h-9 w-9 touch-none items-center justify-center rounded-lg border border-white/20 bg-neutral-950/60 text-neutral-200 active:scale-95"
              aria-label="Ganti Kamera"
            >
              <Camera className="h-4 w-4" />
            </button>
            <button
              type="button"
              onClick={onContextAction}
              className="flex h-9 touch-none items-center gap-1 rounded-lg border border-amber-500/70 bg-amber-950/80 px-2.5 text-[11px] font-semibold text-amber-200 active:scale-95"
              aria-label="Keluar Kendaraan"
            >
              <DoorOpen className="h-3.5 w-3.5" />
              Keluar
            </button>
          </div>

          <div className="flex items-end gap-2">
            <button
              type="button"
              {...makeHoldHandlers(
                () => {
                  setHandbrakeHeld(true);
                  onActions({ handbrake: true });
                },
                () => {
                  setHandbrakeHeld(false);
                  onActions({ handbrake: false });
                },
              )}
              className={`flex h-12 w-12 touch-none select-none flex-col items-center justify-center rounded-xl border text-[10px] font-semibold transition ${
                handbrakeHeld
                  ? 'border-amber-400 bg-amber-500/80 text-neutral-950 scale-95'
                  : 'border-white/20 bg-neutral-950/60 text-neutral-200'
              }`}
              aria-label="Rem Tangan"
            >
              <Octagon className="h-4 w-4" />
              <span>H-BRK</span>
            </button>
            <button
              type="button"
              {...makeHoldHandlers(
                () => {
                  setBrakeHeld(true);
                  onActions({ brake: 1 });
                },
                () => {
                  setBrakeHeld(false);
                  onActions({ brake: 0 });
                },
              )}
              className={`flex h-16 w-14 touch-none select-none flex-col items-center justify-center rounded-xl border text-[11px] font-bold transition ${
                brakeHeld
                  ? 'border-red-400 bg-red-600/85 text-white scale-95'
                  : 'border-red-500/50 bg-red-950/55 text-red-200'
              }`}
              aria-label="Rem dan Mundur"
            >
              <span>REM</span>
              <span className="text-[9px] font-normal opacity-80">Mundur</span>
            </button>
            <button
              type="button"
              {...makeHoldHandlers(
                () => {
                  setGasHeld(true);
                  onActions({ throttle: 1 });
                },
                () => {
                  setGasHeld(false);
                  onActions({ throttle: 0 });
                },
              )}
              className={`flex h-24 w-16 touch-none select-none flex-col items-center justify-center rounded-xl border text-xs font-bold transition ${
                gasHeld
                  ? 'border-emerald-300 bg-emerald-500/85 text-neutral-950 scale-95'
                  : 'border-emerald-500/60 bg-emerald-950/60 text-emerald-200'
              }`}
              aria-label="Gas"
            >
              <span>GAS</span>
              <span className="text-[10px] font-normal opacity-85">Maju</span>
            </button>
          </div>
        </div>
      </div>
    );
  }

  return (
    <div className="pointer-events-none fixed inset-x-0 bottom-12 z-20 flex items-end justify-between px-3 sm:px-5">
      {/* Left side: Crouch toggle + Analog Joystick */}
      <div className="pointer-events-auto flex flex-col items-start gap-2">
        <button
          type="button"
          onClick={onToggleCrouch}
          className={`flex h-8 touch-none items-center rounded-lg border px-2.5 text-[11px] font-semibold active:scale-95 ${
            isCrouching
              ? 'border-amber-400 bg-amber-500/80 text-neutral-950'
              : 'border-white/20 bg-neutral-950/60 text-neutral-200'
          }`}
          aria-label="Jongkok"
        >
          Jongkok
        </button>

        <div
          ref={joyBaseRef}
          onPointerDown={(e) => {
            e.preventDefault();
            e.stopPropagation();
            joyPointerId.current = e.pointerId;
            try {
              e.currentTarget.setPointerCapture(e.pointerId);
            } catch {
              // ignore if unsupported
            }
            updateJoystickFromEvent(e.clientX, e.clientY);
          }}
          onPointerMove={(e) => {
            if (joyPointerId.current !== e.pointerId) return;
            e.preventDefault();
            e.stopPropagation();
            updateJoystickFromEvent(e.clientX, e.clientY);
          }}
          onPointerUp={(e) => {
            if (joyPointerId.current !== e.pointerId) return;
            e.preventDefault();
            e.stopPropagation();
            resetJoystick();
          }}
          onPointerCancel={(e) => {
            if (joyPointerId.current !== e.pointerId) return;
            resetJoystick();
          }}
          onLostPointerCapture={resetJoystick}
          className={`relative flex h-28 w-28 touch-none select-none items-center justify-center rounded-full border transition-colors ${
            knob.active
              ? 'border-amber-400/80 bg-neutral-900/70'
              : 'border-white/25 bg-neutral-950/55'
          }`}
          aria-label="Joystick Gerak"
        >
          {/* Directional guides */}
          <span className="pointer-events-none absolute top-1.5 h-1.5 w-1.5 rounded-full bg-white/30" />
          <span className="pointer-events-none absolute bottom-1.5 h-1.5 w-1.5 rounded-full bg-white/30" />
          <span className="pointer-events-none absolute left-1.5 h-1.5 w-1.5 rounded-full bg-white/30" />
          <span className="pointer-events-none absolute right-1.5 h-1.5 w-1.5 rounded-full bg-white/30" />

          {/* Movable thumbstick knob */}
          <div
            className={`pointer-events-none h-12 w-12 rounded-full border shadow-lg transition-colors ${
              knob.active
                ? 'border-amber-200 bg-amber-500/85'
                : 'border-white/40 bg-neutral-200/30'
            }`}
            style={{
              transform: `translate(${knob.x}px, ${knob.y}px)`,
            }}
          />
        </div>
      </div>

      {/* Right side: Context Action + Camera + Sprint + Jump */}
      <div className="pointer-events-auto flex flex-col items-end gap-2">
        <div className="flex items-center gap-1.5">
          {hud.nearPrompt && (
            <button
              type="button"
              onClick={onContextAction}
              className="flex h-10 max-w-[165px] touch-none items-center gap-1.5 truncate rounded-lg border border-emerald-400/80 bg-emerald-600/85 px-3 text-[11px] font-bold text-white shadow-lg active:scale-95"
            >
              <span className="truncate">{hud.nearPrompt.label}</span>
            </button>
          )}
          <button
            type="button"
            onClick={onCycleCamera}
            className="flex h-10 w-10 touch-none items-center justify-center rounded-lg border border-white/20 bg-neutral-950/60 text-neutral-200 active:scale-95"
            aria-label="Ganti Kamera"
          >
            <Camera className="h-4 w-4" />
          </button>
        </div>

        <div className="flex items-end gap-2">
          {hud.pistolEquipped && onShoot && (
            <>
              <button
                type="button"
                onClick={onReload}
                className="flex h-11 w-11 touch-none select-none items-center justify-center rounded-full border border-amber-400/60 bg-neutral-950/75 text-[10px] font-bold text-amber-200 active:scale-95"
                aria-label="Reload"
              >
                RLD
              </button>
              <button
                type="button"
                onClick={onShoot}
                className="flex h-14 w-14 touch-none select-none flex-col items-center justify-center rounded-full border border-red-400/80 bg-red-700/85 text-[10px] font-bold text-white shadow-lg active:scale-95"
                aria-label="Tembak"
              >
                <span>TEMBAK</span>
                <span className="text-[9px] font-normal opacity-90">{hud.ammoInMag ?? 0}</span>
              </button>
            </>
          )}
          {onPunch && (
            <button
              type="button"
              onClick={onPunch}
              className="flex h-14 w-14 touch-none select-none items-center justify-center rounded-full border border-orange-400/75 bg-orange-950/75 text-[10px] font-bold text-orange-100 active:scale-95"
              aria-label="Pukul"
            >
              PUKUL
            </button>
          )}
          <button
            type="button"
            {...makeHoldHandlers(
              () => {
                setSprintHeld(true);
                onActions({ sprint: true });
              },
              () => {
                setSprintHeld(false);
                onActions({ sprint: false });
              },
            )}
            className={`flex h-14 w-14 touch-none select-none flex-col items-center justify-center rounded-full border text-[10px] font-bold transition ${
              sprintHeld
                ? 'border-amber-300 bg-amber-500/85 text-neutral-950 scale-95'
                : 'border-white/25 bg-neutral-950/60 text-neutral-100'
            }`}
            aria-label="Lari"
          >
            <Zap className="h-4 w-4" />
            <span>LARI</span>
          </button>

          <button
            type="button"
            {...makeHoldHandlers(
              () => {
                setJumpHeld(true);
                onActions({ jump: true });
              },
              () => {
                setJumpHeld(false);
                onActions({ jump: false });
              },
            )}
            className={`flex h-16 w-16 touch-none select-none flex-col items-center justify-center rounded-full border text-[11px] font-bold transition ${
              jumpHeld
                ? 'border-sky-300 bg-sky-500/85 text-neutral-950 scale-95'
                : 'border-white/25 bg-neutral-950/60 text-white'
            }`}
            aria-label="Lompat"
          >
            LOMPAT
          </button>
        </div>
      </div>
    </div>
  );
}
