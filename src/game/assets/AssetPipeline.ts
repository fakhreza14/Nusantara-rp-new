import * as THREE from 'three';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { DRACOLoader } from 'three/examples/jsm/loaders/DRACOLoader.js';
import { KTX2Loader } from 'three/examples/jsm/loaders/KTX2Loader.js';

export interface GLBValidationReport {
  fileName: string;
  triangleCount: number;
  meshCount: number;
  materialCount: number;
  hasUV1: boolean;
  hasUV2: boolean;
  hasNormals: boolean;
  hasPBRNormalMap: boolean;
  hasPBRRoughnessMap: boolean;
  hasPBRMetalnessMap: boolean;
  hasSkinnedMesh: boolean;
  boneCount: number;
  animationClipCount: number;
  checks: { label: string; status: 'pass' | 'warn' | 'fail'; detail: string }[];
}

export interface LoadedGLBAsset {
  scene: THREE.Group;
  animations: THREE.AnimationClip[];
  triangleCount: number;
  meshNames: string[];
  lod: THREE.LOD;
  report: GLBValidationReport;
}

/**
 * Production GLTF/GLB importer & strict PBR compatibility validator for Meshy 7
 * & GPT Image 2.5 exports. Verifies UV1/UV2, normals, PBR channels, triangle budget,
 * and skeletal bone rigging on import.
 */
export class AssetPipeline {
  private gltfLoader: GLTFLoader;
  private dracoLoader: DRACOLoader;
  private ktx2Loader: KTX2Loader;
  private maxAnisotropy: number;

  constructor(renderer: THREE.WebGLRenderer) {
    this.maxAnisotropy = Math.min(16, renderer.capabilities.getMaxAnisotropy());
    this.gltfLoader = new GLTFLoader();

    this.dracoLoader = new DRACOLoader();
    this.dracoLoader.setDecoderPath('https://www.gstatic.com/draco/versioned/decoders/1.5.7/');
    this.gltfLoader.setDRACOLoader(this.dracoLoader);

    this.ktx2Loader = new KTX2Loader();
    this.ktx2Loader.setTranscoderPath('https://cdn.jsdelivr.net/npm/three@0.187.0/examples/jsm/libs/basis/');
    this.ktx2Loader.detectSupport(renderer);
    this.gltfLoader.setKTX2Loader(this.ktx2Loader);
  }

