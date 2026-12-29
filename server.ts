import fs from 'fs';
import http from 'http';
import path from 'path';
import express from 'express';
import { createNodeMatchmakingMiddleware, Server, WebSocketTransport } from 'colyseus';
import { createServer as createViteServer } from 'vite';
import { NusantaraRoom } from './src/server/NusantaraRoom.ts';
import { ASSET_MANIFEST } from './src/game/assets/assetManifest.ts';
import {
  getCatalogItem,
  isValidSlotId,
  MODEL_CATALOG,
  LEGACY_SLOT_MAP,
  type ModelSpawnPose,
  type SavedModelRecord,
} from './src/game/assets/modelCatalog.ts';

const PORT = Number(process.env.PORT || 3000);
const isProduction = process.env.NODE_ENV === 'production';
const MODELS_DIR = path.resolve(process.cwd(), 'public', 'assets', 'models');
const REGISTRY_PATH = path.resolve(MODELS_DIR, '_registry.json');
const MAX_GLB_BYTES = 35 * 1024 * 1024;
const ALL_KNOWN_SLOTS = [
  ...MODEL_CATALOG.map((item) => item.slot),
  ...Array.from(LEGACY_SLOT_MAP.keys()),
];

interface RegistryEntry {
  originalFileName?: string;
  spawned?: boolean;
  spawnPose?: ModelSpawnPose | null;
}

function readRegistry(): Record<string, RegistryEntry> {
  try {
    if (!fs.existsSync(REGISTRY_PATH)) return {};
    const raw = fs.readFileSync(REGISTRY_PATH, 'utf8');
    const parsed = JSON.parse(raw) as unknown;
    if (parsed && typeof parsed === 'object' && !Array.isArray(parsed)) {
      return parsed as Record<string, RegistryEntry>;
    }
    return {};
  } catch {
    return {};
  }
}

function writeRegistry(reg: Record<string, RegistryEntry>): void {
  fs.mkdirSync(MODELS_DIR, { recursive: true });
  const tmpPath = `${REGISTRY_PATH}.tmp`;
  fs.writeFileSync(tmpPath, JSON.stringify(reg, null, 2), 'utf8');
  fs.renameSync(tmpPath, REGISTRY_PATH);
}

