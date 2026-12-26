import * as THREE from 'three';
import { processImageToPBR, type ProcessedPBRMaps } from './PBRMapProcessor.ts';

export interface PBRMapSet {
  map: THREE.CanvasTexture;
  normalMap: THREE.CanvasTexture;
  roughnessMap: THREE.CanvasTexture;
  metalnessMap?: THREE.CanvasTexture;
  aoMap?: THREE.CanvasTexture;
  displacementMap?: THREE.CanvasTexture;
  emissiveMap?: THREE.CanvasTexture;
  alphaMap?: THREE.CanvasTexture;
}

export interface PhotorealisticSourceCatalog {
  id: string;
  label: string;
  url: string;
  normalStrength: number;
  minRoughness: number;
  maxRoughness: number;
  metalnessBase: number;
  aoStrength: number;
  seamlessCrossfade?: boolean;
}

/** Exact AI-generated photographic source scans saved in /src/assets/images/. */
export const PBR_SOURCE_CATALOG: PhotorealisticSourceCatalog[] = [
  {
    id: 'asphalt',
    label: 'Aspal Jalan Raya Tropis',
    url: '/src/assets/images/tex_asphalt_road_1797640247163.jpg',
    normalStrength: 3.4,
    minRoughness: 0.56,
    maxRoughness: 0.94,
    metalnessBase: 0.04,
    aoStrength: 0.72,
    seamlessCrossfade: true,
  },
  {
    id: 'concrete',
    label: 'Panel Beton Precast (RS Nusantara)',
    url: '/src/assets/images/tex_concrete_panel_1797640247492.jpg',
    normalStrength: 2.8,
    minRoughness: 0.62,
    maxRoughness: 0.92,
    metalnessBase: 0.04,
    aoStrength: 0.85,
    seamlessCrossfade: false,
  },
  {
    id: 'sidewalk',
    label: 'Paving Granit Trotoar',
    url: '/src/assets/images/tex_granite_paver_1797640248490.jpg',
    normalStrength: 3.8,
    minRoughness: 0.54,
    maxRoughness: 0.95,
    metalnessBase: 0.06,
    aoStrength: 0.92,
    seamlessCrossfade: false,
  },
  {
    id: 'travertine',
    label: 'Batu Travertine (Bank Nusantara)',
    url: '/src/assets/images/tex_travertine_stone_1797640248550.jpg',
    normalStrength: 2.5,
    minRoughness: 0.44,
    maxRoughness: 0.88,
    metalnessBase: 0.05,
    aoStrength: 0.78,
    seamlessCrossfade: false,
  },
  {
    id: 'teak',
    label: 'Kisi Kayu Jati Nusantara',
    url: '/src/assets/images/tex_teak_slats_1797640249317.jpg',
    normalStrength: 3.6,
    minRoughness: 0.36,
    maxRoughness: 0.92,
    metalnessBase: 0.04,
    aoStrength: 0.95,
    seamlessCrossfade: false,
  },
  {
    id: 'leather',
    label: 'Kulit Nappa Perforated (Interior GT-R)',
    url: '/src/assets/images/tex_perforated_leather_1797640249350.jpg',
    normalStrength: 3.2,
    minRoughness: 0.32,
    maxRoughness: 0.86,
    metalnessBase: 0.05,
    aoStrength: 0.88,
    seamlessCrossfade: false,
  },
];

function hash2(ix: number, iy: number, period: number, seed: number): number {
  const x = ((ix % period) + period) % period;
  const y = ((iy % period) + period) % period;
  let n = x * 374761393 + y * 668265263 + seed * 1442695041;
  n = (n ^ (n >>> 13)) * 1274126177;
  return ((n ^ (n >>> 16)) >>> 0) / 4294967295;
}

function tileableNoise(u: number, v: number, period: number, seed: number): number {
  const x = u * period;
  const y = v * period;
  const ix = Math.floor(x);
  const iy = Math.floor(y);
  const fx = x - ix;
  const fy = y - iy;
  const sx = fx * fx * (3 - 2 * fx);
  const sy = fy * fy * (3 - 2 * fy);
  const a = hash2(ix, iy, period, seed);
  const b = hash2(ix + 1, iy, period, seed);
  const c = hash2(ix, iy + 1, period, seed);
  const d = hash2(ix + 1, iy + 1, period, seed);
  return a + (b - a) * sx + (c - a) * sy + (a - b - c + d) * sx * sy;
}

