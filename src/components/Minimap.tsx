import { useEffect, useRef, useState } from 'react';
import type { MinimapEntity } from '../game/types.ts';

interface MinimapProps {
  entities: MinimapEntity[];
  playerX: number;
  playerZ: number;
  playerYaw: number;
}

const TOWNS: { name: string; x: number; z: number; accent: string }[] = [
  { name: 'RIMBA', x: -2800, z: 0, accent: '#4ade80' },
  { name: 'KOTA', x: 0, z: 0, accent: '#93c5fd' },
  { name: 'OASIS', x: 2800, z: 0, accent: '#fbbf24' },
  { name: 'GUNUNG', x: 0, z: -2050, accent: '#bae6fd' },
];

const MOUNTAINS: [number, number, number][] = [
  // Inner-city hills
  [-125, -495, 66], [125, -495, 68],
  [-128, -895, 76], [128, -895, 78],
  [-710, -495, 72], [710, -495, 74],
  // Pegunungan Nusantara alpine peaks
  [-390, -1920, 210], [-760, -1810, 195], [-1120, -2060, 225],
  [-310, -2380, 240], [-680, -2450, 215], [-1040, -2540, 235],
  [390, -1910, 215], [760, -1800, 195], [1120, -2050, 230],
  [310, -2360, 245], [680, -2430, 220], [1040, -2520, 235],
];

const LANDMARKS: { x: number; z: number; bw: number; bd: number; col: string; lbl: string }[] = [
  // Kota Besar
  { x: -50, z: -48, bw: 36, bd: 24, col: '#0f766e', lbl: 'RS' },
  { x: 50, z: -48, bw: 34, bd: 24, col: '#1d4ed8', lbl: 'POL' },
  { x: -50, z: 48, bw: 32, bd: 22, col: '#b45309', lbl: 'BNK' },
  { x: 50, z: 46, bw: 26, bd: 18, col: '#991b1b', lbl: 'GTR' },
  { x: -52, z: 110, bw: 26, bd: 18, col: '#c2410c', lbl: 'RST' },
  { x: 52, z: 110, bw: 32, bd: 22, col: '#dc2626', lbl: 'SPBU' },
  // Desa Rimba (Hutan — clear of NS highway x = -2800)
  { x: -2852, z: -46, bw: 32, bd: 22, col: '#0f766e', lbl: 'RS' },
  { x: -2750, z: -46, bw: 26, bd: 18, col: '#c2410c', lbl: 'RST' },
  { x: -2852, z: 46, bw: 32, bd: 22, col: '#dc2626', lbl: 'SPBU' },
  // Kota Oasis (Gurun — clear of NS highway x = +2800)
  { x: 2750, z: -46, bw: 32, bd: 22, col: '#0f766e', lbl: 'RS' },
  { x: 2852, z: -46, bw: 26, bd: 18, col: '#c2410c', lbl: 'RST' },
  { x: 2852, z: 46, bw: 32, bd: 22, col: '#dc2626', lbl: 'SPBU' },
  // Gardu Pandang Pegunungan
  { x: -38, z: -1560, bw: 26, bd: 20, col: '#0369a1', lbl: 'VIEW' },
];

