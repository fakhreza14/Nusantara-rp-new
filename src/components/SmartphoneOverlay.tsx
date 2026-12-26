import { useState } from 'react';
import {
  MapPin,
  MessageSquare,
  Phone,
  Shield,
  Smartphone,
  Wallet,
  X,
  Briefcase,
  Crosshair,
} from 'lucide-react';

interface SmartphoneOverlayProps {
  cash: number;
  bank: number;
  timeOfDay: number;
  pistolOwned: boolean;
  ammo: number;
  onClose: () => void;
  onTeleportGunShop: () => void;
  onToggleDuty: (job: 'police' | 'nurse' | 'citizen') => void;
  onNotify: (msg: string) => void;
}

type PhoneApp = 'home' | 'messages' | 'contacts' | 'wallet';

function fmtClock(h: number): string {
  const norm = ((h % 24) + 24) % 24;
  const hh = Math.floor(norm);
  const mm = Math.floor((norm - hh) * 60);
  return `${String(hh).padStart(2, '0')}:${String(mm).padStart(2, '0')} WIB`;
}

function fmtRupiah(n: number): string {
  return `Rp ${Math.max(0, Math.round(n)).toLocaleString('id-ID')}`;
}

export function SmartphoneOverlay({
  cash,
  bank,
  timeOfDay,
  pistolOwned,
  ammo,
  onClose,
  onTeleportGunShop,
  onToggleDuty,
  onNotify,
}: SmartphoneOverlayProps) {
  const [app, setApp] = useState<PhoneApp>('home');

  return (
    <div className="pointer-events-auto fixed bottom-16 right-4 z-40 flex w-[258px] flex-col overflow-hidden rounded-[28px] border-[3px] border-slate-500/80 bg-neutral-950/95 shadow-2xl backdrop-blur-md">
      {/* Top notch & status bar */}
      <div className="flex flex-col items-center bg-neutral-900/90 px-4 pb-2 pt-2">
        <div className="mb-1.5 h-3 w-20 rounded-full bg-black" />
        <div className="flex w-full items-center justify-between text-[11px] font-semibold text-neutral-200">
          <span>{fmtClock(timeOfDay)}</span>
          <span className="text-emerald-400">4G • 96%</span>
        </div>
      </div>

      {/* Screen body */}
      <div className="flex min-h-[296px] flex-col gap-2.5 p-3">
        {app === 'home' && (
          <>
            <div className="rounded-xl border border-amber-500/30 bg-amber-500/10 px-3 py-2 text-center">
              <div className="flex items-center justify-center gap-1.5 text-[10px] font-semibold uppercase tracking-wider text-amber-300">
                <Smartphone className="h-3.5 w-3.5" />
                Nusantara Smart
              </div>
              <div className="mt-0.5 text-sm font-bold text-emerald-300">{fmtRupiah(cash)}</div>
            </div>

            <div className="grid grid-cols-2 gap-2">
              <button
                type="button"
                onClick={() => setApp('messages')}
                className="flex flex-col items-center gap-1 rounded-xl border border-violet-500/40 bg-violet-950/50 py-3 text-[11px] font-semibold text-violet-100 hover:bg-violet-900/60"
              >
                <MessageSquare className="h-4 w-4 text-violet-300" />
                Pesan
              </button>
              <button
                type="button"
                onClick={() => setApp('contacts')}
                className="flex flex-col items-center gap-1 rounded-xl border border-emerald-500/40 bg-emerald-950/50 py-3 text-[11px] font-semibold text-emerald-100 hover:bg-emerald-900/60"
              >
                <Phone className="h-4 w-4 text-emerald-300" />
                Telepon
              </button>
              <button
                type="button"
                onClick={() => setApp('wallet')}
                className="flex flex-col items-center gap-1 rounded-xl border border-amber-500/40 bg-amber-950/50 py-3 text-[11px] font-semibold text-amber-100 hover:bg-amber-900/60"
              >
                <Wallet className="h-4 w-4 text-amber-300" />
                Dompet
              </button>
              <button
                type="button"
                onClick={() => {
                  onTeleportGunShop();
                  onClose();
                }}
                className="flex flex-col items-center gap-1 rounded-xl border border-red-500/40 bg-red-950/60 py-3 text-[11px] font-semibold text-red-100 hover:bg-red-900/70"
              >
                <Crosshair className="h-4 w-4 text-red-300" />
                Toko Gurun
              </button>
            </div>

            <div className="mt-auto rounded-xl border border-white/10 bg-neutral-900/80 p-2 text-[10px] leading-snug text-neutral-300">
              {pistolOwned
                ? `Pistol 9mm siap di Tas (${ammo} peluru).`
                : 'Cek aplikasi Pesan untuk petunjuk lokasi Pasar Gelap Gurun.'}
            </div>
          </>
        )}

        {app === 'messages' && (
          <div className="flex flex-col gap-2">
            <div className="text-xs font-bold text-amber-300">Pesan Masuk</div>
            <div className="rounded-xl border border-red-500/30 bg-neutral-900/90 p-2.5 text-[11px] text-neutral-200">
              <div className="font-semibold text-red-300">Kontak Misterius</div>
              <p className="mt-1 leading-snug">
                Cari bunker senjata ilegal di timur Kota Oasis (Gurun). Bawa tunai untuk membeli
                Pistol 9mm & amunisi.
              </p>
              <button
                type="button"
                onClick={() => {
                  onTeleportGunShop();
                  onClose();
                }}
                className="mt-2 flex w-full items-center justify-center gap-1 rounded-lg bg-red-600/85 px-2 py-1.5 text-[10px] font-bold text-white"
              >
                <MapPin className="h-3 w-3" />
                Menuju Toko Senjata Gurun
              </button>
            </div>
            <div className="rounded-xl border border-white/10 bg-neutral-900/80 p-2.5 text-[11px] text-neutral-300">
              <div className="font-semibold text-sky-300">Info Kota</div>
              <p className="mt-0.5 leading-snug">
                Gunakan tombol Pukul untuk kombo pukulan 3x sampai lawan jatuh lalu injak!
              </p>
            </div>
          </div>
        )}

        {app === 'contacts' && (
          <div className="flex flex-col gap-2">
            <div className="text-xs font-bold text-emerald-300">Kontak & Layanan</div>
            <button
              type="button"
              onClick={() => {
                onToggleDuty('police');
                onNotify('Panggilan 110 terhubung — status Dinas Polisi diperbarui.');
              }}
              className="flex items-center gap-2 rounded-xl border border-sky-500/40 bg-sky-950/60 px-3 py-2 text-left text-xs font-semibold text-sky-100"
            >
              <Shield className="h-4 w-4 text-sky-300" />
              <div>
                <div>Polisi (110)</div>
                <div className="text-[10px] font-normal text-sky-200/80">On/Off Duty Patroli</div>
              </div>
            </button>
            <button
              type="button"
              onClick={() => {
                onToggleDuty('nurse');
                onNotify('Panggilan 118 terhubung — status Medis RS diperbarui.');
              }}
              className="flex items-center gap-2 rounded-xl border border-rose-500/40 bg-rose-950/60 px-3 py-2 text-left text-xs font-semibold text-rose-100"
            >
              <Briefcase className="h-4 w-4 text-rose-300" />
              <div>
                <div>Ambulans RS (118)</div>
                <div className="text-[10px] font-normal text-rose-200/80">On/Off Duty Perawat</div>
              </div>
            </button>
            <button
              type="button"
              onClick={() => onNotify('Pesan darurat dikirim ke Mekanik Kota.')}
              className="flex items-center gap-2 rounded-xl border border-amber-500/40 bg-amber-950/60 px-3 py-2 text-left text-xs font-semibold text-amber-100"
            >
              <Phone className="h-4 w-4 text-amber-300" />
              <div>
                <div>Mekanik Kota</div>
                <div className="text-[10px] font-normal text-amber-200/80">Bantuan Derek / Servis</div>
              </div>
            </button>
          </div>
        )}

        {app === 'wallet' && (
          <div className="flex flex-col gap-2">
            <div className="text-xs font-bold text-amber-300">Dompet & Bank</div>
            <div className="rounded-xl border border-white/10 bg-neutral-900 p-3 text-xs">
              <div className="text-neutral-400">Uang Tunai</div>
              <div className="text-base font-bold text-emerald-300">{fmtRupiah(cash)}</div>
              <div className="mt-2 text-neutral-400">Saldo Bank</div>
              <div className="text-base font-bold text-sky-300">{fmtRupiah(bank)}</div>
            </div>
            <div className="rounded-xl border border-white/10 bg-neutral-900 p-3 text-xs">
              <div className="text-neutral-400">Status Senjata</div>
              <div className="font-semibold text-neutral-100">
                {pistolOwned ? `Pistol 9mm (${ammo} peluru)` : 'Belum memiliki senjata'}
              </div>
            </div>
          </div>
        )}
      </div>

      {/* Bottom home / close bar */}
      <div className="flex items-center gap-2 border-t border-white/10 bg-neutral-900/95 px-3 py-2.5">
        <button
          type="button"
          onClick={() => setApp('home')}
          className="flex-1 rounded-xl border border-white/15 bg-neutral-800/80 py-1.5 text-[11px] font-semibold text-neutral-200 hover:bg-neutral-700"
        >
          Beranda
        </button>
        <button
          type="button"
          onClick={onClose}
          className="flex flex-1 items-center justify-center gap-1 rounded-xl border border-red-500/50 bg-red-950/70 py-1.5 text-[11px] font-semibold text-red-200 hover:bg-red-900/80"
        >
          <X className="h-3.5 w-3.5" />
          Simpan HP
        </button>
      </div>
    </div>
  );
}