function tileableFbm(
  u: number,
  v: number,
  basePeriod: number,
  octaves: number,
  seed: number,
): number {
  let sum = 0;
  let amp = 0.5;
  let norm = 0;
  let period = basePeriod;
  for (let i = 0; i < octaves; i++) {
    sum += tileableNoise(u, v, period, seed + i * 31) * amp;
    norm += amp;
    amp *= 0.5;
    period *= 2;
  }
  return sum / norm;
}

function heightToNormalData(
  height: Float32Array,
  size: number,
  strength: number,
): Uint8ClampedArray<ArrayBuffer> {
  const out = new Uint8ClampedArray(new ArrayBuffer(size * size * 4));
  for (let y = 0; y < size; y++) {
    const ym = (y - 1 + size) % size;
    const yp = (y + 1) % size;
    for (let x = 0; x < size; x++) {
      const xm = (x - 1 + size) % size;
      const xp = (x + 1) % size;
      const tl = height[ym * size + xm];
      const t = height[ym * size + x];
      const tr = height[ym * size + xp];
      const l = height[y * size + xm];
      const r = height[y * size + xp];
      const bl = height[yp * size + xm];
      const b = height[yp * size + x];
      const br = height[yp * size + xp];

      const dx = (tr + 2 * r + br - (tl + 2 * l + bl)) * strength;
      const dy = (bl + 2 * b + br - (tl + 2 * t + tr)) * strength;
      let nx = -dx;
      let ny = -dy;
      let nz = 1.0;
      const invLen = 1.0 / Math.hypot(nx, ny, nz);
      nx *= invLen;
      ny *= invLen;
      nz *= invLen;

      const idx = (y * size + x) * 4;
      out[idx] = Math.round((nx * 0.5 + 0.5) * 255);
      out[idx + 1] = Math.round((ny * 0.5 + 0.5) * 255);
      out[idx + 2] = Math.round((nz * 0.5 + 0.5) * 255);
      out[idx + 3] = 255;
    }
  }
  return out;
}

function makeCanvas(size: number): [HTMLCanvasElement, CanvasRenderingContext2D] {
  const c = document.createElement('canvas');
  c.width = size;
  c.height = size;
  const ctx = c.getContext('2d')!;
  return [c, ctx];
}

function configureTexture(
  canvas: HTMLCanvasElement,
  isColor: boolean,
  anisotropy: number,
  repeatX = 1,
  repeatY = 1,
): THREE.CanvasTexture {
  const tex = new THREE.CanvasTexture(canvas);
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(repeatX, repeatY);
  tex.anisotropy = anisotropy;
  tex.generateMipmaps = true;
  tex.minFilter = THREE.LinearMipmapLinearFilter;
  tex.magFilter = THREE.LinearFilter;
  tex.colorSpace = isColor ? THREE.SRGBColorSpace : THREE.NoColorSpace;
  tex.needsUpdate = true;
  return tex;
}

function buildPBRFromGenerator(
  size: number,
  anisotropy: number,
  normalStrength: number,
  sampler: (
    u: number,
    v: number,
    x: number,
    y: number,
  ) => { r: number; g: number; b: number; h: number; rough: number; ao?: number; metal?: number },
): PBRMapSet {
  const [albedoC, albedoCtx] = makeCanvas(size);
  const [normC, normCtx] = makeCanvas(size);
  const [roughC, roughCtx] = makeCanvas(size);
  const [aoC, aoCtx] = makeCanvas(size);
  const [metalC, metalCtx] = makeCanvas(size);

  const albedoImg = albedoCtx.createImageData(size, size);
  const roughImg = roughCtx.createImageData(size, size);
  const aoImg = aoCtx.createImageData(size, size);
  const metalImg = metalCtx.createImageData(size, size);
  const height = new Float32Array(size * size);

  for (let y = 0; y < size; y++) {
    const v = y / size;
    for (let x = 0; x < size; x++) {
      const u = x / size;
      const p = sampler(u, v, x, y);
      const i = y * size + x;
      const o = i * 4;
      albedoImg.data[o] = Math.max(0, Math.min(255, Math.round(p.r)));
      albedoImg.data[o + 1] = Math.max(0, Math.min(255, Math.round(p.g)));
      albedoImg.data[o + 2] = Math.max(0, Math.min(255, Math.round(p.b)));
      albedoImg.data[o + 3] = 255;

      const rv = Math.max(0, Math.min(255, Math.round(p.rough * 255)));
      roughImg.data[o] = roughImg.data[o + 1] = roughImg.data[o + 2] = rv;
      roughImg.data[o + 3] = 255;

      const av = Math.max(0, Math.min(255, Math.round((p.ao ?? 1) * 255)));
      aoImg.data[o] = aoImg.data[o + 1] = aoImg.data[o + 2] = av;
      aoImg.data[o + 3] = 255;

      const mv = Math.max(0, Math.min(255, Math.round((p.metal ?? 0) * 255)));
      metalImg.data[o] = metalImg.data[o + 1] = metalImg.data[o + 2] = mv;
      metalImg.data[o + 3] = 255;

      height[i] = p.h;
    }
  }

  albedoCtx.putImageData(albedoImg, 0, 0);
  roughCtx.putImageData(roughImg, 0, 0);
  aoCtx.putImageData(aoImg, 0, 0);
  metalCtx.putImageData(metalImg, 0, 0);

  const normData = heightToNormalData(height, size, normalStrength);
  normCtx.putImageData(new ImageData(normData, size, size), 0, 0);

  return {
    map: configureTexture(albedoC, true, anisotropy),
    normalMap: configureTexture(normC, false, anisotropy),
    roughnessMap: configureTexture(roughC, false, anisotropy),
    aoMap: configureTexture(aoC, false, anisotropy),
    metalnessMap: configureTexture(metalC, false, anisotropy),
  };
}

