import { useState } from 'react';
import {
  AlertTriangle,
  CheckCircle2,
  Eye,
  EyeOff,
  MapPin,
  Pencil,
  RefreshCw,
  Trash2,
  Upload,
  X,
  XCircle,
} from 'lucide-react';
import type { GLBValidationReport } from '../game/assets/AssetPipeline.ts';
import {
  MODEL_CATALOG,
  MODEL_CATEGORIES,
  type ModelCategory,
  type ModelSpawnPose,
  type SavedModelRecord,
} from '../game/assets/modelCatalog.ts';

interface GLBPipelinePanelProps {
  savedModels: SavedModelRecord[];
  pendingGLB: { slot: string; file: File } | null;
  savingGLB: boolean;
  loadingGLBSlot: string | null;
  deletingSlot: string | null;
  busyMetaSlot: string | null;
  assetStatus: string;
  glbReport: GLBValidationReport | null;
  isAdmin: boolean;
  adminEmailHint: string;
  onRefresh: () => void;
  onUploadSelect: (slot: string, file: File | undefined) => void;
  onSavePending: () => void;
  onCancelPending: () => void;
  onDelete: (slot: string) => void;
  onRename: (slot: string, nextName: string) => void;
  onPlaceAtPlayer: (slot: string) => void;
  onSavePose: (slot: string, pose: ModelSpawnPose) => void;
  onToggleSpawn: (slot: string, nextSpawned: boolean) => void;
  onFocusModel: (slot: string) => void;
}