export function Minimap({ entities, playerX, playerZ, playerYaw }: MinimapProps) {
  const ref = useRef<HTMLCanvasElement | null>(null);
  const [worldMode, setWorldMode] = useState(false);

  useEffect(() => {
    const c = ref.current;
    if (!c) return;
    const ctx = c.getContext('2d');
    if (!ctx) return;

    const w = c.width;
    const h = c.height;
    const cx = w * 0.5;
    const cy = h * 0.5;

    ctx.fillStyle = '#0c121b';
    ctx.fillRect(0, 0, w, h);

    const scale = worldMode ? Math.min(w, h) / 10200 : 0.42;
    const originX = worldMode ? 0 : playerX;
    const originZ = worldMode ? 0 : playerZ;

    const toPx = (wx: number, wz: number) => ({
      x: cx + (wx - originX) * scale,
      y: cy + (wz - originZ) * scale,
    });

    // Three-biome base regions (Hutan / Kota Besar / Gurun)
    const drawBiomeRect = (x0: number, x1: number, z0: number, z1: number, col: string) => {
      const a = toPx(x0, z0);
      const b = toPx(x1, z1);
      ctx.fillStyle = col;
      ctx.fillRect(a.x, a.y, b.x - a.x, b.y - a.y);
    };
    drawBiomeRect(-5000, -1600, -5000, 5000, '#14291b');
    drawBiomeRect(-1600, 1600, -5000, 5000, '#111827');
    drawBiomeRect(1600, 5000, -5000, 5000, '#3a2c18');
    // Subtle alpine slate tint for Pegunungan Nusantara
    drawBiomeRect(-1500, 1500, -2750, -1440, '#1d2934');

    // Lakes (moved clear of NS highways)
    const drawLake = (lx: number, lz: number, rx: number, rz: number) => {
      const p = toPx(lx, lz);
      ctx.fillStyle = '#0e7490';
      ctx.beginPath();
      ctx.ellipse(p.x, p.y, Math.max(2, rx * scale), Math.max(2, rz * scale), 0, 0, Math.PI * 2);
      ctx.fill();
    };
    drawLake(-2945, -265, 76, 44);
    drawLake(2945, -255, 62, 38);
    drawLake(-148, -1840, 56, 38);

    // Mountain peak triangles
    for (const [mx, mz, mr] of MOUNTAINS) {
      const p = toPx(mx, mz);
      const sz = Math.max(worldMode ? 3.5 : 8, mr * scale * 0.55);
      if (p.x < -sz || p.x > w + sz || p.y < -sz || p.y > h + sz) continue;
      ctx.fillStyle = '#475569';
      ctx.beginPath();
      ctx.moveTo(p.x, p.y - sz);
      ctx.lineTo(p.x - sz, p.y + sz * 0.7);
      ctx.lineTo(p.x + sz, p.y + sz * 0.7);
      ctx.closePath();
      ctx.fill();
      ctx.fillStyle = '#cbd5e1';
      ctx.beginPath();
      ctx.moveTo(p.x, p.y - sz);
      ctx.lineTo(p.x - sz * 0.35, p.y - sz * 0.3);
      ctx.lineTo(p.x + sz * 0.35, p.y - sz * 0.3);
      ctx.closePath();
      ctx.fill();
    }

    // Trans-Nusantara 10km Highway Network
    const drawHLine = (x0: number, x1: number, z: number, widthM: number, col: string) => {
      const a = toPx(x0, z);
      const b = toPx(x1, z);
      const pxW = Math.max(1.2, widthM * scale);
      ctx.fillStyle = col;
      ctx.fillRect(a.x, a.y - pxW * 0.5, b.x - a.x, pxW);
    };
    const drawVLine = (x: number, z0: number, z1: number, widthM: number, col: string) => {
      const a = toPx(x, z0);
      const b = toPx(x, z1);
      const pxW = Math.max(1.2, widthM * scale);
      ctx.fillStyle = col;
      ctx.fillRect(a.x - pxW * 0.5, a.y, pxW, b.y - a.y);
    };

    drawHLine(-4900, 4900, 0, 22, '#334155');
    drawVLine(0, -4900, 4900, 22, '#334155');
    drawHLine(-4200, 4200, -1400, 18, '#263244');
    drawHLine(-4200, 4200, 1400, 18, '#263244');
    drawHLine(-4200, 4200, -4200, 18, '#263244');
    drawHLine(-4200, 4200, 4200, 18, '#263244');
    drawVLine(-4200, -4200, 4200, 18, '#263244');
    drawVLine(4200, -4200, 4200, 18, '#263244');
    drawVLine(-2800, -4200, 4200, 18, '#2b3a4a');
    drawVLine(2800, -4200, 4200, 18, '#2b3a4a');

    if (!worldMode) {
      for (const rz of [-86, 86, -195, 195, -300, 300]) drawHLine(-310, 310, rz, 14, '#1e293b');
      for (const rx of [-98, 98, -195, 195, -300, 300]) drawVLine(rx, -310, 310, 14, '#1e293b');
      for (const tx of [-2800, 2800]) {
        drawHLine(tx - 130, tx + 130, -84, 14, '#1e293b');
        drawHLine(tx - 130, tx + 130, 84, 14, '#1e293b');
        drawVLine(tx - 122, -92, 92, 14, '#1e293b');
        drawVLine(tx + 122, -92, 92, 14, '#1e293b');
      }

      for (const b of LANDMARKS) {
        const p = toPx(b.x, b.z);
        if (p.x < -28 || p.x > w + 28 || p.y < -28 || p.y > h + 28) continue;
        ctx.fillStyle = b.col;
        ctx.globalAlpha = 0.85;
        ctx.fillRect(p.x - (b.bw * 0.5) * scale, p.y - (b.bd * 0.5) * scale, b.bw * scale, b.bd * scale);
        ctx.globalAlpha = 1;
        ctx.fillStyle = '#f8fafc';
        ctx.font = 'bold 8px system-ui, sans-serif';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillText(b.lbl, p.x, p.y);
      }
    } else {
      for (const t of TOWNS) {
        const p = toPx(t.x, t.z);
        ctx.fillStyle = t.accent;
        ctx.beginPath();
        ctx.arc(p.x, p.y, 4.2, 0, Math.PI * 2);
        ctx.fill();
        ctx.fillStyle = '#f8fafc';
        ctx.font = 'bold 8px system-ui, sans-serif';
        ctx.textAlign = 'center';
        ctx.fillText(t.name, p.x, p.y - 8);
      }
      ctx.fillStyle = 'rgba(255,255,255,0.72)';
      ctx.font = 'bold 8px monospace';
      ctx.textAlign = 'left';
      ctx.fillText('10x10 KM', 5, 11);
    }

    for (const e of entities) {
      if (e.kind === 'self') continue;
      const p = toPx(e.x, e.z);
      if (p.x < -6 || p.x > w + 6 || p.y < -6 || p.y > h + 6) continue;
      ctx.beginPath();
      if (e.kind === 'player') {
        ctx.fillStyle = '#38bdf8';
        ctx.arc(p.x, p.y, worldMode ? 2.5 : 3.6, 0, Math.PI * 2);
      } else if (e.kind === 'police_veh') {
        ctx.fillStyle = '#60a5fa';
        ctx.rect(p.x - 2.5, p.y - 2.5, 5, 5);
      } else if (e.kind === 'ambulance') {
        ctx.fillStyle = '#2dd4bf';
        ctx.rect(p.x - 2.5, p.y - 2.5, 5, 5);
      } else {
        ctx.fillStyle = '#ef4444';
        ctx.rect(p.x - 2.5, p.y - 2.5, 5, 5);
      }
      ctx.fill();
    }

    const selfPx = toPx(playerX, playerZ);
    ctx.save();
    ctx.translate(selfPx.x, selfPx.y);
    ctx.rotate(-playerYaw + Math.PI);
    ctx.fillStyle = '#f8fafc';
    ctx.beginPath();
    ctx.moveTo(0, worldMode ? -5 : -6.5);
    ctx.lineTo(worldMode ? 4 : 5, worldMode ? 4 : 5.5);
    ctx.lineTo(0, worldMode ? 2 : 3);
    ctx.lineTo(worldMode ? -4 : -5, worldMode ? 4 : 5.5);
    ctx.closePath();
    ctx.fill();
    ctx.restore();

    ctx.strokeStyle = 'rgba(255,255,255,0.22)';
    ctx.lineWidth = 2;
    ctx.strokeRect(1, 1, w - 2, h - 2);
  }, [entities, playerX, playerZ, playerYaw, worldMode]);

  return (
    <button
      type="button"
      onClick={() => setWorldMode((prev) => !prev)}
      title={worldMode ? 'Klik untuk Radar Lokal' : 'Klik untuk Peta Dunia 10×10 km'}
      className="pointer-events-auto block overflow-hidden rounded-sm border border-neutral-700/80 shadow-lg focus:outline-none focus:ring-1 focus:ring-amber-400"
    >
      <canvas
        ref={ref}
        width={176}
        height={132}
        className="block h-[84px] w-[112px] sm:h-[132px] sm:w-[176px]"
      />
    </button>
  );
}