/**
 * Dual-stage PBR Texture Factory:
 * - Instant procedural PBR baselines so first frame renders with zero flicker
 * - Asynchronous upgrade of 6 primary materials using real generated photographic scans
 *   processed into 6 separate PBR maps (Albedo, Normal, Roughness, Metalness, AO, Height).
 */
export class PBRTextureFactory {
  private cache = new Map<string, PBRMapSet>();
  private processedMaps = new Map<string, ProcessedPBRMaps>();
  private boundMaterials = new Map<string, THREE.MeshStandardMaterial[]>();
  private anisotropy: number;
  private texSize: number;
  private photoSize: number;

  constructor(maxAnisotropy: number, isSoftwareGl: boolean) {
    this.anisotropy = isSoftwareGl ? Math.min(4, maxAnisotropy) : Math.min(16, maxAnisotropy);
    this.texSize = isSoftwareGl ? 256 : 512;
    this.photoSize = isSoftwareGl ? 256 : 512;
  }

  /** Registers a material to automatically receive the real 6-channel photographic PBR maps once processed. */
  bindPhotoMaterial(slotId: string, mat: THREE.MeshStandardMaterial): void {
    const list = this.boundMaterials.get(slotId) || [];
    list.push(mat);
    this.boundMaterials.set(slotId, list);
    const existing = this.processedMaps.get(slotId);
    if (existing) this.applyProcessedToMaterial(mat, existing);
  }

  private applyProcessedToMaterial(mat: THREE.MeshStandardMaterial, p: ProcessedPBRMaps): void {
    mat.map = p.map;
    mat.normalMap = p.normalMap;
    mat.roughnessMap = p.roughnessMap;
    mat.metalnessMap = p.metalnessMap;
    mat.aoMap = p.aoMap;
    mat.roughness = 1.0;
    mat.metalness = 1.0;
    mat.needsUpdate = true;
  }

  /** Processes all 6 photographic source scans into full 6-channel PBR maps and hot-swaps live materials. */
  async loadPhotorealisticMaps(
    onReady?: (all: ProcessedPBRMaps[]) => void,
  ): Promise<ProcessedPBRMaps[]> {
    const results: ProcessedPBRMaps[] = [];
    await Promise.all(
      PBR_SOURCE_CATALOG.map(async (src) => {
        try {
          const processed = await processImageToPBR({
            id: src.id,
            label: src.label,
            sourceUrl: src.url,
            size: this.photoSize,
            anisotropy: this.anisotropy,
            normalStrength: src.normalStrength,
            minRoughness: src.minRoughness,
            maxRoughness: src.maxRoughness,
            metalnessBase: src.metalnessBase,
            aoStrength: src.aoStrength,
            seamlessCrossfade: src.seamlessCrossfade,
          });
          this.processedMaps.set(src.id, processed);
          results.push(processed);

          const mats = this.boundMaterials.get(src.id);
          if (mats) {
            mats.forEach((m) => this.applyProcessedToMaterial(m, processed));
          }
        } catch (err) {
          console.warn(`Failed to process photo PBR map for ${src.id}:`, err);
        }
      }),
    );
    results.sort((a, b) => a.id.localeCompare(b.id));
    onReady?.(results);
    return results;
  }

