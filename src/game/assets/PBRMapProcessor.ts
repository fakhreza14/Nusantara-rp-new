import * as THREE from 'three';

export interface ProcessedPBRMaps {
  id: string;
  label: string;
  sourceUrl: string;
  size: number;
  map: THREE.CanvasTexture;
  normalMap: THREE.CanvasTexture;
  roughnessMap: THREE.CanvasTexture;
  metalnessMap: THREE.CanvasTexture;
  aoMap: THREE.CanvasTexture;
  displacementMap: THREE.CanvasTexture;
  previews: {
    albedo: string;
    normal: string;
    roughness: string;
    metalness: string;
    ao: string;
    height: string;
  };
  seamScore: number; // 0 = seamless, higher = stronger edge delta
}

export interface PBRProcessConfig {
  id: string;
  label: string;
  sourceUrl: string;
  size: number;
  anisotropy: number;
  normalStrength: number;
  minRoughness: number;
  maxRoughness: number;
  metalnessBase: number;
  aoStrength: number;
  invertHeight?: boolean;
  seamlessCrossfade?: boolean;
}

function makeCanvas(size: number): [HTMLCanvasElement, CanvasRenderingContext2D] {
  const c = document.createElement('canvas');
  c.width = size;
  c.height = size;
  const ctx = c.getContext('2d', { willReadFrequently: true })!;
  return [c, ctx];
}

function configureCanvasTexture(
  canvas: HTMLCanvasElement,
  isSRGB: boolean,
  anisotropy: number,
): THREE.CanvasTexture {
  const tex = new THREE.CanvasTexture(canvas);
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.anisotropy = anisotropy;
  tex.generateMipmaps = true;
  tex.minFilter = THREE.LinearMipmapLinearFilter;
  tex.magFilter = THREE.LinearFilter;
  tex.colorSpace = isSRGB ? THREE.SRGBColorSpace : THREE.NoColorSpace;
  tex.needsUpdate = true;
  return tex;
}

/**
 * Generates a small base64 thumbnail preview for the in-game QC PBR Channel Inspector
 * without impacting runtime VRAM.
 */
function makePreviewThumb(src: HTMLCanvasElement, thumbSize = 128): string {
  const [tc, tctx] = makeCanvas(thumbSize);
  tctx.drawImage(src, 0, 0, thumbSize, thumbSize);
  return tc.toDataURL('image/jpeg', 0.82);
}

/** Computes horizontal + vertical edge seam continuity score (0 = perfect wrap). */
function computeSeamScore(img: ImageData, size: number): number {
  let diffSum = 0;
  let count = 0;
  const d = img.data;
  for (let y = 0; y < size; y++) {
    const l = (y * size) * 4;
    const r = (y * size + (size - 1)) * 4;
    diffSum += Math.abs(d[l] - d[r]) + Math.abs(d[l + 1] - d[r + 1]) + Math.abs(d[l + 2] - d[r + 2]);
    count += 3;
  }
  for (let x = 0; x < size; x++) {
    const t = x * 4;
    const b = ((size - 1) * size + x) * 4;
    diffSum += Math.abs(d[t] - d[b]) + Math.abs(d[t + 1] - d[b + 1]) + Math.abs(d[t + 2] - d[b + 2]);
    count += 3;
  }
  return Math.round((diffSum / Math.max(1, count)) * 10) / 10;
}

/**
 * Variance-preserving half-shift cosine crossfade to guarantee seamless tiling edges
 * even when source imagery has subtle lighting gradients.
 */
function makeSeamless(src: ImageData, size: number): ImageData {
  const out = new ImageData(size, size);
  const s = src.data;
  const d = out.data;
  const half = size >> 1;

  for (let y = 0; y < size; y++) {
    const wy = 0.5 - 0.5 * Math.cos((y / size) * Math.PI * 2); // 0 at edge, 1 at center
    const sy = (y + half) % size;
    for (let x = 0; x < size; x++) {
      const wx = 0.5 - 0.5 * Math.cos((x / size) * Math.PI * 2);
      const w = Math.max(0, Math.min(1, wx * wy * 1.35));
      const sx = (x + half) % size;

      const iA = (y * size + x) * 4;
      const iB = (sy * size + sx) * 4;

      d[iA] = Math.round(s[iA] * w + s[iB] * (1 - w));
      d[iA + 1] = Math.round(s[iA + 1] * w + s[iB + 1] * (1 - w));
      d[iA + 2] = Math.round(s[iA + 2] * w + s[iB + 2] * (1 - w));
      d[iA + 3] = 255;
    }
  }
  return out;
}

