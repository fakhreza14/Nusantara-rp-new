import * as THREE from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import type { PBRTextureFactory } from '../assets/PBRTextureFactory.ts';
import type { InteractableSpot, InteriorZone, StaticColliderBox } from '../types.ts';

export interface WorldRegionsSharedMats {
  matAsphalt: THREE.MeshStandardMaterial;
  matSidewalk: THREE.MeshStandardMaterial;
  matGrass: THREE.MeshStandardMaterial;
  matConcreteLight: THREE.MeshStandardMaterial;
  matConcreteDark: THREE.MeshStandardMaterial;
  matConcreteSand: THREE.MeshStandardMaterial;
  matMarble: THREE.MeshStandardMaterial;
  matWood: THREE.MeshStandardMaterial;
  matMetalDark: THREE.MeshStandardMaterial;
  matSteel: THREE.MeshStandardMaterial;
  matHospitalTeal: THREE.MeshStandardMaterial;
  matBankGold: THREE.MeshStandardMaterial;
  matGlassReal: THREE.MeshPhysicalMaterial;
  matCurtainHospital: THREE.MeshStandardMaterial;
  matCurtainCivic: THREE.MeshStandardMaterial;
  matRoadLineWhite: THREE.MeshStandardMaterial;
  matRoadLineYellow: THREE.MeshStandardMaterial;
}

export interface WorldRegionsBuildResult {
  root: THREE.Group;
  colliders: StaticColliderBox[];
  interactables: InteractableSpot[];
  interiorZones: InteriorZone[];
  interiorGroups: Map<string, THREE.Group>;
  streetLightMaterials: THREE.MeshStandardMaterial[];
  interiorLights: THREE.PointLight[];
}

function addTiledUV2(geo: THREE.BufferGeometry): void {
  if (geo.attributes.uv && !geo.attributes.uv2) {
    geo.setAttribute('uv2', geo.attributes.uv);
  }
}

function scaledBoxGeometry(w: number, h: number, d: number, tileSize = 4): THREE.BoxGeometry {
  const g = new THREE.BoxGeometry(w, h, d);
  const uv = g.attributes.uv;
  const dims: [number, number][] = [
    [d, h],
    [d, h],
    [w, d],
    [w, d],
    [w, h],
    [w, h],
  ];
  for (let f = 0; f < 6; f++) {
    const [sx, sy] = dims[f];
    for (let v = 0; v < 4; v++) {
      const idx = f * 4 + v;
      uv.setXY(idx, uv.getX(idx) * (sx / tileSize), uv.getY(idx) * (sy / tileSize));
    }
  }
  uv.needsUpdate = true;
  addTiledUV2(g);
  return g;
}