  getProcessedMaps(): ProcessedPBRMaps[] {
    return Array.from(this.processedMaps.values());
  }

  getEstimatedVRAMMB(): number {
    // Each processed 6-channel map at photoSize^2 RGBA + mipmaps (~1.33x)
    const perMapBytes = this.photoSize * this.photoSize * 4 * 1.33;
    const totalBytes =
      this.processedMaps.size * 6 * perMapBytes +
      this.cache.size * 4 * (this.texSize * this.texSize * 4 * 1.33);
    return Math.round((totalBytes / (1024 * 1024)) * 10) / 10;
  }

  getAsphalt(): PBRMapSet {
    const key = 'asphalt';
    if (this.cache.has(key)) return this.cache.get(key)!;
    const set = buildPBRFromGenerator(this.texSize, this.anisotropy, 3.8, (u, v) => {
      const macro = tileableFbm(u, v, 4, 4, 11);
      const grain = tileableFbm(u, v, 32, 3, 29);
      const specStone = hash2(Math.floor(u * 256), Math.floor(v * 256), 256, 73);
      const base = 42 + grain * 26 + macro * 14 + (specStone > 0.94 ? 22 : 0);
      return {
        r: base,
        g: base * 1.01,
        b: base * 1.05,
        h: grain * 0.8 + (specStone > 0.9 ? 0.2 : 0),
        rough: Math.max(0.46, 0.9 - macro * 0.14),
        ao: 0.85 + grain * 0.15,
      };
    });
    this.cache.set(key, set);
    return set;
  }

  getSidewalk(): PBRMapSet {
    const key = 'sidewalk';
    if (this.cache.has(key)) return this.cache.get(key)!;
    const set = buildPBRFromGenerator(this.texSize, this.anisotropy, 3.2, (u, v) => {
      const tiles = 8;
      const fx = (u * tiles) % 1;
      const fy = (v * tiles) % 1;
      const grout = fx < 0.045 || fy < 0.045;
      const fine = tileableFbm(u, v, 24, 3, 55);
      const tone = grout ? 74 : 150 + fine * 20;
      return { r: tone, g: tone, b: tone * 0.97, h: grout ? 0.2 : 0.78, rough: grout ? 0.95 : 0.72, ao: grout ? 0.55 : 0.94 };
    });
    this.cache.set(key, set);
    return set;
  }

  getConcrete(tintHex = 0xd6d3cc): PBRMapSet {
    const key = `concrete_${tintHex.toString(16)}`;
    if (this.cache.has(key)) return this.cache.get(key)!;
    const tc = new THREE.Color(tintHex);
    const set = buildPBRFromGenerator(this.texSize, this.anisotropy, 2.4, (u, v) => {
      const px = (u * 2) % 1;
      const py = (v * 4) % 1;
      const seam = px < 0.015 || py < 0.02;
      const grain = tileableFbm(u, v, 20, 3, 83);
      const lum = (seam ? 0.55 : 0.82 + grain * 0.14);
      return { r: tc.r * 255 * lum, g: tc.g * 255 * lum, b: tc.b * 255 * lum, h: seam ? 0.2 : 0.75, rough: seam ? 0.95 : 0.74, ao: seam ? 0.5 : 0.94 };
    });
    this.cache.set(key, set);
    return set;
  }

  getMarbleLobby(): PBRMapSet {
    const key = 'marble_lobby';
    if (this.cache.has(key)) return this.cache.get(key)!;
    const set = buildPBRFromGenerator(this.texSize, this.anisotropy, 1.3, (u, v) => {
      const fx = (u * 4) % 1;
      const fy = (v * 4) % 1;
      const seam = fx < 0.012 || fy < 0.012;
      const warp = tileableFbm(u, v, 4, 4, 101);
      const vein = Math.pow(Math.abs(Math.sin((u * 4 + v * 3 + warp * 2.2) * Math.PI)), 10);
      const base = 216 - vein * 42 - (seam ? 85 : 0);
      return { r: base * 1.01, g: base * 0.99, b: base * 0.94, h: seam ? 0.2 : 0.85, rough: seam ? 0.85 : 0.18 + vein * 0.1, ao: seam ? 0.58 : 0.98 };
    });
    this.cache.set(key, set);
    return set;
  }