export function GLBPipelinePanel({
  savedModels,
  pendingGLB,
  savingGLB,
  loadingGLBSlot,
  deletingSlot,
  busyMetaSlot,
  assetStatus,
  glbReport,
  isAdmin,
  adminEmailHint,
  onRefresh,
  onUploadSelect,
  onSavePending,
  onCancelPending,
  onDelete,
  onRename,
  onPlaceAtPlayer,
  onSavePose,
  onToggleSpawn,
  onFocusModel,
}: GLBPipelinePanelProps) {
  const [categoryFilter, setCategoryFilter] = useState<ModelCategory | 'all'>('all');
  const [confirmDeleteSlot, setConfirmDeleteSlot] = useState<string | null>(null);
  const [renamingSlot, setRenamingSlot] = useState<string | null>(null);
  const [renameDraft, setRenameDraft] = useState('');
  const [editingPoseSlot, setEditingPoseSlot] = useState<string | null>(null);
  const [poseDraft, setPoseDraft] = useState({ x: '0', y: '0', z: '0', yawDeg: '0' });

  const filteredItems =
    categoryFilter === 'all'
      ? MODEL_CATALOG
      : MODEL_CATALOG.filter((item) => item.category === categoryFilter);

  const openPoseEditor = (saved: SavedModelRecord) => {
    const p = saved.spawnPose || { x: 0, y: 0, z: 0, yaw: 0 };
    setRenamingSlot(null);
    setConfirmDeleteSlot(null);
    setEditingPoseSlot(saved.slot);
    setPoseDraft({
      x: String(p.x),
      y: String(p.y),
      z: String(p.z),
      yawDeg: String(Math.round((p.yaw * 180) / Math.PI)),
    });
  };

  const openRenameEditor = (saved: SavedModelRecord) => {
    setEditingPoseSlot(null);
    setConfirmDeleteSlot(null);
    setRenamingSlot(saved.slot);
    setRenameDraft(saved.originalFileName);
  };

  const submitPose = (slot: string) => {
    const x = Number(poseDraft.x);
    const y = Number(poseDraft.y);
    const z = Number(poseDraft.z);
    const yawDeg = Number(poseDraft.yawDeg);
    if (![x, y, z, yawDeg].every(Number.isFinite)) return;
    onSavePose(slot, { x, y, z, yaw: (yawDeg * Math.PI) / 180 });
    setEditingPoseSlot(null);
  };

  const submitRename = (slot: string) => {
    const trimmed = renameDraft.trim();
    if (!trimmed) return;
    onRename(slot, trimmed);
    setRenamingSlot(null);
  };

  return (
    <div className="space-y-2.5 text-xs">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <p className="text-neutral-200">
          Pilih kategori & jenis model. File yang diunggah{' '}
          <strong className="text-amber-300">tidak otomatis muncul semua</strong> di game — hanya{' '}
          <strong className="text-emerald-300">Admin</strong> yang menentukan tampil/sembunyi dan
          posisi penempatannya di peta.
        </p>
        <button
          onClick={onRefresh}
          className="flex shrink-0 items-center gap-1 border border-neutral-700 bg-neutral-900 px-2 py-1 text-[11px] text-neutral-300 hover:bg-neutral-800"
        >
          <RefreshCw className="h-3 w-3" />
          Muat Ulang
        </button>
      </div>

      {!isAdmin && (
        <p className="border border-amber-800/80 bg-amber-950/30 px-2.5 py-1.5 text-[11px] text-amber-200">
          Mode Lihat Saja: Masuk dengan akun Admin ({adminEmailHint}) untuk mengunggah, mengganti,
          mengubah nama file, menghapus, atau menempatkan posisi kendaraan/karakter di peta.
        </p>
      )}

      {assetStatus && (
        <p className="border border-emerald-900/70 bg-emerald-950/30 px-2.5 py-1.5 text-emerald-300">
          {assetStatus}
        </p>
      )}

      {/* Filter kategori */}
      <div className="flex flex-wrap gap-1 border-b border-neutral-800 pb-2">
        {MODEL_CATEGORIES.map((cat) => {
          const totalInCat =
            cat.id === 'all'
              ? MODEL_CATALOG.length
              : MODEL_CATALOG.filter((i) => i.category === cat.id).length;
          const savedInCat =
            cat.id === 'all'
              ? MODEL_CATALOG.filter((i) => savedModels.some((m) => m.slot === i.slot)).length
              : MODEL_CATALOG.filter(
                  (i) => i.category === cat.id && savedModels.some((m) => m.slot === i.slot),
                ).length;
          const active = categoryFilter === cat.id;
          return (
            <button
              key={cat.id}
              onClick={() => setCategoryFilter(cat.id)}
              className={`border px-2.5 py-1 text-[11px] font-medium transition ${
                active
                  ? 'border-amber-500 bg-amber-600/20 text-amber-200'
                  : 'border-neutral-800 bg-neutral-900 text-neutral-400 hover:bg-neutral-800 hover:text-neutral-200'
              }`}
            >
              {cat.label} ({savedInCat}/{totalInCat})
            </button>
          );
        })}
      </div>

      <div className="grid grid-cols-1 gap-2 md:grid-cols-2">
        {filteredItems.map((item) => {
          const saved = savedModels.find((m) => m.slot === item.slot);
          const isPending = pendingGLB?.slot === item.slot;
          const isLoadingSlot = loadingGLBSlot === item.slot;
          const isConfirmingDel = confirmDeleteSlot === item.slot;
          const isBusyDel = deletingSlot === item.slot;
          const isBusyMeta = busyMetaSlot === item.slot;
          const isRenaming = renamingSlot === item.slot;
          const isEditingPose = editingPoseSlot === item.slot;
          const updatedLabel = saved?.updatedAt
            ? new Date(saved.updatedAt).toLocaleString('id-ID', {
                day: '2-digit',
                month: 'short',
                hour: '2-digit',
                minute: '2-digit',
              })
            : '';

          return (
            <div
              key={item.slot}
              className={`flex flex-col justify-between gap-2 border bg-neutral-900/90 p-2.5 ${
                isPending
                  ? 'border-emerald-500/80'
                  : saved?.spawned
                    ? 'border-emerald-900/90'
                    : saved
                      ? 'border-amber-900/80'
                      : 'border-neutral-800'
              }`}
            >
              <div className="flex items-start justify-between gap-2">
                <div className="min-w-0 space-y-0.5">
                  <div className="flex flex-wrap items-center gap-1.5">
                    <span className="text-[10px] font-medium uppercase tracking-wide text-neutral-400">
                      {item.categoryLabel}
                    </span>
                    <span className="border border-neutral-700 bg-neutral-950 px-1.5 py-0.5 text-[10px] font-semibold text-amber-300">
                      {item.variant}
                    </span>
                  </div>
                  <div className="font-semibold text-neutral-100">{item.label}</div>

                  {isLoadingSlot ? (
                    <div className="text-[11px] text-amber-300">
                      Memuat & memvalidasi file .glb...
                    </div>
                  ) : isPending && pendingGLB ? (
                    <div className="truncate text-[11px] text-emerald-300">
                      Pratinjau: {pendingGLB.file.name} (
                      {(pendingGLB.file.size / (1024 * 1024)).toFixed(1)} MB)
                    </div>
                  ) : saved ? (
                    <>
                      <div className="truncate font-mono text-[11px] text-sky-300">
                        {saved.originalFileName}
                      </div>
                      <div className="text-[10px] text-neutral-400">
                        {(saved.sizeBytes / (1024 * 1024)).toFixed(1)} MB
                        {updatedLabel ? ` · ${updatedLabel}` : ''}
                        {saved.spawned && saved.spawnPose
                          ? ` · Peta (${saved.spawnPose.x}, ${saved.spawnPose.y}, ${saved.spawnPose.z})`
                          : saved.spawned
                            ? ' · Slot Utama Game'
                            : ' · Disimpan (tidak tampil di game)'}
                      </div>
                    </>
                  ) : (
                    <div className="text-[11px] text-neutral-500">
                      Belum ada file diunggah
                    </div>
                  )}
                </div>

                <span
                  className={`shrink-0 border px-1.5 py-0.5 text-[10px] font-medium ${
                    isPending
                      ? 'border-emerald-600 bg-emerald-950/60 text-emerald-200'
                      : saved?.spawned
                        ? 'border-emerald-800 bg-emerald-950/40 text-emerald-300'
                        : saved
                          ? 'border-amber-800 bg-amber-950/40 text-amber-300'
                          : 'border-neutral-700 bg-neutral-950 text-neutral-400'
                  }`}
                >
                  {isPending
                    ? 'Pratinjau'
                    : saved?.spawned
                      ? 'Tampil'
                      : saved
                        ? 'Tersimpan'
                        : 'Kosong'}
                </span>
              </div>

              {/* Editor Rename Nama File */}
              {saved && isRenaming && (
                <div className="flex flex-wrap items-center gap-1.5 border-t border-neutral-800 pt-2">
                  <input
                    type="text"
                    value={renameDraft}
                    onChange={(e) => setRenameDraft(e.target.value)}
                    onKeyDown={(e) => {
                      if (e.key === 'Enter') submitRename(item.slot);
                      else if (e.key === 'Escape') setRenamingSlot(null);
                    }}
                    placeholder="nama_file.glb"
                    className="min-w-0 flex-1 border border-neutral-700 bg-neutral-950 px-2 py-1 font-mono text-[11px] text-white outline-none focus:border-amber-500"
                  />
                  <button
                    onClick={() => submitRename(item.slot)}
                    disabled={isBusyMeta}
                    className="border border-emerald-600 bg-emerald-700 px-2 py-1 text-[11px] font-semibold text-white hover:bg-emerald-600 disabled:opacity-50"
                  >
                    Simpan Nama
                  </button>
                  <button
                    onClick={() => setRenamingSlot(null)}
                    className="border border-neutral-700 bg-neutral-800 px-2 py-1 text-[11px] text-neutral-200 hover:bg-neutral-700"
                  >
                    Batal
                  </button>
                </div>
              )}

              {/* Editor Posisi Koordinat (Khusus Admin) */}
              {saved && isEditingPose && (
                <div className="space-y-1.5 border-t border-neutral-800 pt-2">
                  <div className="grid grid-cols-4 gap-1.5">
                    {([
                      { key: 'x', label: 'X' },
                      { key: 'y', label: 'Y' },
                      { key: 'z', label: 'Z' },
                      { key: 'yawDeg', label: 'Arah°' },
                    ] as const).map((field) => (
                      <label key={field.key} className="block text-[10px] text-neutral-400">
                        {field.label}
                        <input
                          type="number"
                          step="0.5"
                          value={poseDraft[field.key]}
                          onChange={(e) =>
                            setPoseDraft((prev) => ({ ...prev, [field.key]: e.target.value }))
                          }
                          className="mt-0.5 w-full border border-neutral-700 bg-neutral-950 px-1.5 py-1 font-mono text-[11px] text-white outline-none focus:border-amber-500"
                        />
                      </label>
                    ))}
                  </div>
                  <div className="flex flex-wrap gap-1.5">
                    <button
                      onClick={() => submitPose(item.slot)}
                      disabled={isBusyMeta}
                      className="border border-emerald-600 bg-emerald-700 px-2 py-1 text-[11px] font-semibold text-white hover:bg-emerald-600 disabled:opacity-50"
                    >
                      Simpan Posisi
                    </button>
                    <button
                      onClick={() => {
                        onPlaceAtPlayer(item.slot);
                        setEditingPoseSlot(null);
                      }}
                      disabled={isBusyMeta}
                      className="border border-amber-700 bg-amber-950/60 px-2 py-1 text-[11px] text-amber-200 hover:bg-amber-900/70"
                    >
                      Pakai Posisi Saya
                    </button>
                    <button
                      onClick={() => setEditingPoseSlot(null)}
                      className="border border-neutral-700 bg-neutral-800 px-2 py-1 text-[11px] text-neutral-200 hover:bg-neutral-700"
                    >
                      Tutup
                    </button>
                  </div>
                </div>
              )}

              {/* Tombol Aksi Utama */}
              <div className="flex flex-wrap items-center gap-1.5">
                {isPending ? (
                  <>
                    <button
                      onClick={onSavePending}
                      disabled={savingGLB}
                      className="flex items-center gap-1 border border-emerald-500 bg-emerald-600 px-2.5 py-1 text-[11px] font-semibold text-white hover:bg-emerald-500 disabled:opacity-50"
                    >
                      <CheckCircle2 className="h-3.5 w-3.5" />
                      {savingGLB
                        ? 'Menyimpan...'
                        : saved
                          ? 'Simpan Pengganti'
                          : 'Simpan Permanen'}
                    </button>
                    <label className="flex cursor-pointer items-center gap-1 border border-amber-700/80 bg-neutral-800 px-2 py-1 text-[11px] text-amber-200 hover:bg-neutral-700">
                      <RefreshCw className="h-3 w-3" />
                      Pilih Lain
                      <input
                        type="file"
                        accept=".glb"
                        className="hidden"
                        onChange={(e) => {
                          const f = e.target.files?.[0];
                          e.target.value = '';
                          onUploadSelect(item.slot, f);
                        }}
                      />
                    </label>
                    <button
                      onClick={onCancelPending}
                      disabled={savingGLB}
                      className="flex items-center gap-1 border border-neutral-600 bg-neutral-800 px-2 py-1 text-[11px] text-neutral-200 hover:bg-neutral-700 disabled:opacity-50"
                    >
                      <X className="h-3.5 w-3.5" />
                      Batal
                    </button>
                  </>
                ) : isConfirmingDel ? (
                  <>
                    <span className="text-[11px] text-red-300">Hapus file ini?</span>
                    <button
                      onClick={() => {
                        onDelete(item.slot);
                        setConfirmDeleteSlot(null);
                      }}
                      disabled={isBusyDel}
                      className="border border-red-500 bg-red-600 px-2 py-1 text-[11px] font-semibold text-white hover:bg-red-500 disabled:opacity-50"
                    >
                      {isBusyDel ? 'Menghapus...' : 'Ya, Hapus'}
                    </button>
                    <button
                      onClick={() => setConfirmDeleteSlot(null)}
                      disabled={isBusyDel}
                      className="border border-neutral-600 bg-neutral-800 px-2 py-1 text-[11px] text-neutral-200 hover:bg-neutral-700"
                    >
                      Batal
                    </button>
                  </>
                ) : (
                  <>
                    <label
                      className={`flex items-center gap-1 border border-amber-700/80 bg-neutral-950 px-2 py-1 text-[11px] font-medium text-amber-200 ${
                        isAdmin ? 'cursor-pointer hover:bg-neutral-800' : 'cursor-not-allowed opacity-45'
                      }`}
                      title={isAdmin ? undefined : 'Hanya Admin yang dapat mengunggah atau mengganti model'}
                    >
                      {saved ? <RefreshCw className="h-3 w-3" /> : <Upload className="h-3 w-3" />}
                      {saved ? 'Ganti .glb' : 'Unggah .glb'}
                      <input
                        type="file"
                        accept=".glb"
                        disabled={!isAdmin}
                        className="hidden"
                        onChange={(e) => {
                          const f = e.target.files?.[0];
                          e.target.value = '';
                          onUploadSelect(item.slot, f);
                        }}
                      />
                    </label>

                    {saved && (
                      <>
                        <button
                          onClick={() => openRenameEditor(saved)}
                          disabled={!isAdmin}
                          title={isAdmin ? undefined : 'Hanya Admin'}
                          className="flex items-center gap-1 border border-neutral-700 bg-neutral-950 px-2 py-1 text-[11px] text-neutral-200 hover:bg-neutral-800 disabled:cursor-not-allowed disabled:opacity-45"
                        >
                          <Pencil className="h-3 w-3" />
                          Edit Nama
                        </button>

                        {saved.spawned && (
                          <button
                            onClick={() => onFocusModel(item.slot)}
                            className="flex items-center gap-1 border border-sky-800 bg-sky-950/40 px-2 py-1 text-[11px] text-sky-200 hover:bg-sky-900/50"
                          >
                            <Eye className="h-3 w-3" />
                            Lihat
                          </button>
                        )}

                        <button
                          onClick={() => openPoseEditor(saved)}
                          disabled={!isAdmin || isBusyMeta}
                          title={isAdmin ? undefined : 'Hanya Admin'}
                          className="flex items-center gap-1 border border-emerald-800 bg-emerald-950/40 px-2 py-1 text-[11px] text-emerald-200 hover:bg-emerald-900/50 disabled:cursor-not-allowed disabled:opacity-45"
                        >
                          <MapPin className="h-3 w-3" />
                          {saved.spawned ? 'Pindah Posisi' : 'Taruh di Peta'}
                        </button>

                        <button
                          onClick={() => onToggleSpawn(item.slot, !saved.spawned)}
                          disabled={!isAdmin || isBusyMeta}
                          title={isAdmin ? undefined : 'Hanya Admin'}
                          className="flex items-center gap-1 border border-neutral-700 bg-neutral-950 px-2 py-1 text-[11px] text-neutral-300 hover:bg-neutral-800 disabled:cursor-not-allowed disabled:opacity-45"
                        >
                          {saved.spawned ? (
                            <>
                              <EyeOff className="h-3 w-3" />
                              Sembunyikan
                            </>
                          ) : (
                            <>
                              <Eye className="h-3 w-3" />
                              Tampilkan
                            </>
                          )}
                        </button>

                        <button
                          onClick={() => setConfirmDeleteSlot(item.slot)}
                          disabled={!isAdmin}
                          title={isAdmin ? undefined : 'Hanya Admin'}
                          className="flex items-center gap-1 border border-red-800/80 bg-red-950/40 px-2 py-1 text-[11px] font-medium text-red-300 hover:bg-red-900/50 disabled:cursor-not-allowed disabled:opacity-45"
                        >
                          <Trash2 className="h-3 w-3" />
                          Hapus
                        </button>
                      </>
                    )}
                  </>
                )}
              </div>
            </div>
          );
        })}
      </div>

      {glbReport && (
        <div className="border border-neutral-700 bg-neutral-900 p-2">
          <div className="mb-1.5 flex items-center justify-between text-[11px]">
            <span className="font-semibold text-white">Laporan Validasi QC: {glbReport.fileName}</span>
            <span className="font-mono text-neutral-400">
              {glbReport.triangleCount.toLocaleString('id-ID')} tri · {glbReport.materialCount} mat
            </span>
          </div>
          <div className="grid grid-cols-2 gap-1.5 md:grid-cols-4">
            {glbReport.checks.map((c) => (
              <div
                key={c.label}
                className={`flex items-start gap-1.5 border px-2 py-1 text-[10px] ${
                  c.status === 'pass'
                    ? 'border-emerald-800 bg-emerald-950/50 text-emerald-200'
                    : c.status === 'warn'
                      ? 'border-amber-800 bg-amber-950/50 text-amber-200'
                      : 'border-red-800 bg-red-950/50 text-red-200'
                }`}
              >
                {c.status === 'pass' ? (
                  <CheckCircle2 className="mt-0.5 h-3 w-3 shrink-0" />
                ) : c.status === 'warn' ? (
                  <AlertTriangle className="mt-0.5 h-3 w-3 shrink-0" />
                ) : (
                  <XCircle className="mt-0.5 h-3 w-3 shrink-0" />
                )}
                <div>
                  <div className="font-semibold">{c.label}</div>
                  <div className="opacity-80">{c.detail}</div>
                </div>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}