function mulberry32(seed: number): () => number {
  let a = seed >>> 0;
  return () => {
    a |= 0;
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

function normalizeForMerge(raw: THREE.BufferGeometry): THREE.BufferGeometry {
  const g = raw.index ? raw.toNonIndexed() : raw.clone();
  if (!g.attributes.normal) g.computeVertexNormals();
  // Strip extraneous attributes so mergeGeometries succeeds cleanly
  for (const key of Object.keys(g.attributes)) {
    if (key !== 'position' && key !== 'normal') {
      g.deleteAttribute(key);
    }
  }
  return g;
}

function buildSaguaroGeometry(): THREE.BufferGeometry {
  const parts: THREE.BufferGeometry[] = [];
  const main = new THREE.CylinderGeometry(0.32, 0.4, 5.2, 7);
  main.translate(0, 2.6, 0);
  parts.push(normalizeForMerge(main));

  const cap = new THREE.SphereGeometry(0.32, 7, 5);
  cap.translate(0, 5.2, 0);
  parts.push(normalizeForMerge(cap));

  // Left arm
  const armL1 = new THREE.CylinderGeometry(0.22, 0.24, 1.45, 6);
  armL1.rotateZ(Math.PI * 0.5);
  armL1.translate(-0.78, 2.55, 0);
  parts.push(normalizeForMerge(armL1));

  const armL2 = new THREE.CylinderGeometry(0.2, 0.22, 1.9, 6);
  armL2.translate(-1.42, 3.45, 0);
  parts.push(normalizeForMerge(armL2));

  const capL = new THREE.SphereGeometry(0.2, 6, 4);
  capL.translate(-1.42, 4.4, 0);
  parts.push(normalizeForMerge(capL));

  // Right arm (staggered higher)
  const armR1 = new THREE.CylinderGeometry(0.21, 0.23, 1.28, 6);
  armR1.rotateZ(Math.PI * 0.5);
  armR1.translate(0.7, 3.25, 0);
  parts.push(normalizeForMerge(armR1));

  const armR2 = new THREE.CylinderGeometry(0.19, 0.21, 1.55, 6);
  armR2.translate(1.26, 3.98, 0);
  parts.push(normalizeForMerge(armR2));

  const capR = new THREE.SphereGeometry(0.19, 6, 4);
  capR.translate(1.26, 4.75, 0);
  parts.push(normalizeForMerge(capR));

  const merged = mergeGeometries(parts, false);
  parts.forEach((p) => p.dispose());
  main.dispose();
  cap.dispose();
  armL1.dispose();
  armL2.dispose();
  capL.dispose();
  armR1.dispose();
  armR2.dispose();
  capR.dispose();
  if (!merged) throw new Error('Failed to merge Saguaro cactus geometry');
  return merged;
}

function buildMesaGeometry(): THREE.BufferGeometry {
  const parts: THREE.BufferGeometry[] = [];
  const tier1 = new THREE.CylinderGeometry(0.72, 1.0, 0.45, 9);
  tier1.translate(0, 0.225, 0);
  parts.push(normalizeForMerge(tier1));

  const tier2 = new THREE.CylinderGeometry(0.54, 0.72, 0.34, 9);
  tier2.rotateY(0.35);
  tier2.translate(0.03, 0.61, -0.02);
  parts.push(normalizeForMerge(tier2));

  const tier3 = new THREE.CylinderGeometry(0.45, 0.54, 0.24, 9);
  tier3.rotateY(-0.2);
  tier3.translate(-0.02, 0.89, 0.01);
  parts.push(normalizeForMerge(tier3));

  const merged = mergeGeometries(parts, false);
  parts.forEach((p) => p.dispose());
  tier1.dispose();
  tier2.dispose();
  tier3.dispose();
  if (!merged) throw new Error('Failed to merge Mesa geometry');
  return merged;
}

function buildCanopyGeometry(): THREE.BufferGeometry {
  // Multi-tiered organic rainforest crown (3 offset tapered tiers — never a plain sphere/cone)
  const parts: THREE.BufferGeometry[] = [];
  const c1 = new THREE.DodecahedronGeometry(3.5, 1);
  c1.scale(1.18, 0.52, 1.08);
  c1.translate(0, 8.6, 0);
  parts.push(normalizeForMerge(c1));

  const c2 = new THREE.DodecahedronGeometry(2.7, 1);
  c2.scale(1.05, 0.58, 1.15);
  c2.translate(1.4, 9.9, -0.6);
  parts.push(normalizeForMerge(c2));

  const c3 = new THREE.DodecahedronGeometry(2.4, 1);
  c3.scale(1.12, 0.54, 0.96);
  c3.translate(-1.3, 9.6, 0.8);
  parts.push(normalizeForMerge(c3));

  const c4 = new THREE.DodecahedronGeometry(2.05, 1);
  c4.scale(1.1, 0.55, 1.1);
  c4.translate(0.15, 11.4, 0.15);
  parts.push(normalizeForMerge(c4));

  const merged = mergeGeometries(parts, false);
  parts.forEach((p) => p.dispose());
  c1.dispose();
  c2.dispose();
  c3.dispose();
  c4.dispose();
  if (!merged) throw new Error('Failed to merge forest canopy geometry');
  return merged;
}

function buildPineCanopyGeometry(): THREE.BufferGeometry {
  const parts: THREE.BufferGeometry[] = [];
  const tiers: [number, number, number][] = [
    [3.6, 4.2, 5.4],
    [2.85, 3.9, 8.0],
    [2.05, 3.6, 10.4],
    [1.15, 3.0, 12.6],
  ];
  for (const [r, h, y] of tiers) {
    const c = new THREE.ConeGeometry(r, h, 8);
    c.translate(0, y, 0);
    parts.push(normalizeForMerge(c));
    c.dispose();
  }
  const merged = mergeGeometries(parts, false);
  parts.forEach((p) => p.dispose());
  if (!merged) throw new Error('Failed to merge pine canopy geometry');
  return merged;
}

/** Multi-tiered alpine mountain mass (broad forested skirt + craggy rock shoulders + ridge peak). */
function buildMountainMass(
  x: number,
  z: number,
  radius: number,
  height: number,
  seed: number,
  matFoothill: THREE.Material,
  matRock: THREE.Material,
  matSnow: THREE.Material | null,
): THREE.Group {
  const r = mulberry32(seed);
  const g = new THREE.Group();
  g.position.set(x, -1.5, z);

  // 1. Broad forested foothill skirt
  const skirtGeo = new THREE.ConeGeometry(radius, height * 0.46, 11);
  skirtGeo.translate(0, height * 0.23, 0);
  const skirt = new THREE.Mesh(skirtGeo, matFoothill);
  skirt.rotation.y = r() * Math.PI * 2;
  skirt.scale.set(1.0 + r() * 0.14, 1, 0.88 + r() * 0.22);
  skirt.receiveShadow = true;
  g.add(skirt);

  // 2. Central craggy granite rock peak
  const rockGeo = new THREE.ConeGeometry(radius * 0.72, height * 0.92, 9);
  rockGeo.translate(0, height * 0.46, 0);
  const rock = new THREE.Mesh(rockGeo, matRock);
  rock.rotation.y = r() * Math.PI * 2;
  rock.scale.set(0.95 + r() * 0.18, 1, 0.82 + r() * 0.24);
  rock.castShadow = true;
  rock.receiveShadow = true;
  g.add(rock);

  // 3. Asymmetric secondary shoulder ridges for realistic volcanic/alpine silhouette
  for (let k = 0; k < 3; k++) {
    const ang = (k / 3) * Math.PI * 2 + r() * 0.65;
    const dist = radius * (0.28 + r() * 0.18);
    const shH = height * (0.42 + r() * 0.28);
    const shR = radius * (0.38 + r() * 0.16);
    const shGeo = new THREE.ConeGeometry(shR, shH, 7);
    shGeo.translate(0, shH * 0.5, 0);
    const sh = new THREE.Mesh(shGeo, k === 0 ? matFoothill : matRock);
    sh.position.set(Math.cos(ang) * dist, -0.5, Math.sin(ang) * dist);
    sh.rotation.y = r() * Math.PI * 2;
    sh.receiveShadow = true;
    g.add(sh);
  }

  // 4. Optional snow/mist-dusted summit cap for high alpine peaks
  if (matSnow && height >= 145) {
    const capH = height * 0.30;
    const capR = radius * 0.24;
    const capGeo = new THREE.ConeGeometry(capR, capH, 9);
    capGeo.translate(0, height * 0.785, 0);
    const cap = new THREE.Mesh(capGeo, matSnow);
    cap.rotation.y = rock.rotation.y;
    cap.scale.copy(rock.scale);
    g.add(cap);
  }

  return g;
}

/**
 * Constructs the full 10,000m x 10,000m Nusantara open world surrounding Downtown Core:
 * - Central Metropolis (Kota Besar): x in [-1600, +1600] + outer urban/suburban expansion, SPBU Kota & Restoran Nusantara
 * - West Tropical Forest (Hutan Rimba): x in [-5000, -1600] with Desa Rimba town at (-2800, 0), Lake, RS, Resto, SPBU
 * - East Desert (Gurun Pasir): x in [+1600, +5000] with Kota Oasis town at (+2800, 0), Oasis lagoon, RS, Resto, SPBU
 * - Continuous 9.8km East-West & North-South highways, regional loops, welcome arches, gantries & perimeter ridges.
 */
export function buildNusantaraWorldRegions(
  tex: PBRTextureFactory,
  mats: WorldRegionsSharedMats,
): WorldRegionsBuildResult {
  const root = new THREE.Group();
  root.name = 'Nusantara10kmRegions';

  const colliders: StaticColliderBox[] = [];
  const interactables: InteractableSpot[] = [];
  const interiorZones: InteriorZone[] = [];
  const interiorGroups = new Map<string, THREE.Group>();
  const streetLightMaterials: THREE.MeshStandardMaterial[] = [];
  const interiorLights: THREE.PointLight[] = [];

  const pushBox = (
    parent: THREE.Object3D,
    w: number,
    h: number,
    d: number,
    x: number,
    y: number,
    z: number,
    mat: THREE.Material,
    options?: { collide?: boolean; castShadow?: boolean; receiveShadow?: boolean; tile?: number },
  ): THREE.Mesh => {
    const mesh = new THREE.Mesh(
      scaledBoxGeometry(w, h, d, options?.tile ?? 4),
      mat,
    );
    mesh.position.set(x, y, z);
    mesh.castShadow = options?.castShadow ?? true;
    mesh.receiveShadow = options?.receiveShadow ?? true;
    parent.add(mesh);
    if (options?.collide !== false) {
      colliders.push({ hx: w * 0.5, hy: h * 0.5, hz: d * 0.5, x, y, z });
    }
    return mesh;
  };

  // Biome PBR Materials
  const forestSet = tex.getForestFloor();
  const matForestFloor = new THREE.MeshStandardMaterial({
    map: forestSet.map,
    normalMap: forestSet.normalMap,
    normalScale: new THREE.Vector2(1.0, 1.0),
    roughnessMap: forestSet.roughnessMap,
    aoMap: forestSet.aoMap,
    aoMapIntensity: 0.85,
    roughness: 1.0,
    metalness: 0.0,
  });

  const sandSet = tex.getDesertSand();
  const matDesertSand = new THREE.MeshStandardMaterial({
    map: sandSet.map,
    normalMap: sandSet.normalMap,
    normalScale: new THREE.Vector2(1.15, 1.15),
    roughnessMap: sandSet.roughnessMap,
    aoMap: sandSet.aoMap,
    aoMapIntensity: 0.8,
    roughness: 1.0,
    metalness: 0.0,
  });

  const matSandstone = new THREE.MeshStandardMaterial({
    color: 0xb56d45,
    roughness: 0.92,
    metalness: 0.02,
  });
  const matTerracotta = new THREE.MeshStandardMaterial({
    color: 0x9f4a32,
    roughness: 0.85,
    metalness: 0.04,
  });
  const matSpbuRed = new THREE.MeshStandardMaterial({
    color: 0xdc2626,
    roughness: 0.32,
    metalness: 0.32,
  });
  const matSpbuWhite = new THREE.MeshStandardMaterial({
    color: 0xf1f5f9,
    roughness: 0.42,
    metalness: 0.14,
  });
  const matSpbuBlue = new THREE.MeshStandardMaterial({
    color: 0x1e40af,
    roughness: 0.36,
    metalness: 0.28,
  });
  const matRestoWarm = new THREE.MeshStandardMaterial({
    color: 0xc2410c,
    roughness: 0.56,
    metalness: 0.12,
  });
  const matRestoCream = new THREE.MeshStandardMaterial({
    color: 0xf5ebd6,
    roughness: 0.78,
    metalness: 0.02,
  });
  const matCrossRed = new THREE.MeshStandardMaterial({
    color: 0xdc2626,
    emissive: 0xdc2626,
    emissiveIntensity: 0.14,
    roughness: 0.35,
  });
  const matHighwaySignGreen = new THREE.MeshStandardMaterial({
    color: 0x14532d,
    roughness: 0.5,
    metalness: 0.18,
  });
  const matBark = new THREE.MeshStandardMaterial({
    color: 0x5c4632,
    roughness: 0.95,
    metalness: 0.0,
  });
  const matFoliageInst = new THREE.MeshStandardMaterial({
    color: 0xffffff,
    roughness: 0.82,
    metalness: 0.0,
  });
  const matCactus = new THREE.MeshStandardMaterial({
    color: 0xffffff,
    roughness: 0.8,
    metalness: 0.0,
  });
  const matBoulder = new THREE.MeshStandardMaterial({
    color: 0x73787d,
    roughness: 0.92,
    metalness: 0.05,
  });
  const matLampBulb = new THREE.MeshStandardMaterial({
    color: 0xe5e7eb,
    emissive: 0xffd28a,
    emissiveIntensity: 0.0,
    roughness: 0.28,
  });
  streetLightMaterials.push(matLampBulb);

  const matWater = new THREE.MeshPhysicalMaterial({
    color: 0x0e7490,
    roughness: 0.08,
    metalness: 0.08,
    clearcoat: 0.9,
    transparent: true,
    opacity: 0.86,
  });

  // ===========================================================================
  // 1. SEAMLESS 10,000m x 10,000m THREE-BIOME TERRAIN BASE
  // ===========================================================================
  const addTerrainSlab = (
    w: number,
    d: number,
    x: number,
    z: number,
    y: number,
    tileU: number,
    tileV: number,
    mat: THREE.Material,
  ) => {
    const geo = new THREE.PlaneGeometry(w, d);
    const uv = geo.attributes.uv;
    for (let i = 0; i < uv.count; i++) {
      uv.setXY(i, uv.getX(i) * tileU, uv.getY(i) * tileV);
    }
    addTiledUV2(geo);
    const m = new THREE.Mesh(geo, mat);
    m.rotation.x = -Math.PI * 0.5;
    m.position.set(x, y, z);
    m.receiveShadow = true;
    root.add(m);
  };

  // West Forest: x = -5000..-1600 (3400m x 10000m)
  addTerrainSlab(3400, 10000, -3300, 0, -0.025, 190, 560, matForestFloor);
  // Central City / Meadow Surround: x = -1600..+1600 (3200m x 10000m)
  addTerrainSlab(3200, 10000, 0, 0, -0.025, 180, 560, mats.matGrass);
  // East Desert: x = +1600..+5000 (3400m x 10000m)
  addTerrainSlab(3400, 10000, 3300, 0, -0.025, 190, 560, matDesertSand);

  // Soft biome transition blending strips along x = -1600 and x = +1600
  const mkBlendMat = (hex: number) =>
    new THREE.MeshStandardMaterial({
      color: hex,
      roughness: 0.94,
      transparent: true,
      opacity: 0.42,
      polygonOffset: true,
      polygonOffsetFactor: -1,
      depthWrite: false,
    });
  addTerrainSlab(260, 10000, -1600, 0, -0.02, 1, 1, mkBlendMat(0x2f4d28));
  addTerrainSlab(260, 10000, 1600, 0, -0.02, 1, 1, mkBlendMat(0xbca06d));

  // ===========================================================================
  // 2. TRANS-NUSANTARA 9.8km HIGHWAY NETWORK & REGIONAL LOOPS
  // ===========================================================================
  const addRoadPlane = (w: number, d: number, x: number, z: number, tileU: number, tileV: number, y = 0.006) => {
    const geo = new THREE.PlaneGeometry(w, d);
    const uv = geo.attributes.uv;
    for (let i = 0; i < uv.count; i++) {
      uv.setXY(i, uv.getX(i) * tileU, uv.getY(i) * tileV);
    }
    addTiledUV2(geo);
    const m = new THREE.Mesh(geo, mats.matAsphalt);
    m.rotation.x = -Math.PI * 0.5;
    m.position.set(x, y, z);
    m.receiveShadow = true;
    root.add(m);
  };

  // Main East-West Trans-Nusantara Highway outside downtown ±350m -> ±4900m
  addRoadPlane(4550, 22, -2625, 0, 455, 2.2);
  addRoadPlane(4550, 22, 2625, 0, 455, 2.2);
  // Main North-South Arterial Highway outside downtown ±350m -> ±4900m
  addRoadPlane(22, 4550, 0, -2625, 2.2, 455);
  addRoadPlane(22, 4550, 0, 2625, 2.2, 455);

  // Outer Metropolis Ring Roads (±680m & ±1120m)
  for (const r of [680, 1120]) {
    addRoadPlane(r * 2 + 18, 18, 0, -r, (r * 2) / 10, 1.8);
    addRoadPlane(r * 2 + 18, 18, 0, r, (r * 2) / 10, 1.8);
    addRoadPlane(18, r * 2 + 18, -r, 0, 1.8, (r * 2) / 10);
    addRoadPlane(18, r * 2 + 18, r, 0, 1.8, (r * 2) / 10);
  }

  // Regional North-South highways through Desa Rimba (x = -2800) & Kota Oasis (x = +2800)
  addRoadPlane(18, 8400, -2800, 0, 1.8, 840);
  addRoadPlane(18, 8400, 2800, 0, 1.8, 840);

  // Regional cross-country highways at z = ±1400 & outer scenic perimeter loop at ±4200
  for (const rz of [-1400, 1400]) {
    addRoadPlane(8400, 18, 0, rz, 840, 1.8);
  }
  addRoadPlane(8418, 18, 0, -4200, 842, 1.8);
  addRoadPlane(8418, 18, 0, 4200, 842, 1.8);
  addRoadPlane(18, 8418, -4200, 0, 1.8, 842);
  addRoadPlane(18, 8418, 4200, 0, 1.8, 842);

  // Instanced highway lane dashes (EW & NS beyond ±350m)
  const dummy = new THREE.Object3D();
  const ewDashX: number[] = [];
  for (let x = -4860; x <= 4860; x += 28) {
    if (Math.abs(x) < 322) continue;
    if (Math.abs(Math.abs(x) - 680) < 16 || Math.abs(Math.abs(x) - 1120) < 16) continue;
    if (Math.abs(Math.abs(x) - 2800) < 16 || Math.abs(Math.abs(x) - 4200) < 16) continue;
    ewDashX.push(x);
  }
  const nsDashZ: number[] = [];
  for (let z = -4860; z <= 4860; z += 28) {
    if (Math.abs(z) < 322) continue;
    if (Math.abs(Math.abs(z) - 680) < 16 || Math.abs(Math.abs(z) - 1120) < 16) continue;
    if (Math.abs(Math.abs(z) - 1400) < 16 || Math.abs(Math.abs(z) - 4200) < 16) continue;
    nsDashZ.push(z);
  }
  const hwDashEWGeo = new THREE.PlaneGeometry(11, 0.24);
  const hwDashEWYellow = new THREE.InstancedMesh(hwDashEWGeo, mats.matRoadLineYellow, ewDashX.length * 2);
  const hwDashEWWhite = new THREE.InstancedMesh(new THREE.PlaneGeometry(7, 0.2), mats.matRoadLineWhite, ewDashX.length * 2);
  let iy = 0;
  let iw = 0;
  for (const x of ewDashX) {
    for (const zo of [-0.28, 0.28]) {
      dummy.position.set(x, 0.022, zo);
      dummy.rotation.set(-Math.PI * 0.5, 0, 0);
      dummy.scale.setScalar(1);
      dummy.updateMatrix();
      hwDashEWYellow.setMatrixAt(iy++, dummy.matrix);
    }
    for (const zo of [-5.8, 5.8]) {
      dummy.position.set(x, 0.022, zo);
      dummy.rotation.set(-Math.PI * 0.5, 0, 0);
      dummy.scale.setScalar(1);
      dummy.updateMatrix();
      hwDashEWWhite.setMatrixAt(iw++, dummy.matrix);
    }
  }
  hwDashEWYellow.instanceMatrix.needsUpdate = true;
  hwDashEWWhite.instanceMatrix.needsUpdate = true;
  hwDashEWYellow.computeBoundingSphere();
  hwDashEWWhite.computeBoundingSphere();
  root.add(hwDashEWYellow, hwDashEWWhite);

  const hwDashNSYellow = new THREE.InstancedMesh(new THREE.PlaneGeometry(0.24, 11), mats.matRoadLineYellow, nsDashZ.length * 2);
  const hwDashNSWhite = new THREE.InstancedMesh(new THREE.PlaneGeometry(0.2, 7), mats.matRoadLineWhite, nsDashZ.length * 2);
  iy = 0;
  iw = 0;
  for (const z of nsDashZ) {
    for (const xo of [-0.28, 0.28]) {
      dummy.position.set(xo, 0.022, z);
      dummy.rotation.set(-Math.PI * 0.5, 0, 0);
      dummy.scale.setScalar(1);
      dummy.updateMatrix();
      hwDashNSYellow.setMatrixAt(iy++, dummy.matrix);
    }
    for (const xo of [-5.8, 5.8]) {
      dummy.position.set(xo, 0.022, z);
      dummy.rotation.set(-Math.PI * 0.5, 0, 0);
      dummy.scale.setScalar(1);
      dummy.updateMatrix();
      hwDashNSWhite.setMatrixAt(iw++, dummy.matrix);
    }
  }
  hwDashNSYellow.instanceMatrix.needsUpdate = true;
  hwDashNSWhite.instanceMatrix.needsUpdate = true;
  hwDashNSYellow.computeBoundingSphere();
  hwDashNSWhite.computeBoundingSphere();
  root.add(hwDashNSYellow, hwDashNSWhite);

  // Helper: Overhead Highway Welcome Arch / Direction Gantry
  const buildHighwayGantry = (
    x: number,
    z: number,
    rotY: number,
    title: string,
    subtitle: string,
    accentHex: string,
    bgHex = '#0f291e',
  ) => {
    const g = new THREE.Group();
    g.position.set(x, 0, z);
    g.rotation.y = rotY;
    const span = 25;
    const h = 8.4;
    pushBox(g, 0.75, h, 0.75, -span * 0.5, h * 0.5, 0, mats.matSteel, { collide: false });
    pushBox(g, 0.75, h, 0.75, span * 0.5, h * 0.5, 0, mats.matSteel, { collide: false });
    pushBox(g, span + 1.2, 0.8, 0.8, 0, h - 0.2, 0, mats.matSteel, { collide: false });
    const signTex = tex.makeSignTexture(title, subtitle, bgHex, '#f8fafc', accentHex);
    const board = new THREE.Mesh(
      new THREE.BoxGeometry(16, 3.2, 0.35),
      matHighwaySignGreen,
    );
    board.position.set(0, h + 1.0, 0);
    g.add(board);
    const sMat = new THREE.MeshStandardMaterial({ map: signTex, roughness: 0.35 });
    const fFace = new THREE.Mesh(new THREE.PlaneGeometry(15.6, 2.9), sMat);
    fFace.position.set(0, h + 1.0, 0.19);
    g.add(fFace);
    const bFace = new THREE.Mesh(new THREE.PlaneGeometry(15.6, 2.9), sMat);
    bFace.rotation.y = Math.PI;
    bFace.position.set(0, h + 1.0, -0.19);
    g.add(bFace);
    root.add(g);
  };

  buildHighwayGantry(-1200, 0, Math.PI * 0.5, 'ARAH BARAT: HUTAN RIMBA', 'DESA RIMBA 1.6 KM • RS • RESTO • SPBU', '#22c55e', '#0c2918');
  buildHighwayGantry(-2620, 0, Math.PI * 0.5, 'DESA RIMBA', 'KOTA KECIL HUTAN TROPIS • NUSANTARA', '#4ade80', '#0a2e1a');
  buildHighwayGantry(1200, 0, Math.PI * 0.5, 'ARAH TIMUR: GURUN PASIR', 'KOTA OASIS 1.6 KM • RS • RESTO • SPBU', '#f59e0b', '#331c08');
  buildHighwayGantry(2620, 0, Math.PI * 0.5, 'KOTA OASIS', 'KOTA KECIL GURUN PASIR • NUSANTARA', '#fbbf24', '#381e0a');
  buildHighwayGantry(0, -1200, 0, 'ARAH UTARA: PEGUNUNGAN', 'GARDU PANDANG & PUNCAK NUSANTARA 360M', '#38bdf8', '#0f1f30');

  // ===========================================================================
  // 3. REUSABLE FACILITY BUILDERS (RS, RESTORAN, SPBU — ALL WALKABLE)
  // ===========================================================================
  const buildRegionalHospital = (
    idPrefix: string,
    title: string,
    hx: number,
    hz: number,
    wallMat: THREE.Material,
    accentMat: THREE.Material,
  ) => {
    const w = 32;
    const d = 22;
    const gH = 4.6;
    const floorY = 0.16;
    const grp = new THREE.Group();
    root.add(grp);

    // Sidewalk apron
    pushBox(grp, w + 10, 0.16, d + 12, hx, 0.08, hz + 2, mats.matSidewalk, { tile: 5, collide: false, castShadow: false });
    pushBox(grp, w, 0.12, d, hx, floorY + 0.06, hz, mats.matMarble, { tile: 3, collide: false, castShadow: false });

    // Exterior walls with 6m South (+Z) entrance
    pushBox(grp, w, gH, 0.6, hx, floorY + gH * 0.5, hz - d * 0.5, wallMat);
    pushBox(grp, 0.6, gH, d, hx - w * 0.5, floorY + gH * 0.5, hz, wallMat);
    pushBox(grp, 0.6, gH, d, hx + w * 0.5, floorY + gH * 0.5, hz, wallMat);
    pushBox(grp, 12.5, gH, 0.6, hx - 9.75, floorY + gH * 0.5, hz + d * 0.5, wallMat);
    pushBox(grp, 12.5, gH, 0.6, hx + 9.75, floorY + gH * 0.5, hz + d * 0.5, wallMat);
    pushBox(grp, 7.0, 1.3, 0.6, hx, floorY + gH - 0.65, hz + d * 0.5, wallMat);

    // IGD Canopy + Pillars
    pushBox(grp, 14, 0.5, 7.5, hx, floorY + 4.1, hz + d * 0.5 + 3.5, mats.matConcreteLight);
    pushBox(grp, 14.2, 0.25, 0.35, hx, floorY + 4.2, hz + d * 0.5 + 7.15, accentMat, { collide: false });
    pushBox(grp, 0.5, 4.1, 0.5, hx - 5.8, floorY + 2.05, hz + d * 0.5 + 6.5, mats.matSteel);
    pushBox(grp, 0.5, 4.1, 0.5, hx + 5.8, floorY + 2.05, hz + d * 0.5 + 6.5, mats.matSteel);

    // Upper floor ward + Red Cross emblem + Helipad
    const upH = 6.2;
    const upY = floorY + gH + 0.45 + upH * 0.5;
    pushBox(grp, w + 0.8, 0.5, d + 0.8, hx, floorY + gH + 0.25, hz, wallMat);
    pushBox(grp, w - 1.6, upH, d - 1.6, hx, upY, hz, mats.matCurtainHospital, { tile: 7 });
    pushBox(grp, w + 0.6, 0.6, d + 0.6, hx, floorY + gH + 0.5 + upH, hz, wallMat, { collide: false });
    pushBox(grp, 3.2, 0.95, 0.3, hx, upY + 0.6, hz + d * 0.5 - 0.45, matCrossRed, { collide: false });
    pushBox(grp, 0.95, 3.2, 0.3, hx, upY + 0.6, hz + d * 0.5 - 0.45, matCrossRed, { collide: false });

    const roofY = floorY + gH + 0.8 + upH;
    const heliPad = new THREE.Mesh(new THREE.CylinderGeometry(4.6, 4.6, 0.22, 20), mats.matConcreteDark);
    heliPad.position.set(hx + 7.5, roofY + 0.2, hz);
    grp.add(heliPad);
    const heliRing = new THREE.Mesh(
      new THREE.RingGeometry(3.4, 3.85, 22),
      new THREE.MeshStandardMaterial({ color: 0xeab308, roughness: 0.78, side: THREE.DoubleSide }),
    );
    heliRing.rotation.x = -Math.PI * 0.5;
    heliRing.position.set(hx + 7.5, roofY + 0.34, hz);
    grp.add(heliRing);

    const signTex = tex.makeSignTexture(title, 'IGD 24 JAM • LAYANAN MEDIS', '#0f172a', '#f8fafc', '#14b8a6');
    const signMesh = new THREE.Mesh(
      new THREE.PlaneGeometry(9.8, 2.7),
      new THREE.MeshStandardMaterial({ map: signTex, roughness: 0.35, emissive: 0x0d9488, emissiveIntensity: 0.05 }),
    );
    signMesh.position.set(hx, floorY + 5.65, hz + d * 0.5 + 0.52);
    grp.add(signMesh);

    // Interior furniture & occlusion group
    const intGrp = new THREE.Group();
    grp.add(intGrp);
    interiorGroups.set(`${idPrefix}_hospital`, intGrp);
    interiorZones.push({
      id: `${idPrefix}_hospital`,
      name: `${title} (Lobby & IGD)`,
      minX: hx - w * 0.5 + 0.5,
      maxX: hx + w * 0.5 - 0.5,
      minZ: hz - d * 0.5 + 0.5,
      maxZ: hz + d * 0.5 - 0.5,
      maxY: floorY + gH,
      exposureOffset: 0.22,
    });

    pushBox(intGrp, 7.6, 1.05, 1.1, hx, floorY + 0.62, hz - 2.6, mats.matMarble);
    pushBox(intGrp, 7.8, 0.14, 1.25, hx, floorY + 1.18, hz - 2.6, accentMat, { collide: false });
    pushBox(intGrp, 2.8, 1.8, 0.65, hx + 11.5, floorY + 0.95, hz - 8.2, accentMat);
    for (let b = 0; b < 3; b++) {
      const bz = hz - 5.5 + b * 4.4;
      pushBox(intGrp, 2.5, 0.62, 1.15, hx - 10.5, floorY + 0.42, bz, mats.matSteel);
      pushBox(intGrp, 2.35, 0.22, 1.05, hx - 10.5, floorY + 0.82, bz, mats.matConcreteLight, { collide: false });
    }
    const hLight = new THREE.PointLight(0xeefaff, 3.0, 26, 1.6);
    hLight.position.set(hx, floorY + 3.9, hz + 1.5);
    intGrp.add(hLight);
    interiorLights.push(hLight);

    interactables.push(
      {
        id: `${idPrefix}_nurse_duty`,
        label: `Loker Tugas Perawat — ${title}`,
        keyHint: 'E',
        kind: 'nurse_duty',
        x: hx + 11.5,
        y: floorY,
        z: hz - 6.0,
        radius: 3.0,
      },
      {
        id: `${idPrefix}_triage_bed`,
        label: `Triage IGD — ${title}`,
        keyHint: 'E',
        kind: 'triage_bed',
        x: hx - 8.0,
        y: floorY,
        z: hz - 1.2,
        radius: 3.2,
      },
    );
  };

  const buildRegionalRestaurant = (
    idPrefix: string,
    title: string,
    rx: number,
    rz: number,
    faceNorth = false,
    accentHex = '#f97316',
    wallMat: THREE.Material = matRestoCream,
    roofMat: THREE.Material = matRestoWarm,
  ) => {
    const w = 24;
    const d = 16;
    const gH = 4.4;
    const floorY = 0.16;
    const dirSign = faceNorth ? -1 : 1; // +1 faces South (+Z), -1 faces North (-Z)
    const grp = new THREE.Group();
    root.add(grp);

    // Sidewalk apron & warm patio deck
    pushBox(grp, w + 8, 0.16, d + 12, rx, 0.08, rz + dirSign * 2, mats.matSidewalk, { tile: 4, collide: false, castShadow: false });
    pushBox(grp, w, 0.12, d, rx, floorY + 0.06, rz, mats.matWood, { tile: 3, collide: false, castShadow: false });

    // Walls with 5.5m wide walkable storefront entrance
    pushBox(grp, w, gH, 0.55, rx, floorY + gH * 0.5, rz - dirSign * d * 0.5, wallMat);
    pushBox(grp, 0.55, gH, d, rx - w * 0.5, floorY + gH * 0.5, rz, wallMat);
    pushBox(grp, 0.55, gH, d, rx + w * 0.5, floorY + gH * 0.5, rz, wallMat);
    pushBox(grp, 9.0, gH, 0.55, rx - 7.5, floorY + gH * 0.5, rz + dirSign * d * 0.5, wallMat);
    pushBox(grp, 9.0, gH, 0.55, rx + 7.5, floorY + gH * 0.5, rz + dirSign * d * 0.5, wallMat);
    pushBox(grp, 6.0, 1.2, 0.55, rx, floorY + gH - 0.6, rz + dirSign * d * 0.5, wallMat);

    // Cantilevered warm fascia roof + terrace pergola
    pushBox(grp, w + 2.6, 0.65, d + 2.2, rx, floorY + gH + 0.35, rz, roofMat);
    pushBox(grp, w + 2.8, 0.25, d + 2.4, rx, floorY + gH + 0.8, rz, mats.matWood, { collide: false });
    pushBox(grp, 16, 0.3, 5.4, rx, floorY + 3.65, rz + dirSign * (d * 0.5 + 2.6), mats.matWood, { collide: false });
    for (const px of [-7.0, 7.0]) {
      pushBox(grp, 0.36, 3.65, 0.36, rx + px, floorY + 1.82, rz + dirSign * (d * 0.5 + 4.9), mats.matMetalDark);
    }

    // Outdoor terrace tables & sun umbrellas
    for (const tx of [-5.2, 5.2]) {
      const tz = rz + dirSign * (d * 0.5 + 2.8);
      pushBox(grp, 1.7, 0.78, 1.1, rx + tx, floorY + 0.4, tz, mats.matWood);
      const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.05, 0.05, 2.5, 6), mats.matMetalDark);
      pole.position.set(rx + tx, floorY + 1.25, tz);
      grp.add(pole);
      const umb = new THREE.Mesh(new THREE.ConeGeometry(1.45, 0.5, 8), roofMat);
      umb.position.set(rx + tx, floorY + 2.5, tz);
      grp.add(umb);
    }

    const signTex = tex.makeSignTexture(title, 'MAKANAN • MINUMAN • BUKA 24 JAM', '#271408', '#fef3c7', accentHex);
    const signMesh = new THREE.Mesh(
      new THREE.PlaneGeometry(9.2, 2.4),
      new THREE.MeshStandardMaterial({ map: signTex, roughness: 0.32, emissive: new THREE.Color(accentHex), emissiveIntensity: 0.12 }),
    );
    signMesh.position.set(rx, floorY + gH + 1.65, rz + dirSign * (d * 0.5 + 1.15));
    if (faceNorth) signMesh.rotation.y = Math.PI;
    grp.add(signMesh);

    // Interior kitchen pass, counter & booths (occluded >48m)
    const intGrp = new THREE.Group();
    grp.add(intGrp);
    interiorGroups.set(`${idPrefix}_resto`, intGrp);
    interiorZones.push({
      id: `${idPrefix}_resto`,
      name: title,
      minX: rx - w * 0.5 + 0.5,
      maxX: rx + w * 0.5 - 0.5,
      minZ: rz - d * 0.5 + 0.5,
      maxZ: rz + d * 0.5 - 0.5,
      maxY: floorY + gH,
      exposureOffset: 0.25,
    });

    const backZ = rz - dirSign * 4.2;
    pushBox(intGrp, 12.0, 1.05, 1.2, rx, floorY + 0.58, backZ, mats.matWood);
    pushBox(intGrp, 12.2, 0.14, 1.35, rx, floorY + 1.16, backZ, mats.matMarble, { collide: false });
    for (const bx of [-7.8, 7.8]) {
      pushBox(intGrp, 2.4, 0.78, 1.3, rx + bx, floorY + 0.42, rz + dirSign * 1.6, mats.matWood);
    }
    const rLight = new THREE.PointLight(0xffdfba, 3.2, 22, 1.5);
    rLight.position.set(rx, floorY + 3.6, rz);
    intGrp.add(rLight);
    interiorLights.push(rLight);

    interactables.push({
      id: `${idPrefix}_restaurant`,
      label: `Pesan Makanan & Minuman — ${title}`,
      keyHint: 'E',
      kind: 'restaurant',
      x: rx,
      y: floorY,
      z: backZ + dirSign * 2.2,
      radius: 3.8,
    });
  };

  const buildRegionalGasStation = (
    idPrefix: string,
    title: string,
    gx: number,
    gz: number,
    faceNorth = true,
  ) => {
    const dirSign = faceNorth ? -1 : 1; // canopy toward road (-Z when south of highway)
    const grp = new THREE.Group();
    root.add(grp);

    // Wide concrete drive-through forecourt
    pushBox(grp, 34, 0.12, 28, gx, 0.06, gz, mats.matSidewalk, { tile: 5, collide: false, castShadow: false });

    // Overhead Red/White SPBU Canopy supported by 4 steel columns
    const canopyZ = gz + dirSign * 4.2;
    pushBox(grp, 26, 0.85, 13, gx, 5.45, canopyZ, matSpbuWhite);
    pushBox(grp, 26.3, 0.42, 13.3, gx, 5.75, canopyZ, matSpbuRed, { collide: false });
    pushBox(grp, 26.3, 0.18, 13.3, gx, 5.05, canopyZ, matSpbuBlue, { collide: false });

    for (const cx of [-9.8, 9.8]) {
      for (const cz of [-4.2, 4.2]) {
        pushBox(grp, 0.65, 5.1, 0.65, gx + cx, 2.55, canopyZ + cz, matSpbuWhite);
        pushBox(grp, 0.9, 0.45, 0.9, gx + cx, 0.25, canopyZ + cz, matSpbuRed, { collide: false });
      }
    }

    // Glowing overhead strip lights under canopy
    const stripMat = new THREE.MeshStandardMaterial({
      color: 0xffffff,
      emissive: 0xeef8ff,
      emissiveIntensity: 0.65,
      roughness: 0.3,
    });
    for (const sx of [-6, 0, 6]) {
      const strip = new THREE.Mesh(new THREE.PlaneGeometry(3.5, 0.45), stripMat);
      strip.rotation.x = Math.PI * 0.5;
      strip.position.set(gx + sx, 4.98, canopyZ);
      grp.add(strip);
    }

    // 4 Multi-part fuel dispenser islands
    for (const px of [-6.2, 6.2]) {
      for (const pz of [-2.4, 2.4]) {
        const ix = gx + px;
        const iz = canopyZ + pz;
        pushBox(grp, 2.6, 0.2, 1.3, ix, 0.18, iz, mats.matConcreteLight, { collide: false });
        pushBox(grp, 1.0, 2.05, 0.65, ix, 1.28, iz, matSpbuWhite);
        pushBox(grp, 1.04, 0.42, 0.69, ix, 2.02, iz, matSpbuRed, { collide: false });
        pushBox(grp, 1.04, 0.28, 0.69, ix, 1.15, iz, matSpbuBlue, { collide: false });
        const screen = new THREE.Mesh(
          new THREE.PlaneGeometry(0.58, 0.32),
          new THREE.MeshBasicMaterial({ color: 0x0f172a }),
        );
        screen.position.set(ix, 1.62, iz + 0.34);
        grp.add(screen);
        const screenB = screen.clone();
        screenB.rotation.y = Math.PI;
        screenB.position.set(ix, 1.62, iz - 0.34);
        grp.add(screenB);
        colliders.push({ hx: 0.55, hy: 1.1, hz: 0.38, x: ix, y: 1.1, z: iz });
      }
    }

    // Tall Illuminated Price Totem Pylon facing road
    const pyX = gx + 14.5;
    const pyZ = canopyZ + dirSign * 6.0;
    pushBox(grp, 1.8, 7.6, 0.85, pyX, 3.8, pyZ, matSpbuRed);
    const pylonTex = tex.makeSignTexture('SPBU 24 JAM', 'PERTAMAX 13.5K • SOLAR 6.8K', '#0f172a', '#ffffff', '#ef4444');
    const pMat = new THREE.MeshStandardMaterial({ map: pylonTex, roughness: 0.3, emissive: 0xef4444, emissiveIntensity: 0.08 });
    const pf = new THREE.Mesh(new THREE.PlaneGeometry(3.4, 1.4), pMat);
    pf.position.set(pyX, 6.8, pyZ + 0.46);
    grp.add(pf);
    const pb = pf.clone();
    pb.rotation.y = Math.PI;
    pb.position.set(pyX, 6.8, pyZ - 0.46);
    grp.add(pb);

    // Minimarket convenience shop behind canopy
    const shopZ = gz - dirSign * 8.2;
    const sw = 18;
    const sd = 8.5;
    const sh = 4.2;
    pushBox(grp, sw, sh, sd, gx, 0.12 + sh * 0.5, shopZ, matSpbuWhite);
    pushBox(grp, sw + 0.6, 0.65, sd + 0.8, gx, 0.12 + sh + 0.25, shopZ, matSpbuRed, { collide: false });
    pushBox(grp, sw - 2, 2.4, 0.18, gx, 0.12 + 1.4, shopZ + dirSign * (sd * 0.5 + 0.05), mats.matGlassReal, { collide: false, castShadow: false });

    const signTex = tex.makeSignTexture(title, 'BBM • MINIMARKET • ANGIN & AIR', '#991b1b', '#f8fafc', '#ffffff');
    const signMesh = new THREE.Mesh(
      new THREE.PlaneGeometry(10.0, 2.2),
      new THREE.MeshStandardMaterial({ map: signTex, roughness: 0.3 }),
    );
    signMesh.position.set(gx, 5.85, canopyZ + dirSign * 6.72);
    if (faceNorth) signMesh.rotation.y = Math.PI;
    grp.add(signMesh);

    const gLight = new THREE.PointLight(0xfff4e0, 2.8, 26, 1.5);
    gLight.position.set(gx, 4.7, canopyZ);
    grp.add(gLight);
    interiorLights.push(gLight);

    interactables.push({
      id: `${idPrefix}_gas_station`,
      label: `Isi Bahan Bakar Penuh — ${title}`,
      keyHint: 'E',
      kind: 'gas_station',
      x: gx,
      y: 0.12,
      z: canopyZ,
      radius: 5.5,
    });
  };

  // ===========================================================================
  // 4. KOTA BESAR EXTRA FACILITIES (Restoran Nusantara & SPBU Kota)
  // ===========================================================================
  buildRegionalRestaurant('city', 'RESTO NUSANTARA', -52, 110, true, '#f59e0b', mats.matConcreteSand, mats.matBankGold);
  buildRegionalGasStation('city', 'SPBU KOTA BESAR', 52, 110, true);

  // Outer Metropolis District Towers (between ±420m and ±1060m)
  const rng = mulberry32(202612);
  const metroMatList = [mats.matCurtainCivic, mats.matConcreteSand, mats.matCurtainHospital, mats.matConcreteLight];
  for (const bx of [-900, -520, -240, 240, 520, 900]) {
    for (const bz of [-900, -520, 520, 900]) {
      const w = 34 + rng() * 28;
      const d = 34 + rng() * 24;
      const h = 24 + rng() * 68;
      const mat = metroMatList[Math.floor(rng() * metroMatList.length)];
      pushBox(root, w + 10, 0.16, d + 10, bx, 0.08, bz, mats.matSidewalk, { tile: 6, collide: false, castShadow: false });
      pushBox(root, w, h, d, bx, h * 0.5, bz, mat, { tile: 8 });
      pushBox(root, w + 1.2, 1.3, d + 1.2, bx, h + 0.65, bz, mats.matConcreteDark, { collide: false });
    }
  }
  for (const bx of [-900, -520, 520, 900]) {
    for (const bz of [-220, 220]) {
      const w = 36 + rng() * 26;
      const d = 32 + rng() * 22;
      const h = 22 + rng() * 54;
      const mat = metroMatList[Math.floor(rng() * metroMatList.length)];
      pushBox(root, w + 10, 0.16, d + 10, bx, 0.08, bz, mats.matSidewalk, { tile: 6, collide: false, castShadow: false });
      pushBox(root, w, h, d, bx, h * 0.5, bz, mat, { tile: 8 });
      pushBox(root, w + 1.2, 1.2, d + 1.2, bx, h + 0.6, bz, mats.matConcreteDark, { collide: false });
    }
  }

  // ===========================================================================
  // 5. KOTA KECIL HUTAN: "DESA RIMBA" centered at (-2800, 0)
  // ===========================================================================
  const buildForestTown = () => {
    const cx = -2800;
    // Paved town square avenues
    addRoadPlane(260, 14, cx, -84, 26, 1.4, 0.01);
    addRoadPlane(260, 14, cx, 84, 26, 1.4, 0.01);
    addRoadPlane(14, 184, cx - 122, 0, 1.4, 18, 0.01);
    addRoadPlane(14, 184, cx + 122, 0, 1.4, 18, 0.01);

    // Core required town services (kept strictly clear of NS highway at x = -2800)
    buildRegionalHospital('forest', 'RS RIMBA', cx - 52, -46, mats.matConcreteLight, mats.matHospitalTeal);
    buildRegionalRestaurant('forest', 'RESTO RIMBA', cx + 50, -46, false, '#22c55e', mats.matWood, matRestoWarm);
    buildRegionalGasStation('forest', 'SPBU RIMBA', cx - 52, 46, true);

    // Taman Desa Rimba plaza & gazebo (east side south of highway)
    pushBox(root, 26, 0.16, 22, cx + 50, 0.08, 46, mats.matSidewalk, { tile: 4, collide: false, castShadow: false });
    const gBase = new THREE.Mesh(new THREE.CylinderGeometry(4.2, 4.6, 0.45, 8), mats.matConcreteLight);
    gBase.position.set(cx + 50, 0.34, 46);
    root.add(gBase);
    const gRoof = new THREE.Mesh(new THREE.ConeGeometry(4.8, 2.6, 8), matTerracotta);
    gRoof.position.set(cx + 50, 4.5, 46);
    root.add(gRoof);
    for (let k = 0; k < 4; k++) {
      const a = (k / 4) * Math.PI * 2 + Math.PI * 0.25;
      pushBox(root, 0.32, 3.0, 0.32, cx + 50 + Math.cos(a) * 3.1, 1.9, 46 + Math.sin(a) * 3.1, mats.matWood, { collide: false });
    }

    // Charming rustic timber cabins & market cottages framing town perimeter
    const cabinSpots: [number, number, number][] = [
      [cx - 86, -114, 0],
      [cx - 42, -114, 0],
      [cx + 42, -114, 0],
      [cx + 86, -114, 0],
      [cx - 84, 114, Math.PI],
      [cx - 38, 114, Math.PI],
      [cx + 38, 114, Math.PI],
      [cx + 84, 114, Math.PI],
    ];
    for (const [tx, tz, ry] of cabinSpots) {
      const g = new THREE.Group();
      g.position.set(tx, 0, tz);
      g.rotation.y = ry;
      pushBox(g, 14, 5.2, 10, 0, 2.6, 0, mats.matWood, { collide: false });
      const roof = new THREE.Mesh(new THREE.ConeGeometry(9.8, 3.6, 4), matTerracotta);
      roof.rotation.y = Math.PI * 0.25;
      roof.position.set(0, 6.9, 0);
      roof.castShadow = true;
      g.add(roof);
      pushBox(g, 2.2, 2.8, 0.3, 0, 1.4, 5.05, mats.matConcreteDark, { collide: false });
      root.add(g);
      colliders.push({ hx: 7.0, hy: 2.8, hz: 5.0, x: tx, y: 2.8, z: tz });
    }

    // Forest Lake northwest of Desa Rimba (-2945, -265) — clear of NS highway!
    const lake = new THREE.Mesh(new THREE.CircleGeometry(62, 32), matWater);
    lake.rotation.x = -Math.PI * 0.5;
    lake.scale.set(1.22, 0.72, 1);
    lake.position.set(cx - 145, 0.04, -265);
    root.add(lake);
    // Wooden pier jutting into lake
    pushBox(root, 4.5, 0.35, 22, cx - 125, 0.28, -220, mats.matWood, { collide: false });
  };
  buildForestTown();

  // ===========================================================================
  // 6. KOTA KECIL GURUN: "KOTA OASIS" centered at (+2800, 0)
  // ===========================================================================
  const buildDesertTown = () => {
    const cx = 2800;
    // Paved desert avenues
    addRoadPlane(260, 14, cx, -84, 26, 1.4, 0.01);
    addRoadPlane(260, 14, cx, 84, 26, 1.4, 0.01);
    addRoadPlane(14, 184, cx - 122, 0, 1.4, 18, 0.01);
    addRoadPlane(14, 184, cx + 122, 0, 1.4, 18, 0.01);

    // Core required town services (kept strictly clear of NS highway at x = +2800)
    buildRegionalHospital('desert', 'RS OASIS', cx - 50, -46, mats.matConcreteSand, mats.matHospitalTeal);
    buildRegionalRestaurant('desert', 'RESTO OASIS', cx + 52, -46, false, '#f59e0b', matRestoCream, matTerracotta);
    buildRegionalGasStation('desert', 'SPBU OASIS', cx + 52, 46, true);

    // Toko Senjata Gurun (Pasar Gelap) — east of avenue x=2922 at (2952, 0, 42), facing west (-X)
    const buildDesertGunShop = () => {
      const gx = 2952;
      const gz = 42;
      const g = new THREE.Group();
      g.position.set(gx, 0, gz);
      g.rotation.y = -Math.PI * 0.5; // local +Z doorway faces -X avenue!
      const wallMat = new THREE.MeshStandardMaterial({ color: 0x6e5a44, roughness: 0.9 });
      const darkSteel = new THREE.MeshStandardMaterial({ color: 0x1e2024, metalness: 0.82, roughness: 0.34 });
      const floorMat = new THREE.MeshStandardMaterial({ color: 0x242120, roughness: 0.8 });
      const crateMat = new THREE.MeshStandardMaterial({ color: 0x735232, roughness: 0.84 });
      const neonRedMat = new THREE.MeshBasicMaterial({ color: 0xf43f5e });
      const neonAmberMat = new THREE.MeshBasicMaterial({ color: 0xfbbf24 });

      // Gravel apron connecting to east avenue
      pushBox(g, 22, 0.08, 22, 0, 0.04, 3, mats.matConcreteSand, { collide: false, castShadow: false });
      // Interior floor & roof
      pushBox(g, 14, 0.16, 12, 0, 0.08, 0, floorMat, { collide: false, castShadow: false });
      pushBox(g, 14.8, 0.42, 12.8, 0, 4.4, 0, darkSteel, { collide: false });
      // Overhang awning above front doorway
      pushBox(g, 12.4, 0.18, 2.8, 0, 3.35, 7.2, darkSteel, { collide: false });
      pushBox(g, 11.4, 0.08, 0.1, 0, 3.24, 8.5, neonAmberMat, { collide: false, castShadow: false });
      // Solid back, left, right walls
      pushBox(g, 14, 4.4, 0.4, 0, 2.2, -5.8, wallMat, { collide: false });
      pushBox(g, 0.4, 4.4, 12, -6.8, 2.2, 0, wallMat, { collide: false });
      pushBox(g, 0.4, 4.4, 12, 6.8, 2.2, 0, wallMat, { collide: false });
      // Split front wall with WIDE OPEN 3.6m x 3.0m walk-in doorway!
      pushBox(g, 5.2, 4.4, 0.4, -4.4, 2.2, 5.8, wallMat, { collide: false });
      pushBox(g, 5.2, 4.4, 0.4, 4.4, 2.2, 5.8, wallMat, { collide: false });
      pushBox(g, 3.8, 1.4, 0.45, 0, 3.7, 5.8, wallMat, { collide: false });
      pushBox(g, 3.8, 0.12, 0.12, 0, 3.05, 6.08, neonRedMat, { collide: false, castShadow: false });

      // Exterior neon sign
      const shopTex = tex.makeSignTexture('TOKO SENJATA GURUN', 'PASAR GELAP • BUKA 24 JAM', '#1a0a0a', '#fca5a5', '#ef4444');
      const shopSign = new THREE.Mesh(
        new THREE.PlaneGeometry(8.8, 2.0),
        new THREE.MeshBasicMaterial({ map: shopTex }),
      );
      shopSign.position.set(0, 4.65, 6.3);
      g.add(shopSign);

      // Rear & side weapon racks with 3D pistols/rifles
      pushBox(g, 8.8, 2.3, 0.14, 0, 2.25, -5.45, darkSteel, { collide: false });
      pushBox(g, 8.2, 0.08, 0.1, 0, 3.42, -5.3, neonAmberMat, { collide: false, castShadow: false });
      for (const rx of [-3.1, -1.55, 0, 1.55, 3.1]) {
        pushBox(g, 1.15, 0.14, 0.08, rx, 2.55, -5.3, darkSteel, { collide: false });
        pushBox(g, 0.34, 0.18, 0.08, rx - 0.42, 2.46, -5.3, crateMat, { collide: false });
        pushBox(g, 0.32, 0.18, 0.07, rx, 1.86, -5.3, darkSteel, { collide: false });
      }
      // Side rack
      pushBox(g, 0.14, 2.1, 5.8, -6.45, 2.1, -0.4, darkSteel, { collide: false });
      pushBox(g, 0.1, 0.08, 5.2, -6.28, 3.2, -0.4, neonRedMat, { collide: false, castShadow: false });
      // Stacked wooden ammo crates
      pushBox(g, 1.8, 0.9, 1.2, 4.9, 0.45, -2.5, crateMat, { collide: false });
      pushBox(g, 1.3, 0.7, 0.95, 4.8, 1.25, -2.5, crateMat, { collide: false });
      pushBox(g, 1.5, 0.85, 1.1, 4.9, 0.42, 1.8, crateMat, { collide: false });
      // Heavy cashier counter + cash register
      pushBox(g, 6.8, 1.12, 0.95, 0, 0.56, -2.1, crateMat, { collide: false });
      pushBox(g, 7.0, 0.08, 1.12, 0, 1.14, -2.1, darkSteel, { collide: false });
      pushBox(g, 6.4, 0.08, 0.06, 0, 0.9, -1.62, neonAmberMat, { collide: false, castShadow: false });
      pushBox(g, 0.62, 0.34, 0.52, -1.8, 1.34, -2.1, darkSteel, { collide: false });
      // Dim warm interior light (single non-shadow point light for mobile FPS)
      const pt = new THREE.PointLight(0xffb454, 8, 16);
      pt.position.set(0, 3.7, -0.6);
      g.add(pt);
      root.add(g);

      // Register wall colliders in world space (rotated -90 deg around Y: local (lx, lz) -> world (gx - lz, gz + lx))
      const addWallC = (lx: number, lz: number, hx: number, hz: number) => {
        colliders.push({ hx: hz, hy: 2.2, hz: hx, x: gx - lz, y: 2.2, z: gz + lx });
      };
      addWallC(0, -5.8, 7.0, 0.25); // back wall
      addWallC(-6.8, 0, 0.25, 6.0); // left wall
      addWallC(6.8, 0, 0.25, 6.0); // right wall
      addWallC(-4.4, 5.8, 2.6, 0.25); // front left wall
      addWallC(4.4, 5.8, 2.6, 0.25); // front right wall
      addWallC(0, -2.1, 3.4, 0.5); // cashier counter

      interactables.push({
        id: 'desert_gun_shop',
        label: 'Beli Senjata (Pasar Gelap)',
        keyHint: 'E',
        kind: 'gun_shop',
        x: gx + 1.0,
        y: 0,
        z: gz,
        radius: 4.5,
      });
    };
    buildDesertGunShop();

    // Taman Oasis miniature pool & shade pavilion (west side south of highway)
    pushBox(root, 26, 0.16, 22, cx - 50, 0.08, 46, mats.matSidewalk, { tile: 4, collide: false, castShadow: false });
    const miniPool = new THREE.Mesh(new THREE.CylinderGeometry(4.4, 4.4, 0.2, 20), matWater);
    miniPool.position.set(cx - 50, 0.22, 46);
    root.add(miniPool);
    const poolRim = new THREE.Mesh(new THREE.TorusGeometry(4.4, 0.35, 8, 22), mats.matConcreteSand);
    poolRim.rotation.x = Math.PI * 0.5;
    poolRim.position.set(cx - 50, 0.28, 46);
    root.add(poolRim);

    // Sun-baked adobe/terracotta town houses framing the oasis town
    const houseSpots: [number, number][] = [
      [cx - 86, -114],
      [cx - 42, -114],
      [cx + 42, -114],
      [cx + 86, -114],
      [cx - 84, 114],
      [cx - 38, 114],
      [cx + 38, 114],
      [cx + 84, 114],
    ];
    for (const [tx, tz] of houseSpots) {
      pushBox(root, 15, 5.4, 11, tx, 2.7, tz, mats.matConcreteSand);
      pushBox(root, 15.8, 0.7, 11.8, tx, 5.75, tz, matTerracotta, { collide: false });
      pushBox(root, 6.2, 2.6, 5.2, tx - 2.6, 7.2, tz, matRestoCream, { collide: false });
    }

    // Sparkling Oasis Lagoon northeast of Kota Oasis (+2945, -255) — clear of NS highway!
    const oasis = new THREE.Mesh(new THREE.CircleGeometry(52, 32), matWater);
    oasis.rotation.x = -Math.PI * 0.5;
    oasis.scale.set(1.2, 0.74, 1);
    oasis.position.set(cx + 145, 0.04, -255);
    root.add(oasis);
    // Oasis grass rim
    const rim = new THREE.Mesh(new THREE.RingGeometry(50, 68, 32), mats.matGrass);
    rim.rotation.x = -Math.PI * 0.5;
    rim.scale.set(1.2, 0.74, 1);
    rim.position.set(cx + 145, 0.012, -255);
    root.add(rim);
  };
  buildDesertTown();

  // ===========================================================================
  // 6b. PEGUNUNGAN DALAM KOTA & PEGUNUNGAN NUSANTARA (Northern Alpine Range)
  // ===========================================================================
  const matAlpineFoothill = new THREE.MeshStandardMaterial({
    color: 0x264c2e,
    roughness: 0.92,
    metalness: 0.0,
  });
  const matAlpineRock = new THREE.MeshStandardMaterial({
    color: 0x565e68,
    roughness: 0.88,
    metalness: 0.08,
  });
  const matAlpineSnow = new THREE.MeshStandardMaterial({
    color: 0xeaf2f8,
    roughness: 0.72,
    metalness: 0.04,
  });

  // 1) Inner-city lush peaks rising right inside Kota Besar's green belts (clear of all roads & towers)
  const innerCityPeaks: [number, number, number, number][] = [
    [-125, -495, 66, 72],
    [125, -495, 68, 78],
    [-128, -895, 76, 92],
    [128, -895, 78, 98],
    [-710, -495, 72, 86],
    [710, -495, 74, 94],
  ];
  innerCityPeaks.forEach(([mx, mz, mr, mh], i) => {
    root.add(buildMountainMass(mx, mz, mr, mh, 9001 + i * 73, matAlpineFoothill, matAlpineRock, null));
  });

  // 2) Grand Pegunungan Nusantara Alpine Range right north of z = -1400 (framing the entire city skyline!)
  const alpinePeaks: [number, number, number, number][] = [
    [-390, -1920, 210, 285],
    [-760, -1810, 195, 240],
    [-1120, -2060, 225, 310],
    [-310, -2380, 240, 355],
    [-680, -2450, 215, 275],
    [-1040, -2540, 235, 325],
    [-1350, -1720, 180, 215],
    [390, -1910, 215, 295],
    [760, -1800, 195, 248],
    [1120, -2050, 230, 320],
    [310, -2360, 245, 360],
    [680, -2430, 220, 285],
    [1040, -2520, 235, 330],
    [1350, -1710, 185, 222],
  ];
  alpinePeaks.forEach(([mx, mz, mr, mh], i) => {
    root.add(buildMountainMass(mx, mz, mr, mh, 12007 + i * 97, matAlpineFoothill, matAlpineRock, matAlpineSnow));
  });

  // Waterfall cascading off West Twin Peak into an alpine pool beside the highway pass
  const wfPool = new THREE.Mesh(new THREE.CircleGeometry(46, 28), matWater);
  wfPool.rotation.x = -Math.PI * 0.5;
  wfPool.scale.set(1.25, 0.85, 1);
  wfPool.position.set(-148, 0.05, -1840);
  root.add(wfPool);
  const wfSheet = new THREE.Mesh(
    new THREE.PlaneGeometry(18, 92),
    new THREE.MeshPhysicalMaterial({
      color: 0xbae6fd,
      emissive: 0x38bdf8,
      emissiveIntensity: 0.14,
      roughness: 0.12,
      transparent: true,
      opacity: 0.78,
      side: THREE.DoubleSide,
    }),
  );
  wfSheet.position.set(-228, 45, -1868);
  wfSheet.rotation.set(0.32, Math.PI * 0.36, 0);
  root.add(wfSheet);

  // Gardu Pandang Pegunungan (Scenic Mountain Overlook Pavilion at x=-38, z=-1560)
  const buildMountainOverlook = () => {
    const ox = -38;
    const oz = -1560;
    pushBox(root, 26, 0.2, 20, ox, 0.1, oz, mats.matSidewalk, { tile: 4, collide: false, castShadow: false });
    pushBox(root, 12, 0.35, 8, ox, 0.35, oz, mats.matWood, { collide: false });
    pushBox(root, 13.5, 0.45, 9.5, ox, 4.4, oz, matTerracotta);
    for (const px of [-5.2, 5.2]) {
      for (const pz of [-3.2, 3.2]) {
        pushBox(root, 0.35, 4.0, 0.35, ox + px, 2.3, oz + pz, mats.matWood);
      }
    }
    const signTex = tex.makeSignTexture('GARDU PANDANG', 'PEGUNUNGAN NUSANTARA • 360M', '#0f172a', '#f8fafc', '#38bdf8');
    const signM = new THREE.Mesh(
      new THREE.PlaneGeometry(8.5, 2.3),
      new THREE.MeshStandardMaterial({ map: signTex, roughness: 0.35 }),
    );
    signM.rotation.y = Math.PI * 0.5;
    signM.position.set(ox + 10.5, 3.4, oz);
    root.add(signM);
    pushBox(root, 0.3, 2.6, 0.3, ox + 10.5, 1.3, oz, mats.matMetalDark);
    // Scenic interactive bench at the lookout
    interactables.push({
      id: 'mountain_overlook_bench',
      label: 'Istirahat di Gardu Pandang Pegunungan',
      keyHint: 'E',
      kind: 'bench',
      x: ox,
      y: 0.35,
      z: oz - 1.2,
      radius: 3.2,
      facingYaw: 0,
    });
  };
  buildMountainOverlook();

  // Helper to keep instanced natural props strictly off roads, towns, lakes, city center & mountain cores
  const isClearForProp = (x: number, z: number): boolean => {
    if (Math.abs(x) < 1260 && Math.abs(z) < 1260) return false; // Kota Besar core + outer towers
    if (Math.abs(z) < 28 || Math.abs(x) < 28) return false; // Main EW & NS highways
    if (Math.abs(Math.abs(z) - 1400) < 28) return false; // Regional EW highways
    if (Math.abs(Math.abs(z) - 4200) < 28 || Math.abs(Math.abs(x) - 4200) < 28) return false; // Perimeter loop
    if (Math.abs(x + 2800) < 26 || Math.abs(x - 2800) < 26) return false; // Town NS highways
    if (Math.abs(x + 2800) < 180 && Math.abs(z) < 170) return false; // Desa Rimba town
    if (Math.abs(x - 2800) < 180 && Math.abs(z) < 170) return false; // Kota Oasis town
    if (Math.abs(x + 38) < 22 && Math.abs(z + 1560) < 18) return false; // Gardu Pandang
    // Lakes clearance (moved cleanly off NS highways)
    if (Math.hypot((x + 2945) / 86, (z + 265) / 52) < 1.05) return false;
    if (Math.hypot((x - 2945) / 72, (z + 255) / 48) < 1.05) return false;
    if (Math.hypot((x + 148) / 62, (z + 1840) / 46) < 1.05) return false;
    return true;
  };

  // ===========================================================================
  // 7. INSTANCED RAINFOREST TREES (West Hutan Rimba — 1,650 composite trees!)
  // ===========================================================================
  const forestTreeSpots: [number, number, number][] = [];
  for (let i = 0; i < 4200 && forestTreeSpots.length < 1650; i++) {
    const x = -4860 + rng() * 3240; // x in [-4860, -1620]
    const z = -4860 + rng() * 9720;
    if (!isClearForProp(x, z)) continue;
    forestTreeSpots.push([x, z, 0.78 + rng() * 0.95]);
  }
  const treeTrunkGeo = new THREE.CylinderGeometry(0.32, 0.54, 8.6, 6);
  treeTrunkGeo.translate(0, 4.3, 0);
  const canopyGeo = buildCanopyGeometry();

  const fTrunkInst = new THREE.InstancedMesh(treeTrunkGeo, matBark, forestTreeSpots.length);
  const fCanopyInst = new THREE.InstancedMesh(canopyGeo, matFoliageInst, forestTreeSpots.length);
  const greenPalette = [0x1f5229, 0x266331, 0x337130, 0x3e6f28, 0x1a4424, 0x4b772f];
  const colorTmp = new THREE.Color();

  forestTreeSpots.forEach(([x, z, s], i) => {
    dummy.position.set(x, -0.02, z);
    dummy.rotation.set(0, rng() * Math.PI * 2, 0);
    dummy.scale.set(s, s * (0.9 + rng() * 0.35), s);
    dummy.updateMatrix();
    fTrunkInst.setMatrixAt(i, dummy.matrix);
    fCanopyInst.setMatrixAt(i, dummy.matrix);
    colorTmp.setHex(greenPalette[i % greenPalette.length]);
    fCanopyInst.setColorAt(i, colorTmp);
  });
  fTrunkInst.instanceMatrix.needsUpdate = true;
  fCanopyInst.instanceMatrix.needsUpdate = true;
  if (fCanopyInst.instanceColor) fCanopyInst.instanceColor.needsUpdate = true;
  fTrunkInst.computeBoundingSphere();
  fCanopyInst.computeBoundingSphere();
  root.add(fTrunkInst, fCanopyInst);

  // Pine grove accents along northern alpine foothills & forest lake rim
  const pineSpots: [number, number, number][] = [];
  for (let i = 0; i < 1400 && pineSpots.length < 520; i++) {
    let x: number;
    let z: number;
    if (i < 55) {
      // Around relocated Danau Rimba
      x = -2945 + Math.cos(i * 0.55) * (88 + rng() * 38);
      z = -265 + Math.sin(i * 0.55) * (54 + rng() * 28);
    } else if (i < 240) {
      // Foothills of Pegunungan Nusantara flanking the pass
      x = (rng() < 0.5 ? -1 : 1) * (55 + rng() * 1350);
      z = -1460 - rng() * 440;
    } else {
      x = -4820 + rng() * 3200;
      z = -4820 + rng() * 2400;
    }
    if (!isClearForProp(x, z)) continue;
    pineSpots.push([x, z, 0.85 + rng() * 0.9]);
  }
  const pineGeo = buildPineCanopyGeometry();
  const pTrunkInst = new THREE.InstancedMesh(treeTrunkGeo, matBark, pineSpots.length);
  const pCanopyInst = new THREE.InstancedMesh(pineGeo, matFoliageInst, pineSpots.length);
  pineSpots.forEach(([x, z, s], i) => {
    dummy.position.set(x, -0.02, z);
    dummy.rotation.set(0, rng() * Math.PI * 2, 0);
    dummy.scale.setScalar(s);
    dummy.updateMatrix();
    pTrunkInst.setMatrixAt(i, dummy.matrix);
    pCanopyInst.setMatrixAt(i, dummy.matrix);
    colorTmp.setHex(i % 2 === 0 ? 0x1e462d : 0x2c5c34);
    pCanopyInst.setColorAt(i, colorTmp);
  });
  pTrunkInst.instanceMatrix.needsUpdate = true;
  pCanopyInst.instanceMatrix.needsUpdate = true;
  if (pCanopyInst.instanceColor) pCanopyInst.instanceColor.needsUpdate = true;
  pTrunkInst.computeBoundingSphere();
  pCanopyInst.computeBoundingSphere();
  root.add(pTrunkInst, pCanopyInst);

  // ===========================================================================
  // 8. INSTANCED DESERT DUNES, MESAS & SAGUARO CACTI (East Gurun Pasir)
  // ===========================================================================
  const duneSpots: [number, number, number, number][] = [];
  for (let i = 0; i < 600 && duneSpots.length < 130; i++) {
    const x = 1680 + rng() * 3140;
    const z = -4700 + rng() * 9400;
    if (!isClearForProp(x, z)) continue;
    if (Math.abs(x - 2800) < 260 && Math.abs(z) < 340) continue;
    duneSpots.push([x, z, 65 + rng() * 110, 12 + rng() * 24]);
  }
  const duneGeo = new THREE.SphereGeometry(1, 14, 7, 0, Math.PI * 2, 0, Math.PI * 0.5);
  const duneInst = new THREE.InstancedMesh(duneGeo, matDesertSand, duneSpots.length);
  duneSpots.forEach(([x, z, r, h], i) => {
    dummy.position.set(x, -0.2, z);
    dummy.rotation.set(0, rng() * Math.PI * 2, 0);
    dummy.scale.set(r, h, r * (0.55 + rng() * 0.45));
    dummy.updateMatrix();
    duneInst.setMatrixAt(i, dummy.matrix);
  });
  duneInst.instanceMatrix.needsUpdate = true;
  duneInst.computeBoundingSphere();
  root.add(duneInst);

  // Terraced Sandstone Mesas / Buttes
  const mesaSpots: [number, number, number, number][] = [];
  for (let i = 0; i < 200 && mesaSpots.length < 44; i++) {
    const x = 1850 + rng() * 2950;
    const z = -4650 + rng() * 9300;
    if (!isClearForProp(x, z)) continue;
    if (Math.abs(x - 2800) < 340 && Math.abs(z) < 380) continue;
    mesaSpots.push([x, z, 42 + rng() * 75, 32 + rng() * 64]);
  }
  const mesaGeo = buildMesaGeometry();
  const mesaInst = new THREE.InstancedMesh(mesaGeo, matSandstone, mesaSpots.length);
  mesaSpots.forEach(([x, z, r, h], i) => {
    dummy.position.set(x, -0.5, z);
    dummy.rotation.set(0, rng() * Math.PI * 2, 0);
    dummy.scale.set(r, h, r * (0.7 + rng() * 0.45));
    dummy.updateMatrix();
    mesaInst.setMatrixAt(i, dummy.matrix);
  });
  mesaInst.instanceMatrix.needsUpdate = true;
  mesaInst.computeBoundingSphere();
  root.add(mesaInst);

  // Multi-arm Saguaro Cacti
  const cactusSpots: [number, number, number][] = [];
  for (let i = 0; i < 1800 && cactusSpots.length < 620; i++) {
    const x = 1660 + rng() * 3180;
    const z = -4800 + rng() * 9600;
    if (!isClearForProp(x, z)) continue;
    cactusSpots.push([x, z, 0.8 + rng() * 0.85]);
  }
  const cactusGeo = buildSaguaroGeometry();
  const cactusInst = new THREE.InstancedMesh(cactusGeo, matCactus, cactusSpots.length);
  const cactusPalette = [0x466d3d, 0x527a44, 0x3f6336, 0x5f8249];
  cactusSpots.forEach(([x, z, s], i) => {
    dummy.position.set(x, -0.02, z);
    dummy.rotation.set(0, rng() * Math.PI * 2, 0);
    dummy.scale.setScalar(s);
    dummy.updateMatrix();
    cactusInst.setMatrixAt(i, dummy.matrix);
    colorTmp.setHex(cactusPalette[i % cactusPalette.length]);
    cactusInst.setColorAt(i, colorTmp);
  });
  cactusInst.instanceMatrix.needsUpdate = true;
  if (cactusInst.instanceColor) cactusInst.instanceColor.needsUpdate = true;
  cactusInst.computeBoundingSphere();
  root.add(cactusInst);

  // Natural Forest Boulders & Perimeter Mountain/Cliff Ridge at ±4960m (no void cutoff!)
  const boulderSpots: [number, number, number][] = [];
  for (let i = 0; i < 600 && boulderSpots.length < 220; i++) {
    const x = -4820 + rng() * 3200;
    const z = -4820 + rng() * 9640;
    if (!isClearForProp(x, z)) continue;
    boulderSpots.push([x, z, 1.4 + rng() * 3.8]);
  }
  const boulderGeo = new THREE.DodecahedronGeometry(1.0, 0);
  const boulderInst = new THREE.InstancedMesh(boulderGeo, matBoulder, boulderSpots.length);
  boulderSpots.forEach(([x, z, s], i) => {
    dummy.position.set(x, s * 0.35, z);
    dummy.rotation.set(rng() * 0.4, rng() * Math.PI * 2, rng() * 0.4);
    dummy.scale.set(s * 1.2, s * 0.72, s);
    dummy.updateMatrix();
    boulderInst.setMatrixAt(i, dummy.matrix);
  });
  boulderInst.instanceMatrix.needsUpdate = true;
  boulderInst.computeBoundingSphere();
  root.add(boulderInst);

  // Distant horizon mountain ridge ring framing the 10km x 10km world border
  const ridgeCount = 128;
  const ridgeGeo = new THREE.ConeGeometry(1, 1, 7);
  ridgeGeo.translate(0, 0.5, 0);
  const ridgeInst = new THREE.InstancedMesh(ridgeGeo, matFoliageInst, ridgeCount);
  for (let i = 0; i < ridgeCount; i++) {
    const side = Math.floor(i / 32);
    const t = ((i % 32) / 31) * 10000 - 5000;
    const dist = 5080 + rng() * 140;
    const x = side === 0 ? -dist : side === 1 ? dist : t;
    const z = side === 2 ? -dist : side === 3 ? dist : t;
    const h = 110 + rng() * 140;
    const rad = 180 + rng() * 140;
    dummy.position.set(x, -4, z);
    dummy.rotation.set(0, rng() * Math.PI, 0);
    dummy.scale.set(rad, h, rad);
    dummy.updateMatrix();
    ridgeInst.setMatrixAt(i, dummy.matrix);
    if (x < -1400) colorTmp.setHex(0x28452d);
    else if (x > 1400) colorTmp.setHex(0xa87148);
    else colorTmp.setHex(0x4a5568);
    ridgeInst.setColorAt(i, colorTmp);
  }
  ridgeInst.instanceMatrix.needsUpdate = true;
  if (ridgeInst.instanceColor) ridgeInst.instanceColor.needsUpdate = true;
  ridgeInst.computeBoundingSphere();
  root.add(ridgeInst);

  // Regional Street Lamps inside Desa Rimba & Kota Oasis (instanced)
  const townLampSpots: [number, number, number][] = [];
  for (const cx of [-2800, 2800]) {
    for (let dx = -108; dx <= 108; dx += 36) {
      if (Math.abs(dx) < 20) continue; // Keep NS highway intersection completely clear
      townLampSpots.push([cx + dx, -12.6, Math.PI], [cx + dx, 12.6, 0]);
    }
  }
  const lampPoleGeo = new THREE.CylinderGeometry(0.08, 0.13, 6.2, 6);
  lampPoleGeo.translate(0, 3.1, 0);
  const lampCapGeo = new THREE.BoxGeometry(0.55, 0.14, 0.9);
  lampCapGeo.translate(0, 6.1, -0.5);
  const tPoleInst = new THREE.InstancedMesh(lampPoleGeo, mats.matMetalDark, townLampSpots.length);
  const tBulbInst = new THREE.InstancedMesh(lampCapGeo, matLampBulb, townLampSpots.length);
  townLampSpots.forEach(([lx, lz, ry], i) => {
    dummy.position.set(lx, 0.12, lz);
    dummy.rotation.set(0, ry, 0);
    dummy.scale.setScalar(1);
    dummy.updateMatrix();
    tPoleInst.setMatrixAt(i, dummy.matrix);
    tBulbInst.setMatrixAt(i, dummy.matrix);
  });
  tPoleInst.instanceMatrix.needsUpdate = true;
  tBulbInst.instanceMatrix.needsUpdate = true;
  tPoleInst.computeBoundingSphere();
  tBulbInst.computeBoundingSphere();
  root.add(tPoleInst, tBulbInst);

  return {
    root,
    colliders,
    interactables,
    interiorZones,
    interiorGroups,
    streetLightMaterials,
    interiorLights,
  };
}