  getWoodSlat(): PBRMapSet {
    const key = 'wood_slat';
    if (this.cache.has(key)) return this.cache.get(key)!;
    const set = buildPBRFromGenerator(this.texSize, this.anisotropy, 3.0, (u, v) => {
      const fx = (u * 12) % 1;
      const gap = fx < 0.14;
      const grain = tileableFbm(u * 2.5, v * 0.35, 8, 3, 17);
      return gap
        ? { r: 28, g: 22, b: 18, h: 0.1, rough: 0.94, ao: 0.35 }
        : { r: 138 * (0.82 + grain * 0.22), g: 92 * (0.82 + grain * 0.22), b: 56 * (0.82 + grain * 0.22), h: 0.85, rough: 0.48, ao: 0.95 };
    });
    this.cache.set(key, set);
    return set;
  }

  getLeatherFallback(): PBRMapSet {
    const key = 'leather';
    if (this.cache.has(key)) return this.cache.get(key)!;
    const set = buildPBRFromGenerator(256, this.anisotropy, 3.0, (u, v) => {
      const gx = (u * 8) % 1;
      const gy = (v * 8) % 1;
      const stitch = gx < 0.04 || gy < 0.04;
      const grain = tileableFbm(u, v, 36, 2, 503);
      const lum = stitch ? 24 : 38 + grain * 14;
      return { r: lum, g: lum, b: lum + 2, h: stitch ? 0.18 : 0.72 + grain * 0.2, rough: stitch ? 0.88 : 0.48, ao: stitch ? 0.55 : 0.95 };
    });
    this.cache.set(key, set);
    return set;
  }

  /** Realistic multi-tone human skin PBR set with fine pores, melanin undertone variation & roughness. */
  getHumanSkin(): PBRMapSet {
    const key = 'human_skin';
    if (this.cache.has(key)) return this.cache.get(key)!;
    const set = buildPBRFromGenerator(256, this.anisotropy, 1.8, (u, v) => {
      const pore = tileableFbm(u, v, 42, 3, 613);
      const blush = tileableFbm(u, v, 4, 3, 617);
      const micro = hash2(Math.floor(u * 256), Math.floor(v * 256), 256, 619);
      const warmShift = (blush - 0.5) * 18;
      return {
        r: 212 + warmShift + (pore - 0.5) * 10 + (micro - 0.5) * 4,
        g: 162 + warmShift * 0.55 + (pore - 0.5) * 8,
        b: 128 + warmShift * 0.35 + (pore - 0.5) * 6,
        h: 0.55 + pore * 0.35 + (micro - 0.5) * 0.08,
        rough: 0.44 + (1 - pore) * 0.18,
        ao: 0.9 + pore * 0.1,
      };
    });
    this.cache.set(key, set);
    return set;
  }

  getGrass(): PBRMapSet {
    const key = 'grass';
    if (this.cache.has(key)) return this.cache.get(key)!;
    const set = buildPBRFromGenerator(this.texSize, this.anisotropy, 2.8, (u, v) => {
      const patch = tileableFbm(u, v, 5, 4, 211);
      const blade = tileableFbm(u, v, 28, 3, 223);
      const dry = Math.max(0, patch - 0.58) * 2.2;
      return {
        r: 48 + blade * 32 + dry * 48,
        g: 92 + blade * 46 + dry * 12,
        b: 34 + blade * 20,
        h: blade * 0.85 + patch * 0.15,
        rough: 0.84 + (1 - blade) * 0.12,
        ao: 0.65 + blade * 0.35,
      };
    });
    this.cache.set(key, set);
    return set;
  }

  getForestFloor(): PBRMapSet {
    const key = 'forest_floor';
    if (this.cache.has(key)) return this.cache.get(key)!;
    const set = buildPBRFromGenerator(this.texSize, this.anisotropy, 3.2, (u, v) => {
      const moss = tileableFbm(u, v, 4, 4, 311);
      const litter = tileableFbm(u, v, 24, 3, 337);
      const dirt = Math.max(0, 0.56 - moss) * 2.1;
      return {
        r: 36 + litter * 28 + dirt * 46,
        g: 68 + moss * 34 + litter * 18 - dirt * 12,
        b: 28 + litter * 14 + dirt * 8,
        h: litter * 0.72 + moss * 0.28,
        rough: 0.88 + (1 - litter) * 0.1,
        ao: 0.58 + moss * 0.42,
      };
    });
    this.cache.set(key, set);
    return set;
  }