  async loadCustomGLB(
    source: File | string,
    options?: {
      targetMaxDim?: number;
      groundAtZero?: boolean;
      category?: 'vehicle' | 'character';
      bypassCache?: boolean;
    },
  ): Promise<LoadedGLBAsset> {
    const fileName = typeof source === 'string' ? source.split('/').pop() || source : source.name;

    const url = typeof source === 'string' ? source : URL.createObjectURL(source);
    try {
      const gltf = await new Promise<{ scene: THREE.Group; animations: THREE.AnimationClip[] }>(
        (resolve, reject) => {
          this.gltfLoader.load(
            url,
            (res) => resolve(res),
            undefined,
            (err) => reject(err),
          );
        },
      );

      const root = gltf.scene;
      let triCount = 0;
      let meshCount = 0;
      const meshNames: string[] = [];
      const matSet = new Set<THREE.Material>();
      let hasUV1 = true;
      let hasUV2 = false;
      let hasNormals = true;
      let hasPBRNormalMap = false;
      let hasPBRRoughnessMap = false;
      let hasPBRMetalnessMap = false;
      let hasSkinnedMesh = false;
      let boneCount = 0;

      root.traverse((obj) => {
        if ((obj as THREE.SkinnedMesh).isSkinnedMesh) {
          hasSkinnedMesh = true;
          boneCount = Math.max(boneCount, (obj as THREE.SkinnedMesh).skeleton?.bones.length ?? 0);
        }
        if ((obj as THREE.Mesh).isMesh) {
          meshCount++;
          const mesh = obj as THREE.Mesh;
          meshNames.push(mesh.name || 'UnnamedMesh');
          mesh.castShadow = true;
          mesh.receiveShadow = true;

          const idx = mesh.geometry.index;
          if (idx) triCount += Math.floor(idx.count / 3);
          else if (mesh.geometry.attributes.position) {
            triCount += Math.floor(mesh.geometry.attributes.position.count / 3);
          }

          if (!mesh.geometry.attributes.uv) hasUV1 = false;
          if (!mesh.geometry.attributes.normal) hasNormals = false;
          if (mesh.geometry.attributes.uv2) {
            hasUV2 = true;
          } else if (mesh.geometry.attributes.uv) {
            // Auto-mirror UV1 -> UV2 so AO maps remain supported cleanly
            mesh.geometry.setAttribute('uv2', mesh.geometry.attributes.uv);
            hasUV2 = true;
          }

          const mats = Array.isArray(mesh.material) ? mesh.material : [mesh.material];
          mats.forEach((m) => {
            if (!m) return;
            matSet.add(m);
            const std = m as THREE.MeshStandardMaterial;
            if (std.map) {
              std.map.anisotropy = this.maxAnisotropy;
              std.map.colorSpace = THREE.SRGBColorSpace;
            }
            if (std.normalMap) {
              std.normalMap.anisotropy = this.maxAnisotropy;
              hasPBRNormalMap = true;
            }
            if (std.roughnessMap) {
              std.roughnessMap.anisotropy = this.maxAnisotropy;
              hasPBRRoughnessMap = true;
            }
            if (std.metalnessMap) {
              std.metalnessMap.anisotropy = this.maxAnisotropy;
              hasPBRMetalnessMap = true;
            }
            std.envMapIntensity = 0.72;
            if (options?.category === 'character' && !std.roughnessMap && std.roughness > 0.88) {
              std.roughness = 0.74;
            }
            const matName = (m.name || '').toLowerCase();
            if (matName === 'shadow') {
              mesh.visible = false;
              return;
            }
            const isLightMat = /(light|headlight|taillight|brake|blinker|indicator|signal|turn|drl|led|lamp|neon|siren|screen|display|emissive)/i.test(
              matName,
            );
            if (!isLightMat && std.emissive && std.emissiveIntensity > 0) {
              std.emissiveIntensity = 0;
            }
          });
        }
      });

      const budgetMax = options?.category === 'character' ? 45000 : 85000;
      const checks: GLBValidationReport['checks'] = [
        {
          label: 'UV1 & UV2 (AO)',
          status: hasUV1 && hasUV2 ? 'pass' : hasUV1 ? 'warn' : 'fail',
          detail: hasUV1 ? (hasUV2 ? 'UV1 + UV2 lengkap' : 'UV2 otomatis disalin dari UV1') : 'UV tidak ditemukan',
        },
        {
          label: 'Surface Normals',
          status: hasNormals ? 'pass' : 'fail',
          detail: hasNormals ? 'Normals valid' : 'Normals hilang',
        },
        {
          label: 'PBR Maps (Normal/Rough/Metal)',
          status:
            hasPBRNormalMap && hasPBRRoughnessMap && hasPBRMetalnessMap
              ? 'pass'
              : hasPBRNormalMap || hasPBRRoughnessMap
                ? 'warn'
                : 'fail',
          detail: `N:${hasPBRNormalMap ? '✓' : '×'} R:${hasPBRRoughnessMap ? '✓' : '×'} M:${hasPBRMetalnessMap ? '✓' : '×'}`,
        },
        {
          label: 'Anggaran Segitiga LOD0',
          status: triCount <= budgetMax ? 'pass' : triCount <= budgetMax * 1.5 ? 'warn' : 'fail',
          detail: `${triCount.toLocaleString()} / max ${budgetMax.toLocaleString()}`,
        },
      ];
      if (options?.category === 'character') {
        const animLabel =
          gltf.animations.length > 0
            ? `${gltf.animations.length} clip`
            : 'auto-anim aktif';
        checks.push({
          label: 'Skeletal Rigging',
          status: hasSkinnedMesh && boneCount >= 18 ? 'pass' : hasSkinnedMesh ? 'warn' : 'fail',
          detail: hasSkinnedMesh ? `${boneCount} bones, ${animLabel}` : 'Tidak ada SkinnedMesh',
        });
      }

      const report: GLBValidationReport = {
        fileName,
        triangleCount: triCount,
        meshCount,
        materialCount: matSet.size,
        hasUV1,
        hasUV2,
        hasNormals,
        hasPBRNormalMap,
        hasPBRRoughnessMap,
        hasPBRMetalnessMap,
        hasSkinnedMesh,
        boneCount,
        animationClipCount: gltf.animations.length,
        checks,
      };

      const finalScene =
        options?.category === 'character'
          ? this.normalizeCharacterOrientationAndBounds(root, options.targetMaxDim, Boolean(options.groundAtZero))
          : this.normalizeGenericBounds(root, options?.targetMaxDim, Boolean(options?.groundAtZero));

      finalScene.traverse((obj) => {
        if (!(obj as THREE.Mesh).isMesh) return;
        const mesh = obj as THREE.Mesh;
        mesh.castShadow = true;
        mesh.receiveShadow = true;
        if ((mesh as THREE.SkinnedMesh).isSkinnedMesh) {
          mesh.frustumCulled = false;
        }
      });

      const lod = new THREE.LOD();
      lod.addLevel(finalScene, 0);

      const loaded: LoadedGLBAsset = {
        scene: finalScene,
        animations: gltf.animations || [],
        triangleCount: triCount,
        meshNames,
        lod,
        report,
      };

      return loaded;
    } finally {
      if (typeof source !== 'string') {
        URL.revokeObjectURL(url);
      }
    }
  }