/**
 * Loads a real photographic/AI-generated source texture and derives all 6 separate
 * physically calibrated PBR maps (Albedo, Normal, Roughness, Metalness, AO, Height/Displacement).
 */
export async function processImageToPBR(cfg: PBRProcessConfig): Promise<ProcessedPBRMaps> {
  const img = await new Promise<HTMLImageElement>((resolve, reject) => {
    const el = new Image();
    el.crossOrigin = 'anonymous';
    el.onload = () => resolve(el);
    el.onerror = (e) => reject(e);
    el.src = cfg.sourceUrl;
  });

  const size = cfg.size;
  const [albedoC, albedoCtx] = makeCanvas(size);
  albedoCtx.drawImage(img, 0, 0, size, size);
  let albedoImg = albedoCtx.getImageData(0, 0, size, size);

  if (cfg.seamlessCrossfade) {
    albedoImg = makeSeamless(albedoImg, size);
    albedoCtx.putImageData(albedoImg, 0, 0);
  }

  const seamScore = computeSeamScore(albedoImg, size);

  // Extract normalized luminance heightfield + subtle shadow-flattening for Albedo
  const pxCount = size * size;
  const height = new Float32Array(pxCount);
  let minLum = 1.0;
  let maxLum = 0.0;
  let meanLum = 0.0;
  const ad = albedoImg.data;

  for (let i = 0; i < pxCount; i++) {
    const o = i * 4;
    const lum = (0.2126 * ad[o] + 0.7152 * ad[o + 1] + 0.0722 * ad[o + 2]) / 255;
    height[i] = cfg.invertHeight ? 1 - lum : lum;
    if (lum < minLum) minLum = lum;
    if (lum > maxLum) maxLum = lum;
    meanLum += lum;
  }
  meanLum /= pxCount;
  const span = Math.max(0.08, maxLum - minLum);

  // De-light slightly so extreme baked darks don't kill PBR bounce
  for (let i = 0; i < pxCount; i++) {
    const o = i * 4;
    const curLum = (0.2126 * ad[o] + 0.7152 * ad[o + 1] + 0.0722 * ad[o + 2]) / 255;
    const flatten = THREE.MathUtils.lerp(curLum, meanLum, 0.14);
    const ratio = curLum > 0.01 ? flatten / curLum : 1.0;
    ad[o] = Math.max(0, Math.min(255, Math.round(ad[o] * ratio)));
    ad[o + 1] = Math.max(0, Math.min(255, Math.round(ad[o + 1] * ratio)));
    ad[o + 2] = Math.max(0, Math.min(255, Math.round(ad[o + 2] * ratio)));
    height[i] = Math.max(0, Math.min(1, (height[i] - minLum) / span));
  }
  albedoCtx.putImageData(albedoImg, 0, 0);

  // 2. Normal Map (OpenGL Tangent-Space Sobel Filter)
  const [normC, normCtx] = makeCanvas(size);
  const normImg = normCtx.createImageData(size, size);
  const nd = normImg.data;
  const str = cfg.normalStrength;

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

      const dx = (tr + 2 * r + br - (tl + 2 * l + bl)) * str;
      const dy = (bl + 2 * b + br - (tl + 2 * t + tr)) * str;
      let nx = -dx;
      let ny = -dy;
      let nz = 1.0;
      const invLen = 1.0 / Math.hypot(nx, ny, nz);
      nx *= invLen;
      ny *= invLen;
      nz *= invLen;

      const o = (y * size + x) * 4;
      nd[o] = Math.round((nx * 0.5 + 0.5) * 255);
      nd[o + 1] = Math.round((ny * 0.5 + 0.5) * 255);
      nd[o + 2] = Math.round((nz * 0.5 + 0.5) * 255);
      nd[o + 3] = 255;
    }
  }
  normCtx.putImageData(normImg, 0, 0);

  // 3. Roughness Map, 4. Metalness Map, 5. AO Map, 6. Height/Displacement Map
  const [roughC, roughCtx] = makeCanvas(size);
  const [metalC, metalCtx] = makeCanvas(size);
  const [aoC, aoCtx] = makeCanvas(size);
  const [heightC, heightCtx] = makeCanvas(size);

  const roughImg = roughCtx.createImageData(size, size);
  const metalImg = metalCtx.createImageData(size, size);
  const aoImg = aoCtx.createImageData(size, size);
  const heightImg = heightCtx.createImageData(size, size);

  const rd = roughImg.data;
  const md = metalImg.data;
  const aod = aoImg.data;
  const hd = heightImg.data;

  for (let y = 0; y < size; y++) {
    const ym4 = (y - 4 + size) % size;
    const yp4 = (y + 4) % size;
    for (let x = 0; x < size; x++) {
      const xm4 = (x - 4 + size) % size;
      const xp4 = (x + 4) % size;
      const i = y * size + x;
      const h = height[i];
      const o = i * 4;

      // Multi-radius cavity occlusion comparing center height against neighborhood
      const avgNear =
        (height[ym4 * size + x] +
          height[yp4 * size + x] +
          height[y * size + xm4] +
          height[y * size + xp4]) *
        0.25;
      const cavity = Math.max(0, avgNear - h);
      const aoVal = Math.max(0.28, Math.min(1.0, 1.0 - cavity * cfg.aoStrength * 2.2 - (1 - h) * cfg.aoStrength * 0.25));
      const aoByte = Math.round(aoVal * 255);

      // Crevices/pores stay rougher (matte); raised stone/leather/wood faces catch sharper specular
      const roughVal = THREE.MathUtils.lerp(cfg.maxRoughness, cfg.minRoughness, Math.pow(h, 0.85));
      const roughByte = Math.round(Math.max(0.04, Math.min(1.0, roughVal)) * 255);

      // Slight metallic sparkle mask only on high points when base metalness > 0
      const metalByte = Math.round(Math.max(0, Math.min(1, cfg.metalnessBase * (0.75 + h * 0.5))) * 255);
      const hByte = Math.round(h * 255);

      rd[o] = rd[o + 1] = rd[o + 2] = roughByte;
      rd[o + 3] = 255;

      md[o] = md[o + 1] = md[o + 2] = metalByte;
      md[o + 3] = 255;

      aod[o] = aod[o + 1] = aod[o + 2] = aoByte;
      aod[o + 3] = 255;

      hd[o] = hd[o + 1] = hd[o + 2] = hByte;
      hd[o + 3] = 255;
    }
  }

  roughCtx.putImageData(roughImg, 0, 0);
  metalCtx.putImageData(metalImg, 0, 0);
  aoCtx.putImageData(aoImg, 0, 0);
  heightCtx.putImageData(heightImg, 0, 0);

  return {
    id: cfg.id,
    label: cfg.label,
    sourceUrl: cfg.sourceUrl,
    size,
    map: configureCanvasTexture(albedoC, true, cfg.anisotropy),
    normalMap: configureCanvasTexture(normC, false, cfg.anisotropy),
    roughnessMap: configureCanvasTexture(roughC, false, cfg.anisotropy),
    metalnessMap: configureCanvasTexture(metalC, false, cfg.anisotropy),
    aoMap: configureCanvasTexture(aoC, false, cfg.anisotropy),
    displacementMap: configureCanvasTexture(heightC, false, cfg.anisotropy),
    previews: {
      albedo: makePreviewThumb(albedoC),
      normal: makePreviewThumb(normC),
      roughness: makePreviewThumb(roughC),
      metalness: makePreviewThumb(metalC),
      ao: makePreviewThumb(aoC),
      height: makePreviewThumb(heightC),
    },
    seamScore,
  };
}