  getDesertSand(): PBRMapSet {
    const key = 'desert_sand';
    if (this.cache.has(key)) return this.cache.get(key)!;
    const set = buildPBRFromGenerator(this.texSize, this.anisotropy, 2.6, (u, v) => {
      const broad = tileableFbm(u, v, 4, 3, 419);
      const ripple = Math.sin((u * 14 + broad * 1.6 + v * 3) * Math.PI * 2) * 0.5 + 0.5;
      const grain = tileableFbm(u, v, 32, 2, 431);
      const h = ripple * 0.58 + broad * 0.24 + grain * 0.18;
      return {
        r: 196 + h * 34 + (grain - 0.5) * 18,
        g: 158 + h * 28 + (grain - 0.5) * 14,
        b: 102 + h * 22 + (grain - 0.5) * 10,
        h,
        rough: 0.86 + (1 - ripple) * 0.1,
        ao: 0.74 + ripple * 0.26,
      };
    });
    this.cache.set(key, set);
    return set;
  }

  getFabric(baseHex: number, weaveScale = 36): PBRMapSet {
    const key = `fabric_${baseHex.toString(16)}_${weaveScale}`;
    if (this.cache.has(key)) return this.cache.get(key)!;
    const c = new THREE.Color(baseHex);
    const set = buildPBRFromGenerator(Math.min(256, this.texSize), this.anisotropy, 2.4, (u, v) => {
      const wx = Math.sin(u * Math.PI * 2 * weaveScale) * 0.5 + 0.5;
      const wy = Math.sin(v * Math.PI * 2 * weaveScale) * 0.5 + 0.5;
      const weave = (wx + wy) * 0.5;
      const fold = tileableFbm(u, v * 0.7, 3, 3, 307);
      const shade = 0.78 + weave * 0.14 + (fold - 0.5) * 0.28;
      return {
        r: c.r * 255 * shade,
        g: c.g * 255 * shade,
        b: c.b * 255 * shade,
        h: fold * 0.65 + weave * 0.35,
        rough: 0.82 - weave * 0.08 + (1 - fold) * 0.08,
        ao: 0.76 + fold * 0.24,
      };
    });
    this.cache.set(key, set);
    return set;
  }

  getTireTread(): PBRMapSet {
    const key = 'tire_tread';
    if (this.cache.has(key)) return this.cache.get(key)!;
    const set = buildPBRFromGenerator(256, this.anisotropy, 4.5, (u, v) => {
      const rib = Math.abs(Math.sin(u * Math.PI * 6));
      const diag = Math.sin((v * 18 + Math.abs(u - 0.5) * 4) * Math.PI * 2);
      const groove = rib < 0.18 || diag < -0.55;
      const fine = tileableFbm(u, v, 24, 2, 401);
      const shade = groove ? 18 : 34 + fine * 10;
      return {
        r: shade,
        g: shade,
        b: shade + 2,
        h: groove ? 0.12 : 0.85 + fine * 0.1,
        rough: groove ? 0.94 : 0.76 + fine * 0.1,
        ao: groove ? 0.42 : 0.96,
      };
    });
    this.cache.set(key, set);
    return set;
  }