  private computeVisibleBounds(root: THREE.Object3D): THREE.Box3 {
    const box = new THREE.Box3();
    const tmp = new THREE.Box3();
    root.updateMatrixWorld(true);
    root.traverse((obj) => {
      if (!(obj as THREE.Mesh).isMesh) return;
      const mesh = obj as THREE.Mesh;
      if (!mesh.visible) return;
      const mats = Array.isArray(mesh.material) ? mesh.material : [mesh.material];
      if (mats.some((m) => (m?.name || '').toLowerCase() === 'shadow')) return;
      if (mesh.geometry) {
        mesh.geometry.computeBoundingBox();
        if (mesh.geometry.boundingBox) {
          tmp.copy(mesh.geometry.boundingBox).applyMatrix4(mesh.matrixWorld);
          box.union(tmp);
        }
      }
    });
    return box;
  }

  private normalizeGenericBounds(
    root: THREE.Group,
    targetMaxDim?: number,
    groundAtZero = false,
  ): THREE.Group {
    root.updateMatrixWorld(true);
    const box = this.computeVisibleBounds(root);
    const fallbackBox = box.isEmpty() ? new THREE.Box3().setFromObject(root) : box;
    const size = fallbackBox.getSize(new THREE.Vector3());
    const maxDim = Math.max(size.x, size.y, size.z, 0.001);
    if (targetMaxDim) {
      const scale = targetMaxDim / maxDim;
      root.scale.setScalar(scale);
      root.updateMatrixWorld(true);
    }
    if (groundAtZero) {
      const b2raw = this.computeVisibleBounds(root);
      const b2 = b2raw.isEmpty() ? new THREE.Box3().setFromObject(root) : b2raw;
      const center = b2.getCenter(new THREE.Vector3());
      root.position.x -= center.x;
      root.position.z -= center.z;
      root.position.y -= b2.min.y;
      root.updateMatrixWorld(true);
    }
    return root;
  }