function sanitizeFileName(raw: unknown, fallbackSlot: string): string {
  if (typeof raw !== 'string') return `${fallbackSlot}.glb`;
  let base = path.basename(raw.replace(/\\/g, '/')).trim();
  base = base.replace(/[\x00-\x1f\x7f<>:"|?*]/g, '');
  if (!base) return `${fallbackSlot}.glb`;
  if (!base.toLowerCase().endsWith('.glb')) base += '.glb';
  return base.slice(0, 120);
}

function sanitizeSpawnPose(raw: unknown): ModelSpawnPose | null {
  if (raw === null) return null;
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return null;
  const obj = raw as Record<string, unknown>;
  const x = Number(obj.x);
  const y = Number(obj.y);
  const z = Number(obj.z);
  const yaw = Number(obj.yaw);
  if (![x, y, z, yaw].every(Number.isFinite)) return null;
  return {
    x: Math.max(-2000, Math.min(2000, Math.round(x * 100) / 100)),
    y: Math.max(-50, Math.min(200, Math.round(y * 100) / 100)),
    z: Math.max(-2000, Math.min(2000, Math.round(z * 100) / 100)),
    yaw: Math.round(yaw * 1000) / 1000,
  };
}

function buildSavedRecord(slot: string, target: string, reg: Record<string, RegistryEntry>): SavedModelRecord | null {
  const item = getCatalogItem(slot);
  if (!item || !fs.existsSync(target)) return null;
  const stat = fs.statSync(target);
  const entry = reg[slot] || {};
  const spawned = typeof entry.spawned === 'boolean' ? entry.spawned : item.defaultSpawned;
  const spawnPose = entry.spawnPose ? sanitizeSpawnPose(entry.spawnPose) : null;
  const originalFileName = sanitizeFileName(entry.originalFileName, slot);
  return {
    slot,
    category: item.category,
    variant: item.variant,
    label: item.label,
    url: `/assets/models/${slot}.glb?v=${Math.floor(stat.mtimeMs)}`,
    originalFileName,
    sizeBytes: stat.size,
    updatedAt: stat.mtime.toISOString(),
    spawned,
    spawnPose,
  };
}

function readFirebaseApiKey(): string {
  try {
    const raw = fs.readFileSync(path.resolve(process.cwd(), 'firebase-applet-config.json'), 'utf8');
    const parsed = JSON.parse(raw) as { apiKey?: unknown };
    return typeof parsed.apiKey === 'string' ? parsed.apiKey : '';
  } catch {
    return '';
  }
}

async function verifyOwnerBearer(req: express.Request): Promise<{ ok: true; email: string } | { ok: false; status: number; error: string }> {
  const authHeader = req.headers.authorization;
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return { ok: false, status: 401, error: 'Silakan login dengan akun Google terlebih dahulu.' };
  }
  const idToken = authHeader.slice('Bearer '.length).trim();
  if (!idToken || idToken.length > 4096) {
    return { ok: false, status: 401, error: 'Token login tidak valid.' };
  }
  const apiKey = readFirebaseApiKey();
  if (!apiKey) {
    return { ok: false, status: 503, error: 'Konfigurasi autentikasi server belum siap.' };
  }
  try {
    const resp = await fetch(
      `https://identitytoolkit.googleapis.com/v1/accounts:lookup?key=${encodeURIComponent(apiKey)}`,
      {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ idToken }),
      },
    );
    if (!resp.ok) {
      return { ok: false, status: 401, error: 'Sesi login tidak valid atau kedaluwarsa.' };
    }
    const data = (await resp.json()) as {
      users?: { email?: string; emailVerified?: boolean }[];
    };
    const user = data.users?.[0];
    if (!user?.email || !user.emailVerified) {
      return { ok: false, status: 403, error: 'Email akun harus terverifikasi.' };
    }
    const adminEmailsRaw =
      process.env.ADMIN_EMAILS ||
      process.env.ADMIN_EMAIL ||
      'fakhrezaagumirianda14@gmail.com,fakhreza14@gmail.com';
    const adminEmails = new Set(
      adminEmailsRaw
        .split(',')
        .map((email) => email.trim().toLowerCase())
        .filter(Boolean),
    );
    if (!adminEmails.has(user.email.toLowerCase())) {
      return {
        ok: false,
        status: 403,
        error: 'Hanya admin proyek yang dapat menyimpan model permanen.',
      };
    }
    return { ok: true, email: user.email };
  } catch {
    return { ok: false, status: 502, error: 'Gagal memverifikasi akun login.' };
  }
}

function resolveSafeModelPath(slot: string): string | null {
  if (!isValidSlotId(slot)) return null;
  const resolved = path.resolve(MODELS_DIR, `${slot}.glb`);
  if (!resolved.startsWith(MODELS_DIR + path.sep)) return null;
  return resolved;
}

function isValidGLBBuffer(buf: Buffer): boolean {
  if (buf.length < 20 || buf.length > MAX_GLB_BYTES) return false;
  const magic = buf.readUInt32LE(0); // 'glTF'
  const version = buf.readUInt32LE(4);
  const declaredLen = buf.readUInt32LE(8);
  return magic === 0x46546c67 && version === 2 && declaredLen >= 20 && declaredLen <= buf.length;
}

