export type ModelCategory = 'police' | 'ambulance' | 'hero' | 'character';

export interface ModelSpawnPose {
  x: number;
  y: number;
  z: number;
  yaw: number;
}

export interface ModelCatalogItem {
  slot: string;
  category: ModelCategory;
  categoryLabel: string;
  variant: string;
  label: string;
  maxDim: number;
  attachTarget: 'gtr_hero_1' | 'police_cruiser_1' | 'ambulance_1' | 'local_char' | 'world_prop';
  defaultSpawned: boolean;
}

export interface SavedModelRecord {
  slot: string;
  category: ModelCategory;
  variant: string;
  label: string;
  url: string;
  originalFileName: string;
  sizeBytes: number;
  updatedAt: string;
  spawned: boolean;
  spawnPose: ModelSpawnPose | null;
}

export const MODEL_CATEGORIES: { id: ModelCategory | 'all'; label: string }[] = [
  { id: 'all', label: 'Semua' },
  { id: 'police', label: 'Mobil Polisi' },
  { id: 'ambulance', label: 'Ambulans' },
  { id: 'hero', label: 'Mobil Hero' },
  { id: 'character', label: 'Karakter' },
];

export const MODEL_CATALOG: ModelCatalogItem[] = [
  // Mobil Polisi (3 jenis: SUV, Sedan, Sport)
  {
    slot: 'police_suv',
    category: 'police',
    categoryLabel: 'Mobil Polisi',
    variant: 'SUV',
    label: 'Polisi SUV Patroli',
    maxDim: 4.95,
    attachTarget: 'world_prop',
    defaultSpawned: false,
  },
  {
    slot: 'police_sedan',
    category: 'police',
    categoryLabel: 'Mobil Polisi',
    variant: 'Sedan',
    label: 'Polisi Sedan Patroli',
    maxDim: 4.8,
    attachTarget: 'world_prop',
    defaultSpawned: false,
  },
  {
    slot: 'police_sport',
    category: 'police',
    categoryLabel: 'Mobil Polisi',
    variant: 'Sport',
    label: 'Polisi Sport Interceptor',
    maxDim: 4.65,
    attachTarget: 'world_prop',
    defaultSpawned: false,
  },

  // Ambulans (3 jenis: Van, Box IGD, SUV)
  {
    slot: 'ambulance_van',
    category: 'ambulance',
    categoryLabel: 'Ambulans',
    variant: 'Van',
    label: 'Ambulans Van Medis',
    maxDim: 5.2,
    attachTarget: 'world_prop',
    defaultSpawned: false,
  },
  {
    slot: 'ambulance_box',
    category: 'ambulance',
    categoryLabel: 'Ambulans',
    variant: 'Box IGD',
    label: 'Ambulans Box IGD / Rescue',
    maxDim: 5.6,
    attachTarget: 'world_prop',
    defaultSpawned: false,
  },
  {
    slot: 'ambulance_suv',
    category: 'ambulance',
    categoryLabel: 'Ambulans',
    variant: 'SUV',
    label: 'Ambulans SUV Tanggap Darurat',
    maxDim: 4.95,
    attachTarget: 'world_prop',
    defaultSpawned: false,
  },

  // Mobil Hero (3 jenis: Sport, Sedan, SUV)
  {
    slot: 'gtr_hero',
    category: 'hero',
    categoryLabel: 'Mobil Hero',
    variant: 'Sport',
    label: 'Mobil Hero Sport Coupe (GT-R)',
    maxDim: 4.6,
    attachTarget: 'gtr_hero_1',
    defaultSpawned: true,
  },
  {
    slot: 'hero_sedan',
    category: 'hero',
    categoryLabel: 'Mobil Hero',
    variant: 'Sedan',
    label: 'Mobil Hero Sedan Eksekutif',
    maxDim: 4.8,
    attachTarget: 'world_prop',
    defaultSpawned: false,
  },
  {
    slot: 'hero_suv',
    category: 'hero',
    categoryLabel: 'Mobil Hero',
    variant: 'SUV',
    label: 'Mobil Hero SUV Mewah',
    maxDim: 5.0,
    attachTarget: 'world_prop',
    defaultSpawned: false,
  },

  // Karakter (4 jenis)
  {
    slot: 'character_humanoid',
    category: 'character',
    categoryLabel: 'Karakter',
    variant: 'Warga Pria',
    label: 'Karakter Warga Pria',
    maxDim: 1.78,
    attachTarget: 'local_char',
    defaultSpawned: true,
  },
  {
    slot: 'character_female',
    category: 'character',
    categoryLabel: 'Karakter',
    variant: 'Warga Wanita',
    label: 'Karakter Warga Wanita',
    maxDim: 1.72,
    attachTarget: 'world_prop',
    defaultSpawned: true,
  },
  {
    slot: 'character_police',
    category: 'character',
    categoryLabel: 'Karakter',
    variant: 'Polisi',
    label: 'Karakter Petugas Polisi',
    maxDim: 1.8,
    attachTarget: 'world_prop',
    defaultSpawned: true,
  },
  {
    slot: 'character_nurse',
    category: 'character',
    categoryLabel: 'Karakter',
    variant: 'Perawat',
    label: 'Karakter Perawat / Medis',
    maxDim: 1.74,
    attachTarget: 'world_prop',
    defaultSpawned: true,
  },
];

export const MODEL_CATALOG_MAP = new Map<string, ModelCatalogItem>(
  MODEL_CATALOG.map((item) => [item.slot, item]),
);

export const LEGACY_SLOT_MAP = new Map<string, ModelCatalogItem>([
  [
    'police_cruiser',
    {
      slot: 'police_cruiser',
      category: 'police',
      categoryLabel: 'Mobil Polisi',
      variant: 'Sedan',
      label: 'Polisi Sedan (Legacy)',
      maxDim: 4.8,
      attachTarget: 'police_cruiser_1',
      defaultSpawned: false,
    },
  ],
  [
    'ambulance',
    {
      slot: 'ambulance',
      category: 'ambulance',
      categoryLabel: 'Ambulans',
      variant: 'Van',
      label: 'Ambulans Van (Legacy)',
      maxDim: 5.4,
      attachTarget: 'ambulance_1',
      defaultSpawned: false,
    },
  ],
]);

export function getCatalogItem(slot: string): ModelCatalogItem | undefined {
  return MODEL_CATALOG_MAP.get(slot) || LEGACY_SLOT_MAP.get(slot);
}

export function isValidSlotId(slot: string): boolean {
  return MODEL_CATALOG_MAP.has(slot) || LEGACY_SLOT_MAP.has(slot);
}