  /**
   * Ensures rigged characters exported as Z-up (e.g. Sketchfab Ready Player Me)
   * or facing -Z always return inside an identity-rotation Y-up, +Z-forward group,
   * scaled by standing height (not T-pose arm span) with feet flush at Y=0.
   */
  private normalizeCharacterOrientationAndBounds(
    rawRoot: THREE.Group,
    targetHeight?: number,
    groundAtZero = true,
  ): THREE.Group {
    const container = new THREE.Group();
    container.name = 'NormalizedCharacterRoot';
    const yawPivot = new THREE.Group();
    yawPivot.name = 'CharacterYawPivot';
    container.add(yawPivot);
    yawPivot.add(rawRoot);
    container.updateMatrixWorld(true);

    const boneCandidates: THREE.Object3D[] = [];
    rawRoot.traverse((obj) => {
      if ((obj as THREE.Bone).isBone) boneCandidates.push(obj);
    });
    if (boneCandidates.length === 0) {
      rawRoot.traverse((obj) => {
        if (obj.name) boneCandidates.push(obj);
      });
    }
    const findBone = (rx: RegExp): THREE.Object3D | undefined =>
      boneCandidates.find((b) => rx.test(b.name || ''));

    const hips = findBone(/(?:^|[:_])hips(?:_\d+)?$/i);
    const headTop = findBone(/(?:^|[:_])headtop_?end(?:_\d+)?$/i);
    const head = findBone(/(?:^|[:_])head(?:_\d+)?$/i);
    const leftEye = findBone(/(?:^|[:_])lefteye(?:_\d+)?$/i);
    const rightEye = findBone(/(?:^|[:_])righteye(?:_\d+)?$/i);
    const leftFoot = findBone(/(?:^|[:_])leftfoot(?:_\d+)?$/i);
    const rightFoot = findBone(/(?:^|[:_])rightfoot(?:_\d+)?$/i);
    const leftToe = findBone(/(?:^|[:_])lefttoebase(?:_\d+)?$/i);
    const rightToe = findBone(/(?:^|[:_])righttoebase(?:_\d+)?$/i);

    const pA = new THREE.Vector3();
    const pB = new THREE.Vector3();

    // 1. Detect skeleton up-axis (Z-up / X-up -> Y-up)
    const upVec = new THREE.Vector3(0, 1, 0);
    if (hips && (headTop || head)) {
      hips.getWorldPosition(pA);
      (headTop || head)!.getWorldPosition(pB);
      upVec.subVectors(pB, pA);
    } else if (hips && (leftFoot || rightFoot)) {
      (leftFoot || rightFoot)!.getWorldPosition(pA);
      hips.getWorldPosition(pB);
      upVec.subVectors(pB, pA);
    }

    if (upVec.lengthSq() > 1e-4) {
      if (Math.abs(upVec.z) > Math.abs(upVec.y) * 1.15 && Math.abs(upVec.z) > Math.abs(upVec.x) * 1.15) {
        rawRoot.rotation.x = upVec.z > 0 ? -Math.PI / 2 : Math.PI / 2;
      } else if (Math.abs(upVec.x) > Math.abs(upVec.y) * 1.15 && Math.abs(upVec.x) > Math.abs(upVec.z) * 1.15) {
        rawRoot.rotation.z = upVec.x > 0 ? Math.PI / 2 : -Math.PI / 2;
      }
    }
    container.updateMatrixWorld(true);

    // 2. Detect facing direction (-Z -> +Z forward to match CharacterSystem yaw convention)
    const fwdVec = new THREE.Vector3();
    let hasFwd = false;
    if (head && leftEye && rightEye) {
      head.getWorldPosition(pA);
      leftEye.getWorldPosition(pB);
      const pR = new THREE.Vector3();
      rightEye.getWorldPosition(pR);
      fwdVec.copy(pB).add(pR).multiplyScalar(0.5).sub(pA);
      hasFwd = true;
    } else if ((leftToe && leftFoot) || (rightToe && rightFoot)) {
      const f = leftToe && leftFoot ? leftFoot : rightFoot!;
      const t = leftToe && leftFoot ? leftToe : rightToe!;
      f.getWorldPosition(pA);
      t.getWorldPosition(pB);
      fwdVec.subVectors(pB, pA);
      hasFwd = true;
    }
    if (hasFwd && Math.abs(fwdVec.z) > Math.abs(fwdVec.x) * 0.4 && fwdVec.z < -0.02) {
      yawPivot.rotation.y = Math.PI;
    }
    container.updateMatrixWorld(true);

    // 3. Recompute skinned mesh bounding boxes after orientation fix
    const updateSkinnedBounds = () => {
      container.updateMatrixWorld(true);
      container.traverse((obj) => {
        if ((obj as THREE.SkinnedMesh).isSkinnedMesh) {
          const sm = obj as THREE.SkinnedMesh;
          sm.skeleton?.update();
          sm.computeBoundingBox();
        }
      });
    };

    updateSkinnedBounds();
    const box1 = new THREE.Box3().setFromObject(container);
    const size1 = box1.getSize(new THREE.Vector3());

    // Prefer true standing height (head/top to lowest foot/toe) so T-pose arm span doesn't shrink the character
    let measuredHeight = size1.y;
    const footNodes = [leftToe, rightToe, leftFoot, rightFoot].filter(Boolean) as THREE.Object3D[];
    if ((headTop || head) && footNodes.length > 0) {
      let minFootY = Infinity;
      for (const fn of footNodes) {
        fn.getWorldPosition(pA);
        if (pA.y < minFootY) minFootY = pA.y;
      }
      (headTop || head)!.getWorldPosition(pB);
      const topY = headTop ? pB.y : pB.y + Math.max(0.12, (pB.y - minFootY) * 0.13);
      const skelH = topY - (minFootY - 0.015);
      if (Number.isFinite(skelH) && skelH > 0.25) {
        measuredHeight = skelH;
      }
    } else if (measuredHeight < 0.05) {
      measuredHeight = Math.max(size1.x, size1.y, size1.z, 0.001);
    }

    // 4. Scale uniformly inside yawPivot so container stays unit-scale & pure Y-up +Z
    if (targetHeight && measuredHeight > 0.001) {
      const scale = targetHeight / measuredHeight;
      yawPivot.scale.setScalar(scale);
    }

    updateSkinnedBounds();
    if (groundAtZero) {
      const box2 = new THREE.Box3().setFromObject(container);
      const center = box2.getCenter(new THREE.Vector3());
      let anchorX = center.x;
      let anchorZ = center.z;
      if (hips) {
        hips.getWorldPosition(pA);
        anchorX = pA.x;
        anchorZ = pA.z;
      }
      let groundY = Number.isFinite(box2.min.y) ? box2.min.y : 0;
      if (footNodes.length > 0) {
        let minFootY = Infinity;
        for (const fn of footNodes) {
          fn.getWorldPosition(pA);
          if (pA.y < minFootY) minFootY = pA.y;
        }
        // Cross-check skinned box against toe bones so stray vertices can't float/sink the shoes
        const approxSoleY = minFootY - 0.014 * yawPivot.scale.y;
        if (!Number.isFinite(groundY) || Math.abs(groundY - approxSoleY) > 0.22) {
          groundY = approxSoleY;
        }
      }
      yawPivot.position.x -= anchorX;
      yawPivot.position.z -= anchorZ;
      yawPivot.position.y -= groundY;
      container.updateMatrixWorld(true);
    }

    return container;
  }

  dispose(): void {
    this.dracoLoader.dispose();
    this.ktx2Loader.dispose();
  }
}
