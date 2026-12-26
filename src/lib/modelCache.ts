import type { ModelCategory, ModelSpawnPose, SavedModelRecord } from '../game/assets/modelCatalog.ts';

const DB_NAME = 'nusantara_life_models_v1';
const STORE_NAME = 'models';
const DB_VERSION = 1;

export interface CachedModelEntry {
  slot: string;
  category: ModelCategory;
  variant: string;
  label: string;
  originalFileName: string;
  sizeBytes: number;
  updatedAt: string;
  spawned: boolean;
  spawnPose: ModelSpawnPose | null;
  data: ArrayBuffer;
}

function openDB(): Promise<IDBDatabase | null> {
  if (typeof indexedDB === 'undefined') return Promise.resolve(null);
  return new Promise((resolve) => {
    const req = indexedDB.open(DB_NAME, DB_VERSION);
    req.onupgradeneeded = () => {
      const db = req.result;
      if (!db.objectStoreNames.contains(STORE_NAME)) {
        db.createObjectStore(STORE_NAME, { keyPath: 'slot' });
      }
    };
    req.onsuccess = () => resolve(req.result);
    req.onerror = () => resolve(null);
  });
}

export async function saveModelToIndexedDB(entry: CachedModelEntry): Promise<boolean> {
  const db = await openDB();
  if (!db) return false;
  return new Promise((resolve) => {
    try {
      const tx = db.transaction(STORE_NAME, 'readwrite');
      tx.objectStore(STORE_NAME).put(entry);
      tx.oncomplete = () => {
        db.close();
        resolve(true);
      };
      tx.onerror = () => {
        db.close();
        resolve(false);
      };
    } catch {
      db.close();
      resolve(false);
    }
  });
}

export async function patchModelInIndexedDB(
  slot: string,
  patch: Partial<Pick<CachedModelEntry, 'originalFileName' | 'spawned' | 'spawnPose'>>,
): Promise<SavedModelRecord | null> {
  const db = await openDB();
  if (!db) return null;
  return new Promise((resolve) => {
    try {
      const tx = db.transaction(STORE_NAME, 'readwrite');
      const store = tx.objectStore(STORE_NAME);
      const getReq = store.get(slot);
      let updated: CachedModelEntry | null = null;
      getReq.onsuccess = () => {
        const cur = getReq.result as CachedModelEntry | undefined;
        if (!cur) return;
        updated = {
          ...cur,
          ...patch,
          updatedAt: new Date().toISOString(),
        };
        store.put(updated);
      };
      tx.oncomplete = () => {
        db.close();
        if (!updated) {
          resolve(null);
          return;
        }
        resolve(entryToRecord(updated));
      };
      tx.onerror = () => {
        db.close();
        resolve(null);
      };
    } catch {
      db.close();
      resolve(null);
    }
  });
}

export async function deleteModelFromIndexedDB(slot: string): Promise<void> {
  const db = await openDB();
  if (!db) return;
  return new Promise((resolve) => {
    try {
      const tx = db.transaction(STORE_NAME, 'readwrite');
      tx.objectStore(STORE_NAME).delete(slot);
      tx.oncomplete = () => {
        db.close();
        resolve();
      };
      tx.onerror = () => {
        db.close();
        resolve();
      };
    } catch {
      db.close();
      resolve();
    }
  });
}

export async function listModelsFromIndexedDB(): Promise<CachedModelEntry[]> {
  const db = await openDB();
  if (!db) return [];
  return new Promise((resolve) => {
    try {
      const tx = db.transaction(STORE_NAME, 'readonly');
      const req = tx.objectStore(STORE_NAME).getAll();
      req.onsuccess = () => {
        db.close();
        resolve((req.result as CachedModelEntry[]) || []);
      };
      req.onerror = () => {
        db.close();
        resolve([]);
      };
    } catch {
      db.close();
      resolve([]);
    }
  });
}

export function entryToRecord(entry: CachedModelEntry): SavedModelRecord {
  const blob = new Blob([entry.data], { type: 'model/gltf-binary' });
  const url = URL.createObjectURL(blob);
  return {
    slot: entry.slot,
    category: entry.category,
    variant: entry.variant,
    label: entry.label,
    url,
    originalFileName: entry.originalFileName,
    sizeBytes: entry.sizeBytes,
    updatedAt: entry.updatedAt,
    spawned: entry.spawned,
    spawnPose: entry.spawnPose,
  };
}