async function bootstrap() {
  fs.mkdirSync(MODELS_DIR, { recursive: true });

  const app = express();
  app.use(createNodeMatchmakingMiddleware());
  app.use(express.json());

  app.get('/api/health', (_req, res) => {
    res.json({
      ok: true,
      service: 'nusantara-life-rp-v2',
      engine: 'threejs-colyseus-rapier3d',
      uptimeSec: Math.round(process.uptime()),
    });
  });

  app.get('/api/asset-manifest', (_req, res) => {
    res.json({
      pipeline: 'GLTF/GLB (Draco/Meshopt) + KTX2/BasisU PBR ORM',
      sources: {
        models: 'Meshy 7 GLB Exports',
        textures: 'GPT Image 2.5 Seamless 2K/4K PBR Maps',
      },
      slots: ASSET_MANIFEST,
    });
  });

  // Always serve runtime-uploaded permanent .glb models only (never expose registry metadata file directly)
  app.use('/assets/models', (req, res, next) => {
    if (!req.path.toLowerCase().endsWith('.glb')) {
      res.status(404).end();
      return;
    }
    next();
  });
  app.use(
    '/assets/models',
    express.static(MODELS_DIR, {
      setHeaders: (res, filePath) => {
        if (filePath.endsWith('.glb')) {
          res.setHeader('Content-Type', 'model/gltf-binary');
          res.setHeader('Cache-Control', 'no-cache');
        }
      },
    }),
  );

  // List currently saved permanent models with variant, filename, and spawn placement info
  app.get('/api/models', (_req, res) => {
    const reg = readRegistry();
    const items: SavedModelRecord[] = [];
    for (const slot of ALL_KNOWN_SLOTS) {
      const target = resolveSafeModelPath(slot);
      if (!target) continue;
      const rec = buildSavedRecord(slot, target, reg);
      if (rec) items.push(rec);
    }
    res.json({ models: items });
  });

  // Save or replace a validated .glb permanently for a given model slot (owner auth required)
  app.post(
    '/api/models/:slot',
    express.raw({ type: 'application/octet-stream', limit: '35mb' }),
    async (req, res) => {
      const auth = await verifyOwnerBearer(req);
      if (!auth.ok) {
        res.status(auth.status).json({ error: auth.error });
        return;
      }
      const slot = String(req.params.slot || '');
      const item = getCatalogItem(slot);
      const target = resolveSafeModelPath(slot);
      if (!item || !target) {
        res.status(400).json({ error: 'Slot jenis model tidak valid.' });
        return;
      }
      const buf = req.body;
      if (!Buffer.isBuffer(buf) || !isValidGLBBuffer(buf)) {
        res.status(400).json({
          error: 'File harus berupa .glb (glTF 2.0 binary) yang valid dan maksimal 35 MB.',
        });
        return;
      }
      const rawNameHeader = req.headers['x-original-filename'];
      const decodedName =
        typeof rawNameHeader === 'string'
          ? (() => {
              try {
                return decodeURIComponent(rawNameHeader);
              } catch {
                return rawNameHeader;
              }
            })()
          : `${slot}.glb`;

      const tmpPath = `${target}.tmp`;
      try {
        fs.mkdirSync(MODELS_DIR, { recursive: true });
        fs.writeFileSync(tmpPath, buf);
        fs.renameSync(tmpPath, target);

        const reg = readRegistry();
        const prev = reg[slot] || {};
        reg[slot] = {
          originalFileName: sanitizeFileName(decodedName, slot),
          spawned: typeof prev.spawned === 'boolean' ? prev.spawned : item.defaultSpawned,
          spawnPose: prev.spawnPose ? sanitizeSpawnPose(prev.spawnPose) : null,
        };
        writeRegistry(reg);

        const record = buildSavedRecord(slot, target, reg);
        res.json({ ok: true, slot, model: record, url: record?.url, sizeBytes: record?.sizeBytes });
      } catch {
        try {
          if (fs.existsSync(tmpPath)) fs.unlinkSync(tmpPath);
        } catch {
          // ignore cleanup failure
        }
        res.status(500).json({ error: 'Gagal menyimpan file model di server.' });
      }
    },
  );

  // Update model filename, spawn visibility, or admin-placed world coordinates (owner auth required)
  app.patch('/api/models/:slot', async (req, res) => {
    const auth = await verifyOwnerBearer(req);
    if (!auth.ok) {
      res.status(auth.status).json({ error: auth.error });
      return;
    }
    const slot = String(req.params.slot || '');
    const item = getCatalogItem(slot);
    const target = resolveSafeModelPath(slot);
    if (!item || !target || !fs.existsSync(target)) {
      res.status(404).json({ error: 'Model belum diunggah atau slot tidak ditemukan.' });
      return;
    }
    const body = (req.body && typeof req.body === 'object' ? req.body : {}) as Record<string, unknown>;
    const reg = readRegistry();
    const prev = reg[slot] || {};
    const next: RegistryEntry = {
      originalFileName: prev.originalFileName || `${slot}.glb`,
      spawned: typeof prev.spawned === 'boolean' ? prev.spawned : item.defaultSpawned,
      spawnPose: prev.spawnPose ? sanitizeSpawnPose(prev.spawnPose) : null,
    };

    if ('originalFileName' in body) {
      next.originalFileName = sanitizeFileName(body.originalFileName, slot);
    }
    if ('spawned' in body) {
      if (typeof body.spawned !== 'boolean') {
        res.status(400).json({ error: 'Nilai spawned harus berupa boolean.' });
        return;
      }
      next.spawned = body.spawned;
    }
    if ('spawnPose' in body) {
      if (body.spawnPose === null) {
        next.spawnPose = null;
      } else {
        const sanitized = sanitizeSpawnPose(body.spawnPose);
        if (!sanitized) {
          res.status(400).json({ error: 'Koordinat posisi tidak valid.' });
          return;
        }
        next.spawnPose = sanitized;
      }
    }

    try {
      reg[slot] = next;
      writeRegistry(reg);
      const record = buildSavedRecord(slot, target, reg);
      res.json({ ok: true, slot, model: record });
    } catch {
      res.status(500).json({ error: 'Gagal memperbarui metadata model.' });
    }
  });

  // Delete a saved model and revert its slot back to built-in default (owner auth required)
  app.delete('/api/models/:slot', async (req, res) => {
    const auth = await verifyOwnerBearer(req);
    if (!auth.ok) {
      res.status(auth.status).json({ error: auth.error });
      return;
    }
    const slot = String(req.params.slot || '');
    const target = resolveSafeModelPath(slot);
    if (!target) {
      res.status(400).json({ error: 'Slot model tidak valid.' });
      return;
    }
    try {
      if (fs.existsSync(target)) fs.unlinkSync(target);
      const reg = readRegistry();
      if (slot in reg) {
        delete reg[slot];
        writeRegistry(reg);
      }
      res.json({ ok: true, slot });
    } catch {
      res.status(500).json({ error: 'Gagal menghapus file model.' });
    }
  });

  if (!isProduction) {
    const vite = await createViteServer({
      server: { middlewareMode: true },
      appType: 'spa',
    });
    app.use(vite.middlewares);
  } else {
    const distPath = path.resolve(process.cwd(), 'dist');
    app.use(express.static(distPath));
    app.get('*', (_req, res) => {
      res.sendFile(path.join(distPath, 'index.html'));
    });
  }

  const httpServer = http.createServer(app);
  const gameServer = new Server({
    transport: new WebSocketTransport({
      server: httpServer,
      pingInterval: 5000,
      pingMaxRetries: 3,
    }),
  });

  gameServer.define('nusantara_downtown', NusantaraRoom);

  await gameServer.listen(PORT, '0.0.0.0', undefined, () => {
    console.log(`[Nusantara Life RP v2] HTTP + Colyseus WS listening on http://0.0.0.0:${PORT}`);
  });
}

bootstrap().catch((err) => {
  console.error('Server bootstrap failed:', err);
  process.exit(1);
});
