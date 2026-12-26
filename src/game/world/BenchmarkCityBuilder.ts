import * as THREE from 'three';
import type { PBRTextureFactory } from '../assets/PBRTextureFactory.ts';
import type { InteractableSpot, InteriorZone, StaticColliderBox } from '../types.ts';
import { buildNusantaraWorldRegions } from './NusantaraWorldRegions.ts';

export interface BenchmarkCityBuildResult {
  root: THREE.Group;
  colliders: StaticColliderBox[];
  interactables: InteractableSpot[];
  interiorZones: InteriorZone[];
  interiorGroups: Map<string, THREE.Group>;
  streetLightMaterials: THREE.MeshStandardMaterial[];
  interiorLights: THREE.PointLight[];
  trafficLightHeads: {
    red: THREE.MeshStandardMaterial;
    yellow: THREE.MeshStandardMaterial;
    green: THREE.MeshStandardMaterial;
    phaseOffset: number;
  }[];
  fountainWater?: THREE.Mesh;
  helipadBeacon?: THREE.MeshStandardMaterial;
  curtainEmissiveMaterials: THREE.MeshStandardMaterial[];
}

function addTiledUV2(geo: THREE.BufferGeometry): void {
  if (geo.attributes.uv && !geo.attributes.uv2) {
    geo.setAttribute('uv2', geo.attributes.uv);
  }
}