  getPalmFrondTexture(): { map: THREE.CanvasTexture; alphaMap: THREE.CanvasTexture } {
    const size = 256;
    const [colorC, ctx] = makeCanvas(size);
    const [alphaC, actx] = makeCanvas(size);
    ctx.clearRect(0, 0, size, size);
    actx.fillStyle = '#000';
    actx.fillRect(0, 0, size, size);

    ctx.strokeStyle = '#3f5f24';
    ctx.lineWidth = 6;
    ctx.beginPath();
    ctx.moveTo(size * 0.5, size);
    ctx.lineTo(size * 0.5, 16);
    ctx.stroke();

    actx.strokeStyle = '#fff';
    actx.lineWidth = 7;
    actx.beginPath();
    actx.moveTo(size * 0.5, size);
    actx.lineTo(size * 0.5, 16);
    actx.stroke();

    const pairs = 15;
    for (let i = 0; i < pairs; i++) {
      const t = i / (pairs - 1);
      const y = size * 0.92 - t * size * 0.8;
      const len = Math.sin(t * Math.PI * 0.88 + 0.18) * (size * 0.44);
      for (const side of [-1, 1]) {
        const tipX = size * 0.5 + side * len;
        const tipY = y - 18 - t * 14;
        const g = ctx.createLinearGradient(size * 0.5, y, tipX, tipY);
        g.addColorStop(0, '#2e5d20');
        g.addColorStop(0.6, '#487e2d');
        g.addColorStop(1, '#689c3b');

        ctx.fillStyle = g;
        ctx.beginPath();
        ctx.moveTo(size * 0.5, y + 3);
        ctx.quadraticCurveTo(size * 0.5 + side * len * 0.5, y - 16, tipX, tipY);
        ctx.quadraticCurveTo(size * 0.5 + side * len * 0.45, y - 2, size * 0.5, y - 4);
        ctx.fill();

        actx.fillStyle = '#fff';
        actx.beginPath();
        actx.moveTo(size * 0.5, y + 3);
        actx.quadraticCurveTo(size * 0.5 + side * len * 0.5, y - 16, tipX, tipY);
        actx.quadraticCurveTo(size * 0.5 + side * len * 0.45, y - 2, size * 0.5, y - 4);
        actx.fill();
      }
    }

    const map = configureTexture(colorC, true, this.anisotropy);
    const alphaMap = configureTexture(alphaC, false, this.anisotropy);
    map.wrapS = map.wrapT = alphaMap.wrapS = alphaMap.wrapT = THREE.ClampToEdgeWrapping;
    return { map, alphaMap };
  }

  getHairCardTexture(): { map: THREE.CanvasTexture; alphaMap: THREE.CanvasTexture } {
    const size = 256;
    const [colorC, ctx] = makeCanvas(size);
    const [alphaC, actx] = makeCanvas(size);
    ctx.fillStyle = '#18120e';
    ctx.fillRect(0, 0, size, size);
    actx.fillStyle = '#000';
    actx.fillRect(0, 0, size, size);

    for (let i = 0; i < 84; i++) {
      const x = (i / 83) * size;
      const sway = Math.sin(i * 1.9) * 10;
      const grad = ctx.createLinearGradient(x, 0, x, size);
      const t = 18 + Math.floor(hash2(i, 3, 64, 91) * 28);
      grad.addColorStop(0, `rgb(${t}, ${t - 4}, ${t - 7})`);
      grad.addColorStop(0.55, `rgb(${t + 26}, ${t + 16}, ${t + 8})`);
      grad.addColorStop(1, `rgb(${t + 8}, ${t + 3}, ${t})`);
      ctx.strokeStyle = grad;
      ctx.lineWidth = 2.6 + hash2(i, 7, 64, 15) * 2.8;
      ctx.beginPath();
      ctx.moveTo(x, 0);
      ctx.bezierCurveTo(x + sway, size * 0.35, x - sway * 0.7, size * 0.7, x + sway * 0.3, size);
      ctx.stroke();

      const alphaVal = 175 + Math.floor(hash2(i, 11, 64, 23) * 80);
      actx.strokeStyle = `rgb(${alphaVal},${alphaVal},${alphaVal})`;
      actx.lineWidth = 3.2;
      actx.beginPath();
      actx.moveTo(x, 0);
      actx.bezierCurveTo(x + sway, size * 0.35, x - sway * 0.7, size * 0.7, x + sway * 0.3, size);
      actx.stroke();
    }

    const fade = actx.createLinearGradient(0, size * 0.72, 0, size);
    fade.addColorStop(0, 'rgba(0,0,0,0)');
    fade.addColorStop(1, 'rgba(0,0,0,1)');
    actx.fillStyle = fade;
    actx.fillRect(0, size * 0.72, size, size * 0.28);

    const map = configureTexture(colorC, true, this.anisotropy);
    const alphaMap = configureTexture(alphaC, false, this.anisotropy);
    map.wrapS = map.wrapT = alphaMap.wrapS = alphaMap.wrapT = THREE.ClampToEdgeWrapping;
    return { map, alphaMap };
  }

  getCurtainWallTexture(tintHex = 0x5c84a6): {
    map: THREE.CanvasTexture;
    roughnessMap: THREE.CanvasTexture;
    emissiveMap: THREE.CanvasTexture;
  } {
    const size = 512;
    const [colorC, ctx] = makeCanvas(size);
    const [roughC, rctx] = makeCanvas(size);
    const [emissiveC, ectx] = makeCanvas(size);

    const tc = new THREE.Color(tintHex);
    rctx.fillStyle = '#0d0d0d';
    rctx.fillRect(0, 0, size, size);
    ectx.fillStyle = '#000000';
    ectx.fillRect(0, 0, size, size);
    ctx.fillStyle = `#${tc.getHexString()}`;
    ctx.fillRect(0, 0, size, size);

    const cols = 4;
    const rows = 4;
    const cw = size / cols;
    const ch = size / rows;
    for (let r = 0; r < rows; r++) {
      for (let c = 0; c < cols; c++) {
        const px = c * cw;
        const py = r * ch;
        const h = hash2(c, r, 16, 409);

        const g = ctx.createLinearGradient(px, py, px, py + ch);
        g.addColorStop(0, `rgba(225,242,255,${0.14 + h * 0.14})`);
        g.addColorStop(0.55, `rgba(18,30,44,${0.32 + (1 - h) * 0.25})`);
        g.addColorStop(1, `rgba(255,220,175,${h > 0.65 ? 0.22 : 0.04})`);
        ctx.fillStyle = g;
        ctx.fillRect(px + 6, py + 6, cw - 12, ch - 12);

        if (h > 0.4) {
          ectx.fillStyle = h > 0.7 ? '#ffdca8' : '#b7d6f2';
          ectx.globalAlpha = 0.22 + (h - 0.38) * 0.65;
          ectx.fillRect(px + 10, py + 12, cw - 20, ch - 24);
          ectx.globalAlpha = 1;
        }

        ctx.fillStyle = '#202630';
        ctx.fillRect(px, py, cw, 8);
        ctx.fillRect(px, py, 8, ch);
        ctx.fillRect(px, py + ch * 0.72, cw, 5);

        rctx.fillStyle = '#737373';
        rctx.fillRect(px, py, cw, 8);
        rctx.fillRect(px, py, 8, ch);
        rctx.fillRect(px, py + ch * 0.72, cw, 5);
      }
    }

    return {
      map: configureTexture(colorC, true, this.anisotropy),
      roughnessMap: configureTexture(roughC, false, this.anisotropy),
      emissiveMap: configureTexture(emissiveC, true, this.anisotropy),
    };
  }

  makeSignTexture(title: string, subtitle: string, bg: string, fg: string, accent: string): THREE.CanvasTexture {
    const [c, ctx] = makeCanvas(512);
    c.height = 160;
    ctx.fillStyle = bg;
    ctx.fillRect(0, 0, 512, 160);
    ctx.fillStyle = accent;
    ctx.fillRect(0, 0, 18, 160);
    ctx.fillRect(0, 148, 512, 12);
    ctx.fillStyle = fg;
    ctx.font = 'bold 46px system-ui, -apple-system, sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText(title, 260, 68);
    ctx.fillStyle = accent;
    ctx.font = '600 22px system-ui, -apple-system, sans-serif';
    ctx.fillText(subtitle, 260, 114);
    const tex = new THREE.CanvasTexture(c);
    tex.colorSpace = THREE.SRGBColorSpace;
    tex.anisotropy = this.anisotropy;
    tex.needsUpdate = true;
    return tex;
  }

  makeLicensePlate(plate: string, bg = '#111827', fg = '#f8fafc'): THREE.CanvasTexture {
    const [c, ctx] = makeCanvas(256);
    c.height = 64;
    ctx.fillStyle = bg;
    ctx.fillRect(0, 0, 256, 64);
    ctx.strokeStyle = fg;
    ctx.lineWidth = 4;
    ctx.strokeRect(4, 4, 248, 56);
    ctx.fillStyle = fg;
    ctx.font = 'bold 30px monospace';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText(plate, 128, 34);
    const tex = new THREE.CanvasTexture(c);
    tex.colorSpace = THREE.SRGBColorSpace;
    tex.anisotropy = this.anisotropy;
    return tex;
  }

  dispose(): void {
    this.cache.forEach((set) => {
      set.map.dispose();
      set.normalMap.dispose();
      set.roughnessMap.dispose();
      set.metalnessMap?.dispose();
      set.aoMap?.dispose();
      set.emissiveMap?.dispose();
      set.alphaMap?.dispose();
    });
    this.processedMaps.forEach((p) => {
      p.map.dispose();
      p.normalMap.dispose();
      p.roughnessMap.dispose();
      p.metalnessMap.dispose();
      p.aoMap.dispose();
      p.displacementMap.dispose();
    });
    this.cache.clear();
    this.processedMaps.clear();
    this.boundMaterials.clear();
  }
}