function scaledBoxGeometry(w: number, h: number, d: number, tileSize = 4): THREE.BoxGeometry {
  const g = new THREE.BoxGeometry(w, h, d);
  const uv = g.attributes.uv;
  // Face ordering in BoxGeometry: +X, -X, +Y, -Y, +Z, -Z (4 verts per face)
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

/**
 * Constructs the 250m x 250m Downtown Nusantara Benchmark District:
 * - Wide 4-lane boulevard with granite curbs, zebra crossings, live traffic lights, InstancedMesh lamps & royal palms
 * - Central fountain roundabout plaza with monument
 * - Walkable RS Nusantara (NW), Polres Metro (NE), Bank Nusantara (SW), Ruko/Kafe + Hero Showroom (SE)
 * - Every building features recessed glass curtain walls, vertical architectural fins, overhangs, balconies,
 *   rooftop equipment, and direct seamless walkable interiors (zero plain boxes).
 */
export function buildBenchmarkCity(tex: PBRTextureFactory): BenchmarkCityBuildResult {
  const root = new THREE.Group();
  root.name = 'DowntownBenchmarkDistrict';

  const colliders: StaticColliderBox[] = [];
  const interactables: InteractableSpot[] = [];
  const interiorZones: InteriorZone[] = [];
  const interiorGroups = new Map<string, THREE.Group>();
  const streetLightMaterials: THREE.MeshStandardMaterial[] = [];
  const interiorLights: THREE.PointLight[] = [];
  const curtainEmissiveMaterials: THREE.MeshStandardMaterial[] = [];
  const trafficLightHeads: BenchmarkCityBuildResult['trafficLightHeads'] = [];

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

  // Shared PBR Materials (auto-upgraded asynchronously to real 6-channel photographic PBR maps)
  const asphaltSet = tex.getAsphalt();
  const matAsphalt = new THREE.MeshStandardMaterial({
    map: asphaltSet.map,
    normalMap: asphaltSet.normalMap,
    normalScale: new THREE.Vector2(1.35, 1.35),
    roughnessMap: asphaltSet.roughnessMap,
    aoMap: asphaltSet.aoMap,
    aoMapIntensity: 0.78,
    roughness: 1.0,
    metalness: 0.04,
  });
  tex.bindPhotoMaterial('asphalt', matAsphalt);

  const sidewalkSet = tex.getSidewalk();
  const matSidewalk = new THREE.MeshStandardMaterial({
    map: sidewalkSet.map,
    normalMap: sidewalkSet.normalMap,
    normalScale: new THREE.Vector2(1.15, 1.15),
    roughnessMap: sidewalkSet.roughnessMap,
    aoMap: sidewalkSet.aoMap,
    aoMapIntensity: 0.78,
    roughness: 1.0,
    metalness: 0.05,
  });
  tex.bindPhotoMaterial('sidewalk', matSidewalk);

  const grassSet = tex.getGrass();
  const matGrass = new THREE.MeshStandardMaterial({
    map: grassSet.map,
    normalMap: grassSet.normalMap,
    roughnessMap: grassSet.roughnessMap,
    aoMap: grassSet.aoMap,
    roughness: 1.0,
    metalness: 0.0,
  });

  const concreteWhite = tex.getConcrete(0xe8e5de);
  const matConcreteLight = new THREE.MeshStandardMaterial({
    map: concreteWhite.map,
    normalMap: concreteWhite.normalMap,
    normalScale: new THREE.Vector2(1.1, 1.1),
    roughnessMap: concreteWhite.roughnessMap,
    aoMap: concreteWhite.aoMap,
    aoMapIntensity: 0.85,
    roughness: 1.0,
    metalness: 0.05,
  });
  tex.bindPhotoMaterial('concrete', matConcreteLight);

  const concreteSlate = tex.getConcrete(0x4b5563);
  const matConcreteDark = new THREE.MeshStandardMaterial({
    map: concreteSlate.map,
    normalMap: concreteSlate.normalMap,
    roughnessMap: concreteSlate.roughnessMap,
    aoMap: concreteSlate.aoMap,
    aoMapIntensity: 0.85,
    roughness: 1.0,
    metalness: 0.12,
  });

  const concreteWarm = tex.getConcrete(0xc7b9a4);
  const matConcreteSand = new THREE.MeshStandardMaterial({
    map: concreteWarm.map,
    normalMap: concreteWarm.normalMap,
    normalScale: new THREE.Vector2(1.05, 1.05),
    roughnessMap: concreteWarm.roughnessMap,
    aoMap: concreteWarm.aoMap,
    aoMapIntensity: 0.82,
    roughness: 1.0,
    metalness: 0.06,
  });
  tex.bindPhotoMaterial('travertine', matConcreteSand);

  const marbleSet = tex.getMarbleLobby();
  const matMarble = new THREE.MeshStandardMaterial({
    map: marbleSet.map,
    normalMap: marbleSet.normalMap,
    roughnessMap: marbleSet.roughnessMap,
    roughness: 0.9,
    metalness: 0.08,
    envMapIntensity: 0.78,
  });

  const woodSet = tex.getWoodSlat();
  const matWood = new THREE.MeshStandardMaterial({
    map: woodSet.map,
    normalMap: woodSet.normalMap,
    normalScale: new THREE.Vector2(1.25, 1.25),
    roughnessMap: woodSet.roughnessMap,
    aoMap: woodSet.aoMap,
    aoMapIntensity: 0.88,
    roughness: 0.95,
    metalness: 0.05,
  });
  tex.bindPhotoMaterial('teak', matWood);

  const matMetalDark = new THREE.MeshStandardMaterial({
    color: 0x1e242c,
    roughness: 0.34,
    metalness: 0.88,
  });
  const matSteel = new THREE.MeshStandardMaterial({
    color: 0x9aa4b2,
    roughness: 0.24,
    metalness: 0.94,
  });
  const matPoliceBlue = new THREE.MeshStandardMaterial({
    color: 0x1d4ed8,
    roughness: 0.42,
    metalness: 0.25,
  });
  const matHospitalTeal = new THREE.MeshStandardMaterial({
    color: 0x0d9488,
    roughness: 0.42,
    metalness: 0.18,
  });
  const matBankGold = new THREE.MeshStandardMaterial({
    color: 0xb48a3e,
    roughness: 0.28,
    metalness: 0.92,
  });
  const matGlassReal = new THREE.MeshPhysicalMaterial({
    color: 0xd9edf7,
    metalness: 0.0,
    roughness: 0.06,
    transmission: 0.72,
    thickness: 0.15,
    ior: 1.5,
    transparent: true,
    opacity: 0.55,
    envMapIntensity: 0.85,
  });

  const curtainHospital = tex.getCurtainWallTexture(0x6c9cb5);
  const matCurtainHospital = new THREE.MeshStandardMaterial({
    map: curtainHospital.map,
    roughnessMap: curtainHospital.roughnessMap,
    emissiveMap: curtainHospital.emissiveMap,
    emissive: new THREE.Color(0xffffff),
    emissiveIntensity: 0.0,
    roughness: 1.0,
    metalness: 0.45,
    envMapIntensity: 0.8,
  });
  curtainEmissiveMaterials.push(matCurtainHospital);

  const curtainCivic = tex.getCurtainWallTexture(0x3a5473);
  const matCurtainCivic = new THREE.MeshStandardMaterial({
    map: curtainCivic.map,
    roughnessMap: curtainCivic.roughnessMap,
    emissiveMap: curtainCivic.emissiveMap,
    emissive: new THREE.Color(0xffffff),
    emissiveIntensity: 0.0,
    roughness: 1.0,
    metalness: 0.55,
    envMapIntensity: 0.8,
  });
  curtainEmissiveMaterials.push(matCurtainCivic);

  const matRoadLineWhite = new THREE.MeshStandardMaterial({
    color: 0xe5e7eb,
    roughness: 0.65,
    metalness: 0.02,
    polygonOffset: true,
    polygonOffsetFactor: -1,
  });
  const matRoadLineYellow = new THREE.MeshStandardMaterial({
    color: 0xeab308,
    roughness: 0.65,
    metalness: 0.02,
    polygonOffset: true,
    polygonOffsetFactor: -1,
  });

  // ===========================================================================
  // 1. TERRAIN, 4-LANE BOULEVARD ROADS, SIDEWALKS & MARKINGS
  // ===========================================================================
  const groundGeo = new THREE.PlaneGeometry(760, 760);
  const gUv = groundGeo.attributes.uv;
  for (let i = 0; i < gUv.count; i++) {
    gUv.setXY(i, gUv.getX(i) * 86, gUv.getY(i) * 86);
  }
  addTiledUV2(groundGeo);
  const ground = new THREE.Mesh(groundGeo, matGrass);
  ground.rotation.x = -Math.PI * 0.5;
  ground.position.y = -0.02;
  ground.receiveShadow = true;
  root.add(ground);

  // Main East-West & North-South grand boulevards (width 20m, spanning 700m across expanded city)
  const addRoadPlane = (w: number, d: number, x: number, z: number, tileU: number, tileV: number) => {
    const geo = new THREE.PlaneGeometry(w, d);
    const uv = geo.attributes.uv;
    for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * tileU, uv.getY(i) * tileV);
    addTiledUV2(geo);
    const m = new THREE.Mesh(geo, matAsphalt);
    m.rotation.x = -Math.PI * 0.5;
    m.position.set(x, 0.008, z);
    m.receiveShadow = true;
    root.add(m);
  };
  addRoadPlane(700, 20, 0, 0, 70, 2);
  addRoadPlane(20, 700, 0, 0, 2, 70);
  // Inner ring connector avenues
  addRoadPlane(620, 14, 0, -86, 62, 1.4);
  addRoadPlane(620, 14, 0, 86, 62, 1.4);
  addRoadPlane(14, 620, -98, 0, 1.4, 62);
  addRoadPlane(14, 620, 98, 0, 1.4, 62);
  // Mid-city boulevard ring (±195m)
  addRoadPlane(620, 16, 0, -195, 62, 1.6);
  addRoadPlane(620, 16, 0, 195, 62, 1.6);
  addRoadPlane(16, 620, -195, 0, 1.6, 62);
  addRoadPlane(16, 620, 195, 0, 1.6, 62);
  // Outer perimeter ring highway (±300m)
  addRoadPlane(620, 16, 0, -300, 62, 1.6);
  addRoadPlane(620, 16, 0, 300, 62, 1.6);
  addRoadPlane(16, 620, -300, 0, 1.6, 62);
  addRoadPlane(16, 620, 300, 0, 1.6, 62);

  // Sidewalk quadrants (raised 0.16m with granite bevel curbs)
  const quadrantCoords: [number, number, number, number][] = [
    [-51, -46, 76, 66], // NW: RS Nusantara
    [51, -46, 76, 66],  // NE: Polres Metro
    [-51, 46, 76, 66],  // SW: Bank Nusantara
    [51, 46, 76, 66],   // SE: Ruko/Kafe + Hero Showroom
  ];
  for (const [qx, qz, qw, qd] of quadrantCoords) {
    pushBox(root, qw, 0.16, qd, qx, 0.08, qz, matSidewalk, { tile: 5, castShadow: false });
  }

  // Road Markings — lane dashes & yellow double center lines along full expanded boulevards (instanced for speed)
  const dashCoordsEW: number[] = [];
  const dashCoordsNS: number[] = [];
  for (let p = -316; p <= 316; p += 10) {
    if (Math.abs(p) < 15 || Math.abs(Math.abs(p) - 98) < 9 || Math.abs(Math.abs(p) - 195) < 10 || Math.abs(Math.abs(p) - 300) < 10) {
      continue;
    }
    dashCoordsEW.push(p);
  }
  for (let p = -316; p <= 316; p += 10) {
    if (Math.abs(p) < 15 || Math.abs(Math.abs(p) - 86) < 9 || Math.abs(Math.abs(p) - 195) < 10 || Math.abs(Math.abs(p) - 300) < 10) {
      continue;
    }
    dashCoordsNS.push(p);
  }
  const mkDummy = new THREE.Object3D();
  const yGeoEW = new THREE.PlaneGeometry(5.5, 0.18);
  const yInstEW = new THREE.InstancedMesh(yGeoEW, matRoadLineYellow, dashCoordsEW.length * 2);
  const wGeoEW = new THREE.PlaneGeometry(3.8, 0.16);
  const wInstEW = new THREE.InstancedMesh(wGeoEW, matRoadLineWhite, dashCoordsEW.length * 2);
  let idxY = 0;
  let idxW = 0;
  for (const p of dashCoordsEW) {
    for (const z of [-0.22, 0.22]) {
      mkDummy.position.set(p, 0.02, z);
      mkDummy.rotation.set(-Math.PI * 0.5, 0, 0);
      mkDummy.updateMatrix();
      yInstEW.setMatrixAt(idxY++, mkDummy.matrix);
    }
    for (const z of [-5.2, 5.2]) {
      mkDummy.position.set(p, 0.02, z);
      mkDummy.rotation.set(-Math.PI * 0.5, 0, 0);
      mkDummy.updateMatrix();
      wInstEW.setMatrixAt(idxW++, mkDummy.matrix);
    }
  }
  yInstEW.instanceMatrix.needsUpdate = true;
  wInstEW.instanceMatrix.needsUpdate = true;
  yInstEW.computeBoundingSphere();
  wInstEW.computeBoundingSphere();
  root.add(yInstEW, wInstEW);

  const yGeoNS = new THREE.PlaneGeometry(0.18, 5.5);
  const yInstNS = new THREE.InstancedMesh(yGeoNS, matRoadLineYellow, dashCoordsNS.length * 2);
  const wGeoNS = new THREE.PlaneGeometry(0.16, 3.8);
  const wInstNS = new THREE.InstancedMesh(wGeoNS, matRoadLineWhite, dashCoordsNS.length * 2);
  idxY = 0;
  idxW = 0;
  for (const p of dashCoordsNS) {
    for (const x of [-0.22, 0.22]) {
      mkDummy.position.set(x, 0.02, p);
      mkDummy.rotation.set(-Math.PI * 0.5, 0, 0);
      mkDummy.updateMatrix();
      yInstNS.setMatrixAt(idxY++, mkDummy.matrix);
    }
    for (const x of [-5.2, 5.2]) {
      mkDummy.position.set(x, 0.02, p);
      mkDummy.rotation.set(-Math.PI * 0.5, 0, 0);
      mkDummy.updateMatrix();
      wInstNS.setMatrixAt(idxW++, mkDummy.matrix);
    }
  }
  yInstNS.instanceMatrix.needsUpdate = true;
  wInstNS.instanceMatrix.needsUpdate = true;
  yInstNS.computeBoundingSphere();
  wInstNS.computeBoundingSphere();
  root.add(yInstNS, wInstNS);

  // Zebra crossings on all 4 arms of the central intersection
  const addZebra = (x: number, z: number, horizontal: boolean) => {
    for (let i = -3; i <= 3; i++) {
      const geo = horizontal
        ? new THREE.PlaneGeometry(3.2, 0.72)
        : new THREE.PlaneGeometry(0.72, 3.2);
      const stripe = new THREE.Mesh(geo, matRoadLineWhite);
      stripe.rotation.x = -Math.PI * 0.5;
      stripe.position.set(
        horizontal ? x : x + i * 2.2,
        0.022,
        horizontal ? z + i * 2.2 : z,
      );
      root.add(stripe);
    }
  };
  addZebra(13.5, 0, true);
  addZebra(-13.5, 0, true);
  addZebra(0, 13.5, false);
  addZebra(0, -13.5, false);

  // ===========================================================================
  // 2. CENTRAL PLAZA MONUMENT & ROUNDABOUT FOUNTAIN (offset to South median node)
  // ===========================================================================
  const plazaGroup = new THREE.Group();
  plazaGroup.position.set(0, 0, 0);
  // Corner Pocket Park Fountain right on SE/SW plaza promenade (x=-22, z=24) so intersection stays drivable!
  const fountainPos = new THREE.Vector3(-22, 0.16, 22);
  const fBase = new THREE.Mesh(new THREE.CylinderGeometry(4.4, 4.8, 0.65, 24), matConcreteSand);
  fBase.position.set(fountainPos.x, fountainPos.y + 0.32, fountainPos.z);
  fBase.castShadow = true;
  fBase.receiveShadow = true;
  plazaGroup.add(fBase);
  colliders.push({ hx: 4.5, hy: 0.4, hz: 4.5, x: fountainPos.x, y: fountainPos.y + 0.4, z: fountainPos.z });

  const fWaterMat = new THREE.MeshPhysicalMaterial({
    color: 0x0e7490,
    roughness: 0.05,
    metalness: 0.1,
    transmission: 0.65,
    ior: 1.33,
    transparent: true,
    opacity: 0.85,
    envMapIntensity: 0.85,
  });
  const fountainWater = new THREE.Mesh(new THREE.CylinderGeometry(3.85, 3.85, 0.12, 24), fWaterMat);
  fountainWater.position.set(fountainPos.x, fountainPos.y + 0.56, fountainPos.z);
  plazaGroup.add(fountainWater);

  // Obelisk Monument inside fountain
  const obPed = new THREE.Mesh(new THREE.CylinderGeometry(0.95, 1.3, 1.4, 8), matConcreteLight);
  obPed.position.set(fountainPos.x, fountainPos.y + 1.15, fountainPos.z);
  obPed.castShadow = true;
  plazaGroup.add(obPed);

  const obSpire = new THREE.Mesh(new THREE.ConeGeometry(0.62, 5.2, 4), matBankGold);
  obSpire.rotation.y = Math.PI * 0.25;
  obSpire.position.set(fountainPos.x, fountainPos.y + 4.4, fountainPos.z);
  obSpire.castShadow = true;
  plazaGroup.add(obSpire);

  root.add(plazaGroup);

  // ===========================================================================
  // 3. LIVE TRAFFIC LIGHTS (4 corners)
  // ===========================================================================
  const tlCorners: [number, number, number, number][] = [
    [12.2, 12.2, -Math.PI * 0.75, 0],
    [-12.2, -12.2, Math.PI * 0.25, 0],
    [12.2, -12.2, -Math.PI * 0.25, 1],
    [-12.2, 12.2, Math.PI * 0.75, 1],
  ];
  for (const [tx, tz, ry, phaseOffset] of tlCorners) {
    const g = new THREE.Group();
    g.position.set(tx, 0.16, tz);
    g.rotation.y = ry;
    const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.14, 5.6, 10), matMetalDark);
    pole.position.y = 2.8;
    pole.castShadow = true;
    g.add(pole);

    const arm = new THREE.Mesh(new THREE.BoxGeometry(0.12, 0.14, 3.8), matMetalDark);
    arm.position.set(0, 5.45, 1.8);
    g.add(arm);

    const box = new THREE.Mesh(new THREE.BoxGeometry(0.42, 1.05, 0.34), matMetalDark);
    box.position.set(0, 5.05, 3.5);
    g.add(box);

    const red = new THREE.MeshStandardMaterial({ color: 0x3f1010, emissive: 0xff2222, emissiveIntensity: 0.1 });
    const yellow = new THREE.MeshStandardMaterial({ color: 0x3f3210, emissive: 0xffc400, emissiveIntensity: 0.1 });
    const green = new THREE.MeshStandardMaterial({ color: 0x0f3b1e, emissive: 0x22ff77, emissiveIntensity: 0.1 });

    const rLens = new THREE.Mesh(new THREE.CircleGeometry(0.12, 12), red);
    rLens.position.set(0, 5.36, 3.68);
    g.add(rLens);
    const yLens = new THREE.Mesh(new THREE.CircleGeometry(0.12, 12), yellow);
    yLens.position.set(0, 5.05, 3.68);
    g.add(yLens);
    const gLens = new THREE.Mesh(new THREE.CircleGeometry(0.12, 12), green);
    gLens.position.set(0, 4.74, 3.68);
    g.add(gLens);

    trafficLightHeads.push({ red, yellow, green, phaseOffset });
    root.add(g);
  }

  // ===========================================================================
  // 4. INSTANCED STREET LAMPS & BOLLARDS (Low Draw Calls)
  // ===========================================================================
  const lampPositions: [number, number, number][] = [];
  for (let p = -286; p <= 286; p += 26) {
    if (Math.abs(p) < 15 || Math.abs(Math.abs(p) - 98) < 10 || Math.abs(Math.abs(p) - 195) < 11) continue;
    lampPositions.push([p, 11.4, 0], [p, -11.4, Math.PI]);
  }
  for (let p = -286; p <= 286; p += 26) {
    if (Math.abs(p) < 15 || Math.abs(Math.abs(p) - 86) < 10 || Math.abs(Math.abs(p) - 195) < 11) continue;
    lampPositions.push([11.4, p, -Math.PI * 0.5], [-11.4, p, Math.PI * 0.5]);
  }
  const lampPoleGeo = new THREE.CylinderGeometry(0.08, 0.13, 6.4, 8);
  lampPoleGeo.translate(0, 3.2, 0);
  const lampArmGeo = new THREE.BoxGeometry(0.1, 0.1, 1.9);
  lampArmGeo.translate(0, 6.28, -0.85);
  const lampCapGeo = new THREE.BoxGeometry(0.5, 0.12, 0.85);
  lampCapGeo.translate(0, 6.22, -1.55);

  const poleInst = new THREE.InstancedMesh(lampPoleGeo, matMetalDark, lampPositions.length);
  const armInst = new THREE.InstancedMesh(lampArmGeo, matMetalDark, lampPositions.length);
  const bulbMat = new THREE.MeshStandardMaterial({
    color: 0xe5e7eb,
    emissive: 0xffd28a,
    emissiveIntensity: 0.0,
    roughness: 0.28,
  });
  streetLightMaterials.push(bulbMat);
  const bulbInst = new THREE.InstancedMesh(lampCapGeo, bulbMat, lampPositions.length);
  poleInst.castShadow = true;

  const dummy = new THREE.Object3D();
  lampPositions.forEach(([x, z, ry], i) => {
    dummy.position.set(x, 0.16, z);
    dummy.rotation.set(0, ry, 0);
    dummy.scale.setScalar(1);
    dummy.updateMatrix();
    poleInst.setMatrixAt(i, dummy.matrix);
    armInst.setMatrixAt(i, dummy.matrix);
    bulbInst.setMatrixAt(i, dummy.matrix);
  });
  poleInst.instanceMatrix.needsUpdate = true;
  armInst.instanceMatrix.needsUpdate = true;
  bulbInst.instanceMatrix.needsUpdate = true;
  poleInst.computeBoundingSphere();
  armInst.computeBoundingSphere();
  bulbInst.computeBoundingSphere();
  root.add(poleInst, armInst, bulbInst);

  // ===========================================================================
  // 5. INSTANCED TROPICAL ROYAL PALM TREES (Alpha-tested curved fronds — NO spheres/cones!)
  // ===========================================================================
  const palmSpots: [number, number][] = [
    [-16, -24], [-16, -42], [-16, -62], [-16, -118], [-16, -152], [-16, -228], [-16, -264],
    [16, -24], [16, -42], [16, -62], [16, -118], [16, -152], [16, -228], [16, -264],
    [-16, 38], [-16, 62], [-16, 118], [-16, 152], [-16, 228], [-16, 264],
    [16, 38], [16, 62], [16, 118], [16, 152], [16, 228], [16, 264],
    [-34, -14], [-58, -14], [-126, -14], [-162, -14], [-228, -14], [-268, -14],
    [34, -14], [58, -14], [126, -14], [162, -14], [228, -14], [268, -14],
    [-34, 14], [-58, 14], [-126, 14], [-162, 14], [-228, 14], [-268, 14],
    [34, 14], [58, 14], [126, 14], [162, 14], [228, 14], [268, 14],
  ];
  const trunkMat = new THREE.MeshStandardMaterial({
    color: 0x7c7062,
    roughness: 0.9,
    metalness: 0.0,
  });
  const trunkCurve = new THREE.CatmullRomCurve3([
    new THREE.Vector3(0, 0, 0),
    new THREE.Vector3(0.22, 2.8, 0.1),
    new THREE.Vector3(-0.08, 5.8, 0.16),
    new THREE.Vector3(0.14, 8.1, -0.05),
  ]);
  const trunkGeo = new THREE.TubeGeometry(trunkCurve, 10, 0.24, 7, false);
  const trunkInst = new THREE.InstancedMesh(trunkGeo, trunkMat, palmSpots.length);
  trunkInst.castShadow = true;
  trunkInst.receiveShadow = true;

  const { map: frondMap, alphaMap: frondAlpha } = tex.getPalmFrondTexture();
  const frondMat = new THREE.MeshStandardMaterial({
    map: frondMap,
    alphaMap: frondAlpha,
    alphaTest: 0.42,
    side: THREE.DoubleSide,
    roughness: 0.65,
    metalness: 0.0,
  });
  // Curved arched palm frond geometry
  const frondGeo = new THREE.PlaneGeometry(1.45, 4.1, 3, 6);
  frondGeo.translate(0, 2.05, 0);
  const fPos = frondGeo.attributes.position;
  for (let i = 0; i < fPos.count; i++) {
    const py = fPos.getY(i);
    const px = fPos.getX(i);
    const t = py / 4.1;
    // Droop outward naturally + V-channel crease along leaflets
    fPos.setZ(i, Math.sin(t * Math.PI * 0.65) * 0.9 - Math.abs(px) * 0.18);
    fPos.setY(i, Math.sin(t * Math.PI * 0.72) * 1.45 + py * 0.35 - t * t * 1.35);
  }
  frondGeo.computeVertexNormals();

  const frondsPerTree = 10;
  const frondInst = new THREE.InstancedMesh(frondGeo, frondMat, palmSpots.length * frondsPerTree);
  frondInst.castShadow = false;

  let fIdx = 0;
  palmSpots.forEach(([x, z], i) => {
    const scale = 0.85 + ((i * 17) % 10) * 0.04;
    const rotY = (i * 2.13) % (Math.PI * 2);
    dummy.position.set(x, 0.16, z);
    dummy.rotation.set(0, rotY, 0);
    dummy.scale.setScalar(scale);
    dummy.updateMatrix();
    trunkInst.setMatrixAt(i, dummy.matrix);

    const topLocal = new THREE.Vector3(0.14, 8.0, -0.05).multiplyScalar(scale);
    topLocal.applyAxisAngle(new THREE.Vector3(0, 1, 0), rotY);
    for (let k = 0; k < frondsPerTree; k++) {
      const fYaw = (k / frondsPerTree) * Math.PI * 2 + (i % 3) * 0.25;
      const pitch = k % 2 === 0 ? 0.45 : 0.92;
      dummy.position.set(x + topLocal.x, 0.16 + topLocal.y, z + topLocal.z);
      dummy.rotation.set(pitch, fYaw, 0);
      dummy.scale.setScalar(scale * (k % 2 === 0 ? 1.05 : 0.86));
      dummy.updateMatrix();
      frondInst.setMatrixAt(fIdx++, dummy.matrix);
    }
  });
  trunkInst.instanceMatrix.needsUpdate = true;
  frondInst.instanceMatrix.needsUpdate = true;
  trunkInst.computeBoundingSphere();
  frondInst.computeBoundingSphere();
  root.add(trunkInst, frondInst);

  // ===========================================================================
  // 6. CIVIC BUILDING 1: RS NUSANTARA (NW Quadrant — Walkable Interior + Helipad)
  // Center: x = -50, z = -48, Entrance facing South (+Z)
  // ===========================================================================
  const buildHospital = () => {
    const hx = -50;
    const hz = -48;
    const w = 36;
    const d = 24;
    const gH = 4.8; // Ground floor ceiling height (walkable!)
    const floorY = 0.16;

    const grp = new THREE.Group();
    root.add(grp);

    // Ground floor marble slab
    pushBox(grp, w, 0.12, d, hx, floorY + 0.06, hz, matMarble, { tile: 3, collide: false, castShadow: false });

    // Exterior ground-floor walls WITH WIDE 6m WALKABLE ENTRANCE on South (+Z)
    pushBox(grp, w, gH, 0.6, hx, floorY + gH * 0.5, hz - d * 0.5, matConcreteLight); // Back (North)
    pushBox(grp, 0.6, gH, d, hx - w * 0.5, floorY + gH * 0.5, hz, matConcreteLight); // Left
    pushBox(grp, 0.6, gH, d, hx + w * 0.5, floorY + gH * 0.5, hz, matConcreteLight); // Right
    // Front walls flanking 6m open doorway
    pushBox(grp, 14, gH, 0.6, hx - 11, floorY + gH * 0.5, hz + d * 0.5, matConcreteLight);
    pushBox(grp, 14, gH, 0.6, hx + 11, floorY + gH * 0.5, hz + d * 0.5, matConcreteLight);
    pushBox(grp, 8, 1.3, 0.6, hx, floorY + gH - 0.65, hz + d * 0.5, matConcreteLight);
    // Sliding glass look doors (open wide visual)
    pushBox(grp, 1.4, 3.4, 0.1, hx - 3.6, floorY + 1.7, hz + d * 0.5 + 0.15, matGlassReal, { collide: false, castShadow: false });
    pushBox(grp, 1.4, 3.4, 0.1, hx + 3.6, floorY + 1.7, hz + d * 0.5 + 0.15, matGlassReal, { collide: false, castShadow: false });

    // Emergency IGD Canopy Overhang + Pillars
    pushBox(grp, 15, 0.55, 8.5, hx, floorY + 4.2, hz + d * 0.5 + 4.0, matConcreteLight);
    pushBox(grp, 15.2, 0.25, 0.35, hx, floorY + 4.3, hz + d * 0.5 + 8.15, matHospitalTeal, { collide: false });
    pushBox(grp, 0.55, 4.2, 0.55, hx - 6.4, floorY + 2.1, hz + d * 0.5 + 7.4, matSteel);
    pushBox(grp, 0.55, 4.2, 0.55, hx + 6.4, floorY + 2.1, hz + d * 0.5 + 7.4, matSteel);

    // Signage
    const signTex = tex.makeSignTexture('RS NUSANTARA', 'IGD 24 JAM • RAWAT INAP', '#0f172a', '#f8fafc', '#14b8a6');
    const signMesh = new THREE.Mesh(
      new THREE.PlaneGeometry(10.5, 3.0),
      new THREE.MeshStandardMaterial({ map: signTex, roughness: 0.35, emissive: 0x0d9488, emissiveIntensity: 0.04 }),
    );
    signMesh.position.set(hx, floorY + 5.7, hz + d * 0.5 + 0.52);
    grp.add(signMesh);

    // Upper tower (3 stories recessed glass curtain wall + concrete vertical fins & balconies)
    pushBox(grp, w + 1.2, 0.65, d + 1.2, hx, floorY + gH + 0.32, hz, matConcreteLight);
    const towerH = 14.5;
    const towerY = floorY + gH + 0.65 + towerH * 0.5;
    pushBox(grp, w - 2.0, towerH, d - 2.0, hx, towerY, hz, matCurtainHospital, { tile: 8 });
    // Architectural concrete slab bands (floors 2, 3, 4) & vertical fins
    for (let fl = 0; fl < 3; fl++) {
      const fy = floorY + gH + 4.9 + fl * 4.7;
      pushBox(grp, w + 0.4, 0.48, d + 0.4, hx, fy, hz, matConcreteLight, { collide: false });
      // Front glass balconies
      for (const bx of [-10.5, 10.5]) {
        pushBox(grp, 8.2, 0.25, 1.8, hx + bx, fy + 0.1, hz + d * 0.5 - 0.1, matConcreteLight, { collide: false });
        pushBox(grp, 8.2, 1.0, 0.1, hx + bx, fy + 0.65, hz + d * 0.5 + 0.72, matGlassReal, { collide: false, castShadow: false });
      }
    }
    for (let fx = -14; fx <= 14; fx += 7) {
      pushBox(grp, 0.45, towerH, 1.2, hx + fx, towerY, hz + d * 0.5 - 0.7, matConcreteLight, { collide: false });
      pushBox(grp, 0.52, towerH, 0.35, hx + fx, towerY, hz + d * 0.5 - 0.05, matWood, { collide: false });
    }
    // Red Medical Cross emblem on upper facade
    const crossMat = new THREE.MeshStandardMaterial({ color: 0xdc2626, emissive: 0xdc2626, emissiveIntensity: 0.14, roughness: 0.35 });
    pushBox(grp, 3.6, 1.05, 0.3, hx, towerY + 2.4, hz + d * 0.5 + 0.2, crossMat, { collide: false });
    pushBox(grp, 1.05, 3.6, 0.3, hx, towerY + 2.4, hz + d * 0.5 + 0.2, crossMat, { collide: false });

    // Rooftop Helipad & HVAC units
    const roofY = floorY + gH + 0.65 + towerH;
    const heliPad = new THREE.Mesh(new THREE.CylinderGeometry(5.5, 5.5, 0.22, 24), matConcreteDark);
    heliPad.position.set(hx + 8, roofY + 0.35, hz);
    grp.add(heliPad);
    const heliRing = new THREE.Mesh(
      new THREE.RingGeometry(4.1, 4.6, 28),
      new THREE.MeshStandardMaterial({ color: 0xdcb418, roughness: 0.78, metalness: 0.0, side: THREE.DoubleSide }),
    );
    heliRing.rotation.x = -Math.PI * 0.5;
    heliRing.position.set(hx + 8, roofY + 0.48, hz);
    grp.add(heliRing);
    const beaconMat = new THREE.MeshStandardMaterial({ color: 0xff4444, emissive: 0xff2222, emissiveIntensity: 0.8 });
    const beacon = new THREE.Mesh(new THREE.SphereGeometry(0.26, 10, 10), beaconMat);
    beacon.position.set(hx - 14, roofY + 1.8, hz - 8);
    grp.add(beacon);
    pushBox(grp, 4.5, 1.6, 3.2, hx - 9, roofY + 0.9, hz - 3, matConcreteDark, { collide: false });

    // Walkable Interior Furniture (occluded when player is far outside)
    const intGrp = new THREE.Group();
    grp.add(intGrp);
    interiorGroups.set('hospital', intGrp);
    interiorZones.push({
      id: 'hospital',
      name: 'RS Nusantara (Lobby & IGD)',
      minX: hx - w * 0.5 + 0.5,
      maxX: hx + w * 0.5 - 0.5,
      minZ: hz - d * 0.5 + 0.5,
      maxZ: hz + d * 0.5 - 0.5,
      maxY: floorY + gH,
      exposureOffset: 0.25,
    });

    // Reception desk + Wood accent wall
    pushBox(intGrp, 8.5, 1.05, 1.2, hx, floorY + 0.62, hz - 3.0, matMarble);
    pushBox(intGrp, 8.7, 0.14, 1.35, hx, floorY + 1.18, hz - 3.0, matHospitalTeal, { collide: false });
    pushBox(intGrp, 10.0, gH - 0.3, 0.25, hx, floorY + gH * 0.5, hz - 11.4, matWood, { collide: false });

    // Nurse Duty Locker Desk (East side)
    pushBox(intGrp, 3.2, 1.8, 0.7, hx + 13.5, floorY + 0.95, hz - 9.2, matHospitalTeal);
    // Triage Beds (West bay)
    for (let b = 0; b < 3; b++) {
      const bx = hx - 12.0;
      const bz = hz - 6.5 + b * 4.8;
      pushBox(intGrp, 2.6, 0.62, 1.2, bx, floorY + 0.42, bz, matSteel);
      pushBox(intGrp, 2.45, 0.22, 1.1, bx, floorY + 0.82, bz, matConcreteLight, { collide: false });
    }
    const hLight = new THREE.PointLight(0xeefaff, 3.2, 28, 1.6);
    hLight.position.set(hx, floorY + 4.0, hz + 1.5);
    intGrp.add(hLight);
    interiorLights.push(hLight);

    interactables.push(
      {
        id: 'nurse_duty',
        label: 'Loker Tugas Perawat (On/Off Duty)',
        keyHint: 'E',
        kind: 'nurse_duty',
        x: hx + 13.5,
        y: floorY,
        z: hz - 6.8,
        radius: 3.0,
      },
      {
        id: 'triage_bed_1',
        label: 'Area Triage IGD Pasien',
        keyHint: 'E',
        kind: 'triage_bed',
        x: hx - 9.5,
        y: floorY,
        z: hz - 2.0,
        radius: 3.0,
      },
    );

    return beaconMat;
  };
  const helipadBeacon = buildHospital();

  // ===========================================================================
  // 7. CIVIC BUILDING 2: POLRES METRO (NE Quadrant — Walkable Interior + Cells)
  // Center: x = 50, z = -48, Entrance facing South (+Z)
  // ===========================================================================
  const buildPolice = () => {
    const px = 50;
    const pz = -48;
    const w = 34;
    const d = 24;
    const gH = 4.9;
    const floorY = 0.16;

    const grp = new THREE.Group();
    root.add(grp);

    pushBox(grp, w, 0.12, d, px, floorY + 0.06, pz, matMarble, { tile: 3, collide: false, castShadow: false });
    // Perimeter walls with 6m wide entrance on South (+Z)
    pushBox(grp, w, gH, 0.6, px, floorY + gH * 0.5, pz - d * 0.5, matConcreteDark);
    pushBox(grp, 0.6, gH, d, px - w * 0.5, floorY + gH * 0.5, pz, matConcreteDark);
    pushBox(grp, 0.6, gH, d, px + w * 0.5, floorY + gH * 0.5, pz, matConcreteDark);
    pushBox(grp, 13, gH, 0.6, px - 10.5, floorY + gH * 0.5, pz + d * 0.5, matConcreteDark);
    pushBox(grp, 13, gH, 0.6, px + 10.5, floorY + gH * 0.5, pz + d * 0.5, matConcreteDark);
    pushBox(grp, 8, 1.3, 0.6, px, floorY + gH - 0.65, pz + d * 0.5, matConcreteDark);

    // Civic portico colonnade & blue stripe
    pushBox(grp, 16, 0.65, 5.2, px, floorY + 4.9, pz + d * 0.5 + 2.3, matConcreteLight);
    pushBox(grp, 16.2, 0.35, 0.35, px, floorY + 5.15, pz + d * 0.5 + 4.8, matPoliceBlue, { collide: false });
    for (const cx of [-6.8, -3.2, 3.2, 6.8]) {
      pushBox(grp, 0.72, 4.9, 0.72, px + cx, floorY + 2.45, pz + d * 0.5 + 4.2, matConcreteLight);
    }

    const signTex = tex.makeSignTexture('POLRES METRO', 'PELAYANAN & PATROLI NUSANTARA', '#0b1528', '#f8fafc', '#3b82f6');
    const signMesh = new THREE.Mesh(
      new THREE.PlaneGeometry(10.5, 3.0),
      new THREE.MeshStandardMaterial({ map: signTex, roughness: 0.35, emissive: 0x1d4ed8, emissiveIntensity: 0.04 }),
    );
    signMesh.position.set(px, floorY + 6.7, pz + d * 0.5 + 0.52);
    grp.add(signMesh);

    // Upper 2 stories civic headquarters with recessed blue glass
    const topH = 10.0;
    const topY = floorY + gH + 0.4 + topH * 0.5;
    pushBox(grp, w + 0.8, 0.55, d + 0.8, px, floorY + gH + 0.25, pz, matConcreteLight);
    pushBox(grp, w - 1.6, topH, d - 1.6, px, topY, pz, matCurtainCivic, { tile: 7 });
    pushBox(grp, w + 0.6, 0.9, d + 0.6, px, floorY + gH + 0.5 + topH, pz, matConcreteDark, { collide: false });
    for (let fx = -12; fx <= 12; fx += 6) {
      pushBox(grp, 0.65, topH, 1.3, px + fx, topY, pz + d * 0.5 - 0.55, matConcreteLight, { collide: false });
    }
    pushBox(grp, w + 0.8, 0.4, 0.4, px, floorY + gH + 0.4 + topH, pz + d * 0.5 + 0.22, matPoliceBlue, { collide: false });

    // Walkable Interior
    const intGrp = new THREE.Group();
    grp.add(intGrp);
    interiorGroups.set('police', intGrp);
    interiorZones.push({
      id: 'police',
      name: 'Polres Metro (SPKT & Loker)',
      minX: px - w * 0.5 + 0.5,
      maxX: px + w * 0.5 - 0.5,
      minZ: pz - d * 0.5 + 0.5,
      maxZ: pz + d * 0.5 - 0.5,
      maxY: floorY + gH,
      exposureOffset: 0.2,
    });

    // Front SPKT desk
    pushBox(intGrp, 7.6, 1.05, 1.15, px, floorY + 0.6, pz - 1.2, matConcreteDark);
    pushBox(intGrp, 7.75, 0.14, 1.3, px, floorY + 1.15, pz - 1.2, matPoliceBlue, { collide: false });
    // Locker & Armory Duty Station (West wall)
    pushBox(intGrp, 0.75, 2.2, 5.8, px - 14.5, floorY + 1.15, pz - 4.0, matPoliceBlue);
    // Holding Cell bars (East back corner)
    for (let i = 0; i < 10; i++) {
      const bar = new THREE.Mesh(new THREE.CylinderGeometry(0.04, 0.04, gH - 0.4, 6), matSteel);
      bar.position.set(px + 6.5 + i * 0.88, floorY + (gH - 0.4) * 0.5, pz - 4.5);
      intGrp.add(bar);
    }
    colliders.push({ hx: 4.5, hy: 2.0, hz: 0.15, x: px + 10.5, y: floorY + 2.0, z: pz - 4.5 });

    const pLight = new THREE.PointLight(0xe0edff, 3.0, 26, 1.6);
    pLight.position.set(px, floorY + 4.1, pz + 1.5);
    intGrp.add(pLight);
    interiorLights.push(pLight);

    interactables.push({
      id: 'police_duty',
      label: 'Loker Seragam Polisi (On/Off Duty)',
      keyHint: 'E',
      kind: 'police_duty',
      x: px - 12.2,
      y: floorY,
      z: pz - 4.0,
      radius: 3.0,
    });
  };
  buildPolice();

  // ===========================================================================
  // 8. CIVIC BUILDING 3: BANK NUSANTARA (SW Quadrant — Marble Hall + Vault)
  // Center: x = -50, z = 48, Entrance facing North (-Z)
  // ===========================================================================
  const buildBank = () => {
    const bx = -50;
    const bz = 48;
    const w = 32;
    const d = 22;
    const gH = 5.4;
    const floorY = 0.16;

    const grp = new THREE.Group();
    root.add(grp);

    pushBox(grp, w, 0.12, d, bx, floorY + 0.06, bz, matMarble, { tile: 2.5, collide: false, castShadow: false });
    // Walls with 6.5m entrance facing North (-Z toward main boulevard)
    pushBox(grp, w, gH, 0.65, bx, floorY + gH * 0.5, bz + d * 0.5, matConcreteSand);
    pushBox(grp, 0.65, gH, d, bx - w * 0.5, floorY + gH * 0.5, bz, matConcreteSand);
    pushBox(grp, 0.65, gH, d, bx + w * 0.5, floorY + gH * 0.5, bz, matConcreteSand);
    pushBox(grp, 12.2, gH, 0.65, bx - 9.9, floorY + gH * 0.5, bz - d * 0.5, matConcreteSand);
    pushBox(grp, 12.2, gH, 0.65, bx + 9.9, floorY + gH * 0.5, bz - d * 0.5, matConcreteSand);
    pushBox(grp, 7.6, 1.4, 0.65, bx, floorY + gH - 0.7, bz - d * 0.5, matConcreteSand);

    // Grand fluted columns, travertine plinths & bronze cornice
    for (let cx = -12; cx <= 12; cx += 6) {
      if (Math.abs(cx) < 2) continue;
      const col = new THREE.Mesh(new THREE.CylinderGeometry(0.58, 0.68, gH + 1.0, 18), matConcreteSand);
      col.position.set(bx + cx, floorY + (gH + 1.0) * 0.5, bz - d * 0.5 - 2.6);
      col.castShadow = true;
      col.receiveShadow = true;
      grp.add(col);
      pushBox(grp, 1.6, 0.45, 1.6, bx + cx, floorY + 0.25, bz - d * 0.5 - 2.6, matConcreteSand, { collide: false });
      pushBox(grp, 1.5, 0.35, 1.5, bx + cx, floorY + gH + 0.95, bz - d * 0.5 - 2.6, matBankGold, { collide: false });
      colliders.push({ hx: 0.65, hy: 3.2, hz: 0.65, x: bx + cx, y: floorY + 3.2, z: bz - d * 0.5 - 2.6 });
    }
    pushBox(grp, w + 1.2, 1.05, 5.4, bx, floorY + gH + 0.9, bz - d * 0.5 - 1.6, matConcreteSand);
    pushBox(grp, w + 1.4, 0.28, 0.35, bx, floorY + gH + 1.38, bz - d * 0.5 - 4.25, matBankGold, { collide: false });

    // Monumental office crown
    const upH = 9.0;
    pushBox(grp, w - 1.4, upH, d - 1.4, bx, floorY + gH + 1.0 + upH * 0.5, bz, matCurtainCivic, { tile: 6 });
    pushBox(grp, w + 0.8, 1.1, d + 0.8, bx, floorY + gH + 1.0 + upH + 0.4, bz, matConcreteSand, { collide: false });

    const signTex = tex.makeSignTexture('BANK NUSANTARA', 'PRIVATE WEALTH & VAULT', '#1c1917', '#fef3c7', '#d97706');
    const signMesh = new THREE.Mesh(
      new THREE.PlaneGeometry(10.5, 3.0),
      new THREE.MeshStandardMaterial({ map: signTex, roughness: 0.3 }),
    );
    signMesh.rotation.y = Math.PI;
    signMesh.position.set(bx, floorY + gH + 2.7, bz - d * 0.5 - 0.72);
    grp.add(signMesh);

    // Interior Teller Hall & Vault Door
    const intGrp = new THREE.Group();
    grp.add(intGrp);
    interiorGroups.set('bank', intGrp);
    interiorZones.push({
      id: 'bank',
      name: 'Bank Nusantara (Aula Utama)',
      minX: bx - w * 0.5 + 0.5,
      maxX: bx + w * 0.5 - 0.5,
      minZ: bz - d * 0.5 + 0.5,
      maxZ: bz + d * 0.5 - 0.5,
      maxY: floorY + gH,
      exposureOffset: 0.25,
    });

    // Teller counter with glass divider
    pushBox(intGrp, 12, 1.05, 1.0, bx, floorY + 0.6, bz + 3.2, matWood);
    pushBox(intGrp, 12, 1.1, 0.1, bx, floorY + 1.65, bz + 3.2, matGlassReal, { collide: false, castShadow: false });
    // Circular steel Vault Door
    const vaultFrame = new THREE.Mesh(new THREE.CylinderGeometry(1.8, 1.8, 0.45, 24), matSteel);
    vaultFrame.rotation.x = Math.PI * 0.5;
    vaultFrame.position.set(bx, floorY + 2.1, bz + d * 0.5 - 0.5);
    intGrp.add(vaultFrame);
    const vaultWheel = new THREE.Mesh(new THREE.TorusGeometry(0.55, 0.08, 8, 18), matBankGold);
    vaultWheel.position.set(bx, floorY + 2.1, bz + d * 0.5 - 0.76);
    intGrp.add(vaultWheel);

    // ATM Kiosk outside entrance
    pushBox(grp, 0.9, 1.85, 0.65, bx + 9.2, floorY + 0.95, bz - d * 0.5 - 0.55, matMetalDark);
    const atmScreen = new THREE.Mesh(
      new THREE.PlaneGeometry(0.55, 0.42),
      new THREE.MeshBasicMaterial({ color: 0x2898c8 }),
    );
    atmScreen.rotation.y = Math.PI;
    atmScreen.position.set(bx + 9.2, floorY + 1.28, bz - d * 0.5 - 0.89);
    grp.add(atmScreen);

    const bLight = new THREE.PointLight(0xfff1d6, 3.2, 26, 1.6);
    bLight.position.set(bx, floorY + 4.4, bz);
    intGrp.add(bLight);
    interiorLights.push(bLight);

    interactables.push(
      {
        id: 'bank_teller',
        label: 'Teller Bank Nusantara (Setor / Tarik)',
        keyHint: 'E',
        kind: 'bank_teller',
        x: bx,
        y: floorY,
        z: bz + 1.2,
        radius: 3.4,
      },
      {
        id: 'atm_bank',
        label: 'ATM Bank Nusantara',
        keyHint: 'E',
        kind: 'atm',
        x: bx + 9.2,
        y: floorY,
        z: bz - d * 0.5 - 2.0,
        radius: 2.5,
      },
    );
  };
  buildBank();

  // ===========================================================================
  // 9. SE QUADRANT: RUKO KAFE TERAS + GLASS HERO VEHICLE SHOWROOM
  // ===========================================================================
  const buildShowroomAndCafe = () => {
    const sx = 50;
    const sz = 46;
    const grp = new THREE.Group();
    root.add(grp);

    // Modern Showroom backdrop & cantilevered canopy
    pushBox(grp, 26, 6.4, 0.65, sx, 3.36, sz + 8, matConcreteDark);
    pushBox(grp, 0.65, 6.4, 18, sx + 13, 3.36, sz - 1, matConcreteDark);
    pushBox(grp, 27, 0.75, 19, sx, 6.8, sz - 1, matConcreteDark);
    pushBox(grp, 27.2, 0.25, 19.2, sx, 7.15, sz - 1, matWood, { collide: false });
    pushBox(grp, 25, 0.14, 17, sx, 0.23, sz - 1, matMarble, { tile: 3, collide: false });

    // Glowing overhead softbox lighting strips inside showroom
    const stripMat = new THREE.MeshStandardMaterial({
      color: 0xdce4ee,
      emissive: 0xe2ecfa,
      emissiveIntensity: 0.42,
      roughness: 0.4,
    });
    for (let i = -2; i <= 2; i++) {
      const strip = new THREE.Mesh(new THREE.PlaneGeometry(18, 0.55), stripMat);
      strip.rotation.x = Math.PI * 0.5;
      strip.position.set(sx, 6.38, sz - 1 + i * 3.0);
      grp.add(strip);
    }

    const showSign = tex.makeSignTexture('NUSANTARA MOTORS', 'BENCHMARK SHOWROOM • GT-R SERIES', '#0f172a', '#f8fafc', '#ef4444');
    const signM = new THREE.Mesh(
      new THREE.PlaneGeometry(10.5, 3.0),
      new THREE.MeshStandardMaterial({ map: showSign, roughness: 0.25 }),
    );
    signM.rotation.y = Math.PI;
    signM.position.set(sx, 8.6, sz - 10.6);
    grp.add(signM);

    // Cafe bench outside near intersection promenade (interactive Sit spot!)
    pushBox(grp, 2.6, 0.45, 0.7, 23, 0.39, 32, matWood);
    pushBox(grp, 2.6, 0.5, 0.12, 23, 0.78, 32.3, matWood, { collide: false });
    interactables.push({
      id: 'cafe_bench',
      label: 'Duduk Santai di Bangku Plaza',
      keyHint: 'E',
      kind: 'bench',
      x: 23,
      y: 0.16,
      z: 31.3,
      radius: 2.3,
      facingYaw: Math.PI,
    });
  };
  buildShowroomAndCafe();

  // Add Police Patrol Checkpoints across the boulevard
  interactables.push(
    {
      id: 'patrol_1',
      label: 'Checkpoint Patroli Simpang Utara',
      keyHint: 'E',
      kind: 'patrol_point',
      x: 16,
      y: 0.16,
      z: -28,
      radius: 3.6,
    },
    {
      id: 'patrol_2',
      label: 'Checkpoint Patroli Bank Nusantara',
      keyHint: 'E',
      kind: 'patrol_point',
      x: -28,
      y: 0.16,
      z: 18,
      radius: 3.6,
    },
  );

  // Expanded Outer City Districts & High-Rise Skyline Blocks (built with colliders & sidewalk pads)
  const buildDistrictBlock = (
    bx: number,
    bz: number,
    bw: number,
    bh: number,
    bd: number,
    mat: THREE.Material,
  ) => {
    pushBox(root, bw + 6, 0.16, bd + 6, bx, 0.08, bz, matSidewalk, { tile: 5, collide: false, castShadow: false });
    pushBox(root, bw, bh, bd, bx, bh * 0.5, bz, mat, { tile: 8 });
    pushBox(root, bw + 0.9, 1.1, bd + 0.9, bx, bh + 0.55, bz, matConcreteDark, { collide: false });
  };

  // Ring 1 outer blocks (between ±108m and ±185m avenues)
  const ring1Blocks: [number, number, number, number, number, number][] = [
    [-146, -140, 26, 38, 24, 0],
    [-146, -44, 24, 26, 30, 1],
    [-146, 44, 24, 34, 28, 0],
    [-146, 140, 28, 28, 26, 2],
    [146, -140, 26, 44, 26, 0],
    [146, -44, 24, 32, 30, 2],
    [146, 44, 26, 24, 28, 1],
    [146, 140, 28, 42, 26, 0],
    [-50, -140, 32, 36, 24, 0],
    [50, -140, 30, 48, 24, 2],
    [-50, 140, 30, 32, 26, 1],
    [50, 140, 32, 40, 24, 0],
  ];
  // Ring 2 metropolitan towers (between ±206m and ±290m outer highway loop)
  const ring2Blocks: [number, number, number, number, number, number][] = [
    [-248, -248, 30, 56, 28, 0],
    [-248, -140, 28, 34, 32, 2],
    [-248, -46, 28, 46, 30, 0],
    [-248, 46, 26, 38, 30, 1],
    [-248, 140, 30, 30, 32, 2],
    [-248, 248, 30, 52, 28, 0],
    [248, -248, 30, 62, 28, 0],
    [248, -140, 28, 42, 32, 1],
    [248, -46, 28, 50, 30, 0],
    [248, 46, 26, 36, 30, 2],
    [248, 140, 30, 44, 32, 0],
    [248, 248, 30, 48, 28, 2],
    [-146, -248, 32, 44, 28, 2],
    [-50, -248, 34, 66, 26, 0],
    [50, -248, 32, 54, 28, 0],
    [146, -248, 30, 40, 28, 1],
    [-146, 248, 32, 36, 28, 1],
    [-50, 248, 34, 52, 26, 0],
    [50, 248, 32, 44, 28, 2],
    [146, 248, 30, 58, 28, 0],
  ];
  const blockMats = [matCurtainCivic, matConcreteSand, matCurtainHospital];
  for (const [bx, bz, bw, bh, bd, mi] of [...ring1Blocks, ...ring2Blocks]) {
    buildDistrictBlock(bx, bz, bw, bh, bd, blockMats[mi] ?? matCurtainCivic);
  }

  // Far horizon silhouette towers outside the outer ring highway (±340m)
  const skylineSpots: [number, number, number, number, number][] = [
    [-345, -240, 28, 72, 28],
    [-345, -60, 26, 58, 30],
    [-345, 130, 28, 64, 28],
    [345, -210, 28, 68, 28],
    [345, -20, 26, 78, 32],
    [345, 180, 28, 56, 28],
    [-210, -345, 34, 70, 24],
    [0, -345, 42, 86, 26],
    [210, -345, 32, 62, 24],
    [-180, 345, 34, 60, 24],
    [30, 345, 40, 74, 24],
    [230, 345, 30, 58, 24],
  ];
  for (const [bx, bz, bw, bh, bd] of skylineSpots) {
    pushBox(root, bw, bh, bd, bx, bh * 0.5, bz, matCurtainCivic, { tile: 9, collide: false });
    pushBox(root, bw + 1.0, 1.4, bd + 1.0, bx, bh + 0.7, bz, matConcreteDark, { collide: false });
  }

  // Attach the full 10,000m x 10,000m three-biome world (Hutan Rimba, Kota Besar expansion, Gurun Oasis)
  const regions = buildNusantaraWorldRegions(tex, {
    matAsphalt,
    matSidewalk,
    matGrass,
    matConcreteLight,
    matConcreteDark,
    matConcreteSand,
    matMarble,
    matWood,
    matMetalDark,
    matSteel,
    matHospitalTeal,
    matBankGold,
    matGlassReal,
    matCurtainHospital,
    matCurtainCivic,
    matRoadLineWhite,
    matRoadLineYellow,
  });
  root.add(regions.root);
  colliders.push(...regions.colliders);
  interactables.push(...regions.interactables);
  interiorZones.push(...regions.interiorZones);
  regions.interiorGroups.forEach((grp, id) => interiorGroups.set(id, grp));
  streetLightMaterials.push(...regions.streetLightMaterials);
  interiorLights.push(...regions.interiorLights);

  return {
    root,
    colliders,
    interactables,
    interiorZones,
    interiorGroups,
    streetLightMaterials,
    interiorLights,
    trafficLightHeads,
    fountainWater,
    helipadBeacon,
    curtainEmissiveMaterials,
  };
}
