import { useEffect, useRef, useState } from 'react';
import { onAuthStateChanged, type User } from 'firebase/auth';
import {
  SlidersHorizontal,
  Car,
  Shield,
  HeartPulse,
  Box,
  MessageSquare,
  ChevronDown,
  ChevronUp,
  Sun,
  Moon,
  Users,
  Wallet,
  Building2,
  LogOut,
  Upload,
  ScanEye,
  Sunset,
  Gamepad2,
  Volume2,
  VolumeX,
  Backpack,
  Smartphone,
  Crosshair,
  X,
  WifiOff,
  RefreshCw,
} from 'lucide-react';
import { auth, signInWithGoogle, logOut, testConnection } from './lib/firebase.ts';
import {
  ensureUserAndCharacter,
  saveCharacterJobDuty,
  saveCharacterEconomy,
  saveCharacterPosition,
  saveVehiclePaint,
  type CharacterProfile,
  type VehicleRecord,
} from './lib/persistence.ts';
import { NusantaraEngine } from './game/engine/NusantaraEngine.ts';
import type { ProcessedPBRMaps } from './game/assets/PBRMapProcessor.ts';
import type { GLBValidationReport } from './game/assets/AssetPipeline.ts';
import {
  getCatalogItem,
  type ModelSpawnPose,
  type SavedModelRecord,
} from './game/assets/modelCatalog.ts';
import {
  deleteModelFromIndexedDB,
  entryToRecord,
  listModelsFromIndexedDB,
  patchModelInIndexedDB,
  saveModelToIndexedDB,
} from './lib/modelCache.ts';
import {
  VEHICLE_SOUND_PROFILE_LIST,
  type VehicleSoundProfileId,
} from './game/audio/VehicleAudioSystem.ts';
import { GLBPipelinePanel } from './components/GLBPipelinePanel.tsx';
import { Minimap } from './components/Minimap.tsx';
import { MobileControls } from './components/MobileControls.tsx';
import { SmartphoneOverlay } from './components/SmartphoneOverlay.tsx';
import type {
  CameraMode,
  ChatMessage,
  HudSnapshot,
  InteractableSpot,
  InteriorThemeId,
  JobCode,
  LightingPreset,
  QCFocusTarget,
  QualityPreset,
  VehicleLODOverride,
} from './game/types.ts';

type DockTab = 'qc' | 'graphics' | 'garage' | 'roleplay' | 'assets' | 'chat';

const ADMIN_EMAILS = [
  'fakhrezaagumirianda14@gmail.com',
  'fakhreza14@gmail.com',
];

const PAINT_SWATCHES = [
  { name: 'Merah Nusantara', hex: '#b91c1c' },
  { name: 'Biru Samudra', hex: '#1d4ed8' },
  { name: 'Hitam Obsidian', hex: '#111827' },
  { name: 'Perak Titanium', hex: '#94a3b8' },
  { name: 'Emas Senja', hex: '#b45309' },
  { name: 'Hijau Zamrud', hex: '#047857' },
];

const INITIAL_HUD: HudSnapshot = {
  fps: 60,
  pingMs: null,
  frameTimeMs: 16.6,
  drawCalls: 0,
  triangles: 0,
  vramMB: 0,
  activeLodLevel: 0,
  processedPbrCount: 0,
  qcFocus: 'none',
  animState: 'idle',
  speedKmh: 0,
  gear: 0,
  rpmNorm: 0,
  headlights: false,
  siren: false,
  signal: 0,
  inVehicleId: null,
  inVehiclePlate: '',
  inVehicleSoundLabel: '',
  inVehicleHasSiren: false,
  audioMuted: false,
  activeInterior: null,
  activeBiome: 'Pusat Kota Besar',
  nearPrompt: null,
  onlineCount: 1,
  isConnected: false,
  isSoftwareGl: false,
  cameraMode: 'third_person',
  playerX: 0,
  playerZ: 34,
  playerYaw: Math.PI,
  timeOfDay: 15.6,
  minimapEntities: [],
  activeTaskLabel: null,
};

function formatIDR(amount: number): string {
  return `Rp ${Math.round(amount).toLocaleString('id-ID')}`;
}

export default function App() {
  const containerRef = useRef<HTMLDivElement | null>(null);
  const engineRef = useRef<NusantaraEngine | null>(null);

  const [authReady, setAuthReady] = useState(false);
  const [user, setUser] = useState<User | null>(null);
  const [profile, setProfile] = useState<CharacterProfile | null>(null);
  const [vehicles, setVehicles] = useState<VehicleRecord[]>([]);
  const [enteredCity, setEnteredCity] = useState(false);
  const [loginBusy, setLoginBusy] = useState(false);
  const [loginError, setLoginError] = useState<string | null>(null);
  const [nameDraft, setNameDraft] = useState('');
  const [nameEdited, setNameEdited] = useState(false);
  const [isOffline, setIsOffline] = useState(() =>
    typeof navigator !== 'undefined' ? !navigator.onLine : false,
  );
  const [checkingNet, setCheckingNet] = useState(false);
  const [reconnectAttempt, setReconnectAttempt] = useState(0);

  const [hud, setHud] = useState<HudSnapshot>(INITIAL_HUD);
  const [dockOpen, setDockOpen] = useState(false);
  const [dockTab, setDockTab] = useState<DockTab>('qc');
  const [invOpen, setInvOpen] = useState(false);
  const [phoneOpen, setPhoneOpen] = useState(false);
  const [gunShopOpen, setGunShopOpen] = useState(false);
  const [mobileControlsOn, setMobileControlsOn] = useState(() => {
    if (typeof window === 'undefined') return false;
    return window.matchMedia('(pointer: coarse)').matches || window.innerWidth < 1024;
  });
  const [preset, setPreset] = useState<QualityPreset>('high');
  const [timeOfDay, setTimeOfDay] = useState(15.6);
  const [lodOverride, setLodOverride] = useState<VehicleLODOverride>('auto');
  const [paintColor, setPaintColor] = useState('#b91c1c');
  const [interiorTheme, setInteriorTheme] = useState<InteriorThemeId>('obsidian_red');

  const [notice, setNotice] = useState<string | null>(null);
  const [messages, setMessages] = useState<ChatMessage[]>([]);
  const [chatDraft, setChatDraft] = useState('');
  const [assetStatus, setAssetStatus] = useState<string>('');
  const [pbrMaps, setPbrMaps] = useState<ProcessedPBRMaps[]>([]);
  const [selectedPbrId, setSelectedPbrId] = useState<string>('asphalt');
  const [glbReport, setGlbReport] = useState<GLBValidationReport | null>(null);
  const [pendingGLB, setPendingGLB] = useState<{
    slot: string;
    file: File;
  } | null>(null);
  const [savingGLB, setSavingGLB] = useState(false);
  const [loadingGLBSlot, setLoadingGLBSlot] = useState<string | null>(null);
  const [deletingSlot, setDeletingSlot] = useState<string | null>(null);
  const [busyMetaSlot, setBusyMetaSlot] = useState<string | null>(null);
  const [savedModels, setSavedModels] = useState<SavedModelRecord[]>([]);

  const isAdmin = Boolean(
    user?.email && user.emailVerified && ADMIN_EMAILS.includes(user.email.toLowerCase()),
  );

  const noticeTimerRef = useRef<number | null>(null);
  const handleInteractSpotRef = useRef<(spot: InteractableSpot) => void>(() => {});
  const selectedPbrIdRef = useRef(selectedPbrId);
  selectedPbrIdRef.current = selectedPbrId;
  const profileRef = useRef<CharacterProfile | null>(profile);
  profileRef.current = profile;
  const economyBusyRef = useRef(false);

  const showNotice = (text: string) => {
    setNotice(text);
    if (noticeTimerRef.current) window.clearTimeout(noticeTimerRef.current);
    noticeTimerRef.current = window.setTimeout(() => setNotice(null), 4200);
  };

  const refreshSavedModels = async () => {
    const merged = new Map<string, SavedModelRecord>();
    try {
      const localEntries = await listModelsFromIndexedDB();
      for (const entry of localEntries) {
        merged.set(entry.slot, entryToRecord(entry));
      }
    } catch {
      // ignore IndexedDB error
    }
    try {
      const resp = await fetch('/api/models');
      if (resp.ok) {
        const data = (await resp.json()) as { models?: SavedModelRecord[] };
        for (const m of data.models || []) {
          merged.set(m.slot, m);
        }
      }
    } catch {
      // keep IndexedDB models when offline or server restarted
    }
    setSavedModels(Array.from(merged.values()));
  };

  useEffect(() => {
    void testConnection();
    void refreshSavedModels();
    const unsub = onAuthStateChanged(auth, async (u) => {
      setUser(u);
      setAuthReady(true);
      if (u) {
        const fallbackName = (u.displayName || u.email?.split('@')[0] || 'Warga Nusantara').slice(0, 32);
        setNameDraft((prev) => prev || fallbackName);
      } else {
        setNameDraft('');
        setNameEdited(false);
      }
    });
    return () => {
      unsub();
      if (noticeTimerRef.current) window.clearTimeout(noticeTimerRef.current);
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  useEffect(() => {
    if (dockOpen && dockTab === 'assets') {
      void refreshSavedModels();
    }
  }, [dockOpen, dockTab, user]);

  const checkLobbyConnection = async (isRetry = false): Promise<boolean> => {
    setCheckingNet(true);
    if (isRetry) {
      setReconnectAttempt((prev) => prev + 1);
    }
    if (typeof navigator !== 'undefined' && !navigator.onLine) {
      setIsOffline(true);
      setCheckingNet(false);
      return false;
    }
    const ctrl = new AbortController();
    const timeout = window.setTimeout(() => ctrl.abort(), 4000);
    try {
      const resp = await fetch(`/api/health?t=${Date.now()}`, {
        cache: 'no-store',
        signal: ctrl.signal,
      });
      const ok = resp.ok;
      setIsOffline(!ok);
      if (ok) setReconnectAttempt(0);
      return ok;
    } catch {
      setIsOffline(true);
      return false;
    } finally {
      window.clearTimeout(timeout);
      setCheckingNet(false);
    }
  };

  useEffect(() => {
    if (enteredCity) return;
    void checkLobbyConnection(false);

    const handleOffline = () => {
      setIsOffline(true);
      setLoginError(null);
    };
    const handleOnline = () => {
      void checkLobbyConnection(true);
    };
    window.addEventListener('offline', handleOffline);
    window.addEventListener('online', handleOnline);
    return () => {
      window.removeEventListener('offline', handleOffline);
      window.removeEventListener('online', handleOnline);
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [enteredCity]);

  useEffect(() => {
    if (enteredCity || !isOffline) return;
    const timer = window.setInterval(() => {
      void checkLobbyConnection(true);
    }, 3000);
    return () => window.clearInterval(timer);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [enteredCity, isOffline]);

  const handleEnterCity = async () => {
    const connected = await checkLobbyConnection(false);
    if (!connected) {
      setLoginError('Tidak ada koneksi internet. Menunggu jaringan tersambung kembali...');
      return;
    }

    if (!user) {
      setLoginBusy(true);
      setLoginError(null);
      try {
        await signInWithGoogle();
      } catch (e) {
        if (typeof navigator !== 'undefined' && !navigator.onLine) {
          setIsOffline(true);
        }
        setLoginError(e instanceof Error ? e.message : 'Gagal masuk dengan akun Google.');
      } finally {
        setLoginBusy(false);
      }
      return;
    }

    setLoginBusy(true);
    setLoginError(null);
    try {
      const { character, vehicles: owned } = await ensureUserAndCharacter(
        user,
        nameEdited ? nameDraft : undefined,
      );
      setProfile(character);
      setVehicles(owned);
      if (owned[0]) {
        setPaintColor(owned[0].paintColor);
        setInteriorTheme(owned[0].interiorTheme);
      }
      setEnteredCity(true);
    } catch (e) {
      const stillOnline = await checkLobbyConnection(false);
      if (!stillOnline) {
        setLoginError('Koneksi internet terputus saat memuat karakter.');
      } else {
        setLoginError('Gagal memuat data karakter dari database. Coba beberapa saat lagi.');
      }
      console.error(e);
    } finally {
      setLoginBusy(false);
    }
  };

  // Boot Three.js WebGL2 + Rapier3D + Colyseus engine once user enters city
  useEffect(() => {
    if (!enteredCity || !containerRef.current || !profile || !user) return;
    const ownedGtr = vehicles[0];
    const engine = new NusantaraEngine({
      container: containerRef.current,
      uid: user.uid,
      playerName: profile.characterName,
      jobCode: profile.jobCode,
      isOnDuty: profile.isOnDuty,
      outfitId: profile.outfitId,
      spawnX: profile.lastX,
      spawnY: profile.lastY,
      spawnZ: profile.lastZ,
      spawnYaw: profile.lastYaw,
      initialPaintColor: ownedGtr?.paintColor || '#b91c1c',
      initialInteriorTheme: ownedGtr?.interiorTheme || 'obsidian_red',
      callbacks: {
        onHudUpdate: (snap) => setHud(snap),
        onChatMessage: (msg) =>
          setMessages((prev) => [...prev.slice(-40), msg]),
        onNotice: (text) => showNotice(text),
        onInteractSpot: (spot) => handleInteractSpotRef.current(spot),
        onPersistPosition: (x, y, z, yaw) => {
          void saveCharacterPosition(user.uid, x, y, z, yaw, 100);
        },
        onPbrMapsReady: (maps) => {
          setPbrMaps(maps);
          if (maps.length > 0 && !maps.some((m) => m.id === selectedPbrIdRef.current)) {
            setSelectedPbrId(maps[0].id);
          }
        },
      },
    });
    engineRef.current = engine;
    void engine.start();

    return () => {
      engine.dispose();
      engineRef.current = null;
    };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [enteredCity]);

  const handleJobAction = async (targetJob: JobCode, nextDuty: boolean) => {
    if (!user || !profile) return;
    // Enforce 1-job-per-character lock cleanly on client too
    if (profile.jobCode !== 'citizen' && targetJob !== 'citizen' && targetJob !== profile.jobCode) {
      showNotice(
        `Anda sudah terdaftar sebagai ${profile.jobCode === 'police' ? 'Polisi' : 'Perawat'}. Lepaskan pekerjaan terlebih dahulu (1 karakter = 1 job).`,
      );
      return;
    }
    try {
      const outfit = await saveCharacterJobDuty(user.uid, targetJob, nextDuty);
      const base = profileRef.current || profile;
      const updated = { ...base, jobCode: targetJob, isOnDuty: nextDuty, outfitId: outfit };
      profileRef.current = updated;
      setProfile((prev) =>
        prev
          ? { ...prev, jobCode: targetJob, isOnDuty: nextDuty, outfitId: outfit }
          : updated,
      );
      engineRef.current?.setJobAndUniform(targetJob, nextDuty, outfit);
      showNotice(
        nextDuty
          ? `ON DUTY: Seragam ${targetJob === 'police' ? 'Polisi Polres Metro' : 'Perawat RS Nusantara'} aktif.`
          : targetJob === 'citizen'
            ? 'Pekerjaan dilepaskan. Pakaian kembali ke sipil.'
            : 'OFF DUTY: Pakaian kembali ke setelan awal sipil.',
      );
    } catch {
      showNotice('Gagal menyimpan status tugas.');
    }
  };

  const handleEconomyReward = async (
    kind: 'deposit' | 'withdraw' | 'ticket_reward' | 'medical_reward',
    deltaCash: number,
    deltaBank: number,
    note: string,
  ): Promise<boolean> => {
    const cur = profileRef.current;
    if (!user || !cur || economyBusyRef.current) return false;
    if (deltaCash < 0 && cur.cash + deltaCash < 0) {
      showNotice('Uang tunai tidak mencukupi untuk transaksi ini.');
      return false;
    }
    if (deltaBank < 0 && cur.bankBalance + deltaBank < 0) {
      showNotice('Saldo rekening bank tidak mencukupi untuk penarikan ini.');
      return false;
    }
    economyBusyRef.current = true;
    const nextCash = cur.cash + deltaCash;
    const nextBank = cur.bankBalance + deltaBank;
    try {
      await saveCharacterEconomy(user.uid, nextCash, nextBank, {
        kind,
        amount: deltaCash !== 0 ? deltaCash : deltaBank,
        note,
      });
      const updated = { ...cur, cash: nextCash, bankBalance: nextBank };
      profileRef.current = updated;
      setProfile(updated);
      engineRef.current?.triggerRPAction(note);
      showNotice(`${note} · Saldo tersimpan.`);
      return true;
    } catch {
      showNotice('Transaksi gagal disimpan.');
      return false;
    } finally {
      economyBusyRef.current = false;
    }
  };

  const handleInteractSpot = (spot: InteractableSpot) => {
    if (!profile) return;
    if (spot.kind === 'police_duty') {
      if (profile.jobCode === 'nurse') {
        showNotice('1 karakter hanya bisa memiliki 1 job. Lepaskan tugas Perawat dahulu.');
        return;
      }
      const nextDuty = profile.jobCode === 'police' ? !profile.isOnDuty : true;
      void handleJobAction('police', nextDuty);
    } else if (spot.kind === 'nurse_duty') {
      if (profile.jobCode === 'police') {
        showNotice('1 karakter hanya bisa memiliki 1 job. Lepaskan tugas Polisi dahulu.');
        return;
      }
      const nextDuty = profile.jobCode === 'nurse' ? !profile.isOnDuty : true;
      void handleJobAction('nurse', nextDuty);
    } else if (spot.kind === 'bank_teller' || spot.kind === 'atm') {
      setDockOpen(true);
      setDockTab('roleplay');
      showNotice('Menu Bank Nusantara dibuka di dock bawah.');
    } else if (spot.kind === 'patrol_point') {
      if (profile.jobCode === 'police' && profile.isOnDuty) {
        void handleEconomyReward('ticket_reward', 75000, 0, 'Patroli & Tilang Simpang');
      } else {
        showNotice('Hanya Polisi ON DUTY yang dapat memproses checkpoint patroli.');
      }
    } else if (spot.kind === 'triage_bed') {
      if (profile.jobCode === 'nurse' && profile.isOnDuty) {
        void handleEconomyReward('medical_reward', 65000, 0, 'Penanganan Triage IGD');
      } else {
        showNotice('Hanya Perawat ON DUTY yang dapat menangani pasien IGD.');
      }
    } else if (spot.kind === 'restaurant') {
      if (profile.cash >= 35000) {
        void handleEconomyReward('withdraw', -35000, 0, `Makan di ${spot.label.split('—')[1]?.trim() || 'Restoran'}`);
      } else {
        engineRef.current?.triggerRPAction('Istirahat & minum air gratis di restoran');
        showNotice('Energi pulih. (Saldo tunai di bawah Rp 35.000, diberi air minum gratis.)');
      }
    } else if (spot.kind === 'gas_station') {
      const owned = vehicles[0];
      const doRefuel = async () => {
        if (owned) {
          setVehicles((prev) => prev.map((v, i) => (i === 0 ? { ...v, fuel: 100 } : v)));
          try {
            await saveVehiclePaint(owned.id, owned.paintColor, owned.interiorTheme, 100, owned.plate);
          } catch {
            // keep local refuel feedback even if offline
          }
        }
      };
      if (profile.cash >= 50000) {
        void handleEconomyReward('withdraw', -50000, 0, 'Isi BBM Penuh (100%)').then((ok) => {
          if (ok) void doRefuel();
        });
      } else {
        void doRefuel();
        engineRef.current?.triggerRPAction('Pengisian BBM darurat SPBU');
        showNotice('Tangki terisi penuh 100% (layanan darurat).');
      }
    } else if (spot.kind === 'gun_shop') {
      setGunShopOpen(true);
      setInvOpen(false);
      setPhoneOpen(false);
      setDockOpen(false);
    }
  };

  handleInteractSpotRef.current = handleInteractSpot;

  const handlePaintChange = async (hex: string, theme: InteriorThemeId) => {
    setPaintColor(hex);
    setInteriorTheme(theme);
    engineRef.current?.setVehiclePaint('gtr_hero_1', hex, theme);
    const owned = vehicles[0];
    if (owned) {
      setVehicles((prev) =>
        prev.map((v, i) => (i === 0 ? { ...v, paintColor: hex, interiorTheme: theme } : v)),
      );
      try {
        await saveVehiclePaint(owned.id, hex, theme, owned.fuel, owned.plate);
      } catch {
        showNotice('Gagal menyimpan warna kendaraan ke server.');
      }
    }
  };

  const restoreSlotToSavedOrDefault = async (slot: string) => {
    const existing = savedModels.find((m) => m.slot === slot);
    if (existing && engineRef.current) {
      try {
        await engineRef.current.reloadSavedGLBSlot(
          slot,
          existing.url,
          existing.spawned,
          existing.spawnPose,
        );
      } catch {
        engineRef.current.resetCustomGLB(slot);
      }
    } else {
      engineRef.current?.resetCustomGLB(slot);
    }
  };

  const handleGLBUpload = async (slot: string, file: File | undefined) => {
    if (!file || !engineRef.current) return;
    if (file.size > 35 * 1024 * 1024) {
      setAssetStatus('Ukuran file terlalu besar. Maksimal ukuran .glb adalah 35 MB.');
      showNotice('Ukuran file .glb maksimal 35 MB.');
      return;
    }
    if (pendingGLB && pendingGLB.slot !== slot) {
      await restoreSlotToSavedOrDefault(pendingGLB.slot);
    }
    const existing = savedModels.find((m) => m.slot === slot);
    const isReplacing = Boolean(existing);
    setLoadingGLBSlot(slot);
    setAssetStatus(`Memvalidasi & menampilkan pratinjau ${file.name}...`);
    setGlbReport(null);
    try {
      const report = await engineRef.current.previewCustomGLB(
        slot,
        file,
        existing?.spawnPose,
      );
      setGlbReport(report);
      setPendingGLB({ slot, file });
      setAssetStatus(
        isReplacing
          ? `Pratinjau pengganti aktif: ${report.fileName}. Klik "Simpan Pengganti" untuk menimpa model lama, atau "Batal" untuk kembali.`
          : `Pratinjau aktif: ${report.fileName}. Klik "Simpan Permanen" — model tidak langsung dimunculkan sampai admin menaruhnya di peta.`,
      );
      showNotice(
        isReplacing
          ? `Pratinjau pengganti ${file.name} aktif — klik Simpan Pengganti.`
          : `Pratinjau ${file.name} aktif — klik Simpan Permanen untuk menyimpan.`,
      );
    } catch (e) {
      setPendingGLB(null);
      setAssetStatus('Gagal membaca file. Pastikan file berformat .glb (glTF binary) valid.');
      console.error(e);
    } finally {
      setLoadingGLBSlot(null);
    }
  };

  const handleCancelGLBPreview = async () => {
    if (!pendingGLB) return;
    const prevSlot = pendingGLB.slot;
    setPendingGLB(null);
    setGlbReport(null);
    await restoreSlotToSavedOrDefault(prevSlot);
    setAssetStatus('Pratinjau dibatalkan, kembali ke kondisi sebelumnya.');
    showNotice('Pratinjau dibatalkan.');
  };

  const handleSavePermanentGLB = async () => {
    if (!pendingGLB) return;
    const slot = pendingGLB.slot;
    const file = pendingGLB.file;
    const catalog = getCatalogItem(slot);
    const isReplacing = savedModels.some((m) => m.slot === slot);
    setSavingGLB(true);
    try {
      const buf = await file.arrayBuffer();
      const defaultPose =
        catalog?.attachTarget === 'world_prop' && engineRef.current
          ? engineRef.current.getPlayerPlacementPose(slot)
          : null;
      const nowIso = new Date().toISOString();
      const shouldSpawn = catalog?.defaultSpawned ?? true;

      // Always persist binary locally in browser IndexedDB so uploaded characters survive server container restarts
      let localRecord: SavedModelRecord | null = null;
      if (catalog) {
        const savedLocal = await saveModelToIndexedDB({
          slot,
          category: catalog.category,
          variant: catalog.variant,
          label: catalog.label,
          originalFileName: file.name,
          sizeBytes: buf.byteLength,
          updatedAt: nowIso,
          spawned: shouldSpawn,
          spawnPose: defaultPose,
          data: buf.slice(0),
        });
        if (savedLocal) {
          localRecord = entryToRecord({
            slot,
            category: catalog.category,
            variant: catalog.variant,
            label: catalog.label,
            originalFileName: file.name,
            sizeBytes: buf.byteLength,
            updatedAt: nowIso,
            spawned: shouldSpawn,
            spawnPose: defaultPose,
            data: buf.slice(0),
          });
        }
      }

      // Also sync to server disk when signed in as admin
      let serverModel: SavedModelRecord | null = null;
      let serverError: string | null = null;
      if (user) {
        try {
          const idToken = await user.getIdToken();
          const resp = await fetch(`/api/models/${encodeURIComponent(slot)}`, {
            method: 'POST',
            headers: {
              'Content-Type': 'application/octet-stream',
              'x-original-filename': encodeURIComponent(file.name),
              Authorization: `Bearer ${idToken}`,
            },
            body: buf,
          });
          const data = (await resp.json()) as {
            ok?: boolean;
            error?: string;
            model?: SavedModelRecord;
          };
          if (resp.ok && data.ok && data.model) {
            serverModel = data.model;
          } else {
            serverError = data.error || null;
          }
        } catch {
          serverError = 'Server tidak terjangkau';
        }
      }

      const finalModel = serverModel || localRecord;
      if (!finalModel) {
        setAssetStatus(serverError || 'Gagal menyimpan model.');
        showNotice(serverError || 'Gagal menyimpan model.');
        return;
      }
      if (engineRef.current) {
        await engineRef.current.applyModelPlacement(finalModel, false);
      }
      const spawnedNow = Boolean(finalModel.spawned);
      const storageNote = serverModel
        ? 'server & browser'
        : 'browser lokal (IndexedDB)';
      setAssetStatus(
        isReplacing
          ? `Model diganti & tersimpan di ${storageNote} (${finalModel.originalFileName}).`
          : spawnedNow
            ? `Tersimpan di ${storageNote} & aktif di game (${finalModel.originalFileName}).`
            : `Tersimpan di ${storageNote} (${finalModel.originalFileName}).`,
      );
      showNotice(
        serverModel
          ? 'Model 3D tersimpan permanen di server & browser!'
          : 'Model tersimpan permanen di browser (IndexedDB)!',
      );
      setPendingGLB(null);
      await refreshSavedModels();
    } catch {
      setAssetStatus('Gagal menyimpan model.');
    } finally {
      setSavingGLB(false);
    }
  };

  const patchModelMetadata = async (
    slot: string,
    payload: {
      originalFileName?: string;
      spawned?: boolean;
      spawnPose?: ModelSpawnPose | null;
    },
    successMessage: string,
    focusAfter = false,
  ) => {
    setBusyMetaSlot(slot);
    try {
      const localUpdated = await patchModelInIndexedDB(slot, payload);
      let updated: SavedModelRecord | null = localUpdated;
      if (user) {
        try {
          const idToken = await user.getIdToken();
          const resp = await fetch(`/api/models/${encodeURIComponent(slot)}`, {
            method: 'PATCH',
            headers: {
              'Content-Type': 'application/json',
              Authorization: `Bearer ${idToken}`,
            },
            body: JSON.stringify(payload),
          });
          const data = (await resp.json()) as {
            ok?: boolean;
            error?: string;
            model?: SavedModelRecord;
          };
          if (resp.ok && data.ok && data.model) {
            updated = data.model;
          }
        } catch {
          // keep local IndexedDB update
        }
      }
      if (!updated) {
        setAssetStatus('Gagal memperbarui pengaturan model.');
        showNotice('Gagal memperbarui model.');
        return;
      }
      const nextRec = updated;
      setSavedModels((prev) => prev.map((m) => (m.slot === slot ? nextRec : m)));
      await engineRef.current?.applyModelPlacement(nextRec, focusAfter);
      const finalMsg =
        payload.originalFileName !== undefined
          ? `Nama file diubah menjadi "${nextRec.originalFileName}".`
          : successMessage;
      setAssetStatus(finalMsg);
      showNotice(finalMsg);
    } catch {
      setAssetStatus('Gagal memperbarui pengaturan model.');
      showNotice('Gagal memperbarui pengaturan model.');
    } finally {
      setBusyMetaSlot(null);
    }
  };

  const handleRenameGLB = async (slot: string, nextName: string) => {
    await patchModelMetadata(
      slot,
      { originalFileName: nextName },
      `Nama file diubah.`,
      false,
    );
  };

  const handlePlaceGLBAtPlayer = async (slot: string) => {
    if (!engineRef.current) return;
    const pose = engineRef.current.getPlayerPlacementPose(slot);
    await patchModelMetadata(
      slot,
      { spawned: true, spawnPose: pose },
      `Model ditempatkan di X:${pose.x} Y:${pose.y} Z:${pose.z}.`,
      true,
    );
  };

  const handleSaveGLBPose = async (slot: string, pose: ModelSpawnPose) => {
    await patchModelMetadata(
      slot,
      { spawned: true, spawnPose: pose },
      `Posisi model disimpan di X:${pose.x.toFixed(1)} Y:${pose.y.toFixed(1)} Z:${pose.z.toFixed(1)}.`,
      true,
    );
  };

  const handleToggleGLBSpawn = async (slot: string, nextSpawned: boolean) => {
    const existing = savedModels.find((m) => m.slot === slot);
    const catalog = getCatalogItem(slot);
    if (
      nextSpawned &&
      catalog?.attachTarget === 'world_prop' &&
      !existing?.spawnPose &&
      engineRef.current
    ) {
      const pose = engineRef.current.getPlayerPlacementPose(slot);
      await patchModelMetadata(
        slot,
        { spawned: true, spawnPose: pose },
        `Model ditampilkan di X:${pose.x} Y:${pose.y} Z:${pose.z}.`,
        true,
      );
      return;
    }
    await patchModelMetadata(
      slot,
      { spawned: nextSpawned },
      nextSpawned
        ? 'Model ditampilkan di dalam game.'
        : 'Model disembunyikan dari game (file tetap tersimpan).',
      nextSpawned,
    );
  };

  const handleFocusGLB = (slot: string) => {
    engineRef.current?.focusPlacedModel(slot);
    showNotice('Kamera diarahkan ke model.');
  };

  const handleDeletePermanentGLB = async (slot: string) => {
    setDeletingSlot(slot);
    try {
      await deleteModelFromIndexedDB(slot);
      if (user) {
        try {
          const idToken = await user.getIdToken();
          await fetch(`/api/models/${encodeURIComponent(slot)}`, {
            method: 'DELETE',
            headers: { Authorization: `Bearer ${idToken}` },
          });
        } catch {
          // still removed from IndexedDB locally
        }
      }
      engineRef.current?.resetCustomGLB(slot);
      if (pendingGLB?.slot === slot) {
        setPendingGLB(null);
        setGlbReport(null);
      }
      setAssetStatus('Model kustom dihapus dan dikembalikan ke bawaan game.');
      showNotice('Model kustom dihapus, kembali ke model bawaan.');
      await refreshSavedModels();
    } catch {
      setAssetStatus('Gagal menghapus model.');
      showNotice('Gagal menghapus model.');
    } finally {
      setDeletingSlot(null);
    }
  };

  const handleLightingPreset = (lp: LightingPreset) => {
    const h = lp === 'day' ? 12.5 : lp === 'sunset' ? 16.9 : 21.5;
    setTimeOfDay(h);
    engineRef.current?.setLightingPreset(lp);
  };

  const activePbrSet = pbrMaps.find((m) => m.id === selectedPbrId) || pbrMaps[0] || null;

  const handleSendChat = () => {
    const trimmed = chatDraft.trim();
    if (!trimmed) return;
    engineRef.current?.sendChat(trimmed);
    setChatDraft('');
  };

  return (
    <div className="relative w-screen h-screen overflow-hidden bg-neutral-950 font-sans text-neutral-100">
      {/* Full-bleed WebGL2 Canvas Host */}
      <div ref={containerRef} className="absolute inset-0 w-full h-full" />

      {/* Entry Gate (Only visible before entering the city) */}
      {!enteredCity && (
        <div className="absolute inset-0 flex items-center justify-center bg-neutral-950 p-4">
          <div className="w-full max-w-md border border-neutral-800 bg-neutral-900 p-6 shadow-2xl sm:p-8">
            <p className="text-xs font-semibold uppercase tracking-widest text-amber-500">
              Three.js PBR · Rapier3D · Colyseus Online
            </p>
            <h1 className="mt-2 text-2xl font-bold tracking-tight text-white">
              Nusantara Life RP v2
            </h1>
            <p className="mt-2 text-sm text-neutral-400 leading-relaxed">
              Vertical slice Distrik Pusat Kota 1080p: RS Nusantara, Polres Metro,
              Bank Nusantara, kendaraan clearcoat dengan suspensi raycast, dan
              karakter skeletal ber-IK tersinkronisasi multiplayer.
            </p>

            {user && (
              <div className="mt-5">
                <label className="block text-xs font-medium uppercase tracking-wider text-neutral-400">
                  Nama Karakter RP
                </label>
                <input
                  value={nameDraft}
                  onChange={(e) => {
                    setNameDraft(e.target.value);
                    setNameEdited(true);
                  }}
                  maxLength={40}
                  placeholder="Contoh: Bima Pratama"
                  className="mt-1.5 w-full border border-neutral-700 bg-neutral-950 px-3 py-2 text-sm text-white outline-none focus:border-amber-500"
                />
              </div>
            )}

            {loginError && (
              <p className="mt-3 text-xs text-red-400">{loginError}</p>
            )}

            <button
              onClick={() => void handleEnterCity()}
              disabled={!authReady || loginBusy}
              className="mt-6 flex w-full items-center justify-center gap-2 bg-amber-600 px-4 py-2.5 text-sm font-semibold text-white transition hover:bg-amber-500 disabled:opacity-50"
            >
              {loginBusy
                ? 'Menyiapkan Sesi Online...'
                : user
                  ? 'Masuk Distrik Benchmark'
                  : 'Masuk dengan Google untuk Bermain'}
            </button>

            {user && (
              <div className="mt-3 flex items-center justify-between text-xs text-neutral-500">
                <span className="truncate">{user.email}</span>
                <button
                  onClick={() => void logOut()}
                  className="ml-2 flex items-center gap-1 text-neutral-400 hover:text-white"
                >
                  <LogOut className="h-3.5 w-3.5" /> Keluar
                </button>
              </div>
            )}
          </div>

          {isOffline && (
            <div className="fixed inset-0 z-50 flex items-center justify-center bg-black/75 p-4 backdrop-blur-sm">
              <div className="w-full max-w-sm border border-red-500/50 bg-neutral-900 p-6 text-center shadow-2xl">
                <div className="mx-auto flex h-12 w-12 items-center justify-center border border-red-500/40 bg-red-950/60 text-red-400">
                  <WifiOff className="h-6 w-6" />
                </div>
                <h2 className="mt-4 text-lg font-bold text-white">
                  Koneksi Terputus
                </h2>
                <p className="mt-1.5 text-sm text-neutral-400 leading-relaxed">
                  Tidak ada koneksi internet atau server tidak terjangkau. Mencoba menghubungkan ulang otomatis hingga jaringan tersambung...
                </p>
                <div className="mt-4 flex items-center justify-center gap-2 text-xs text-amber-300">
                  <RefreshCw className={`h-3.5 w-3.5 ${checkingNet ? 'animate-spin' : ''}`} />
                  <span>
                    {checkingNet
                      ? 'Memeriksa koneksi...'
                      : `Reconnecting${reconnectAttempt > 0 ? ` (percobaan #${reconnectAttempt})` : '...'}`}
                  </span>
                </div>
                <button
                  type="button"
                  onClick={() => void checkLobbyConnection(true)}
                  disabled={checkingNet}
                  className="mt-5 flex w-full items-center justify-center gap-2 bg-amber-600 px-4 py-2 text-sm font-semibold text-white transition hover:bg-amber-500 disabled:opacity-60"
                >
                  <RefreshCw className={`h-4 w-4 ${checkingNet ? 'animate-spin' : ''}`} />
                  Coba Hubungkan Ulang
                </button>
              </div>
            </div>
          )}
        </div>
      )}

      {/* Unobstructed In-Game HUD */}
      {enteredCity && (
        <>
          {/* Top-Left: Radar Minimap & Interior Label */}
          <div className="pointer-events-none absolute top-2.5 left-2.5 flex flex-col gap-1 sm:top-4 sm:left-4 sm:gap-1.5">
            <Minimap
              entities={hud.minimapEntities}
              playerX={hud.playerX}
              playerZ={hud.playerZ}
              playerYaw={hud.playerYaw}
            />
            <div className="border border-neutral-800 bg-neutral-950/85 px-2 py-0.5 text-[10px] font-medium text-emerald-300 sm:px-2.5 sm:py-1 sm:text-xs">
              {hud.activeBiome}
            </div>
            {hud.activeInterior && (
              <div className="flex items-center gap-1 border border-neutral-800 bg-neutral-950/85 px-2 py-0.5 text-[10px] font-medium text-neutral-100 sm:gap-1.5 sm:px-2.5 sm:py-1 sm:text-xs">
                <Building2 className="h-3 w-3 text-amber-400 sm:h-3.5 sm:w-3.5" />
                {hud.activeInterior}
              </div>
            )}
            {hud.activeTaskLabel && (
              <div className="border border-blue-800 bg-blue-950/90 px-2 py-0.5 text-[10px] font-medium text-blue-100 sm:px-2.5 sm:py-1 sm:text-xs">
                {hud.activeTaskLabel}
              </div>
            )}
          </div>

          {/* Top-Right: Economy, Job Duty & Online Count */}
          <div className="pointer-events-none absolute top-2.5 right-2.5 flex flex-col items-end gap-1 sm:top-4 sm:right-4 sm:gap-1.5">
            <div className="flex items-center gap-2 border border-neutral-800 bg-neutral-950/85 px-2 py-1 text-[10px] sm:gap-3 sm:px-3 sm:py-1.5 sm:text-xs">
              <span className="flex items-center gap-1 font-semibold text-emerald-400 sm:gap-1.5">
                <Wallet className="h-3 w-3 sm:h-3.5 sm:w-3.5" />
                {formatIDR(profile?.cash ?? 0)}
              </span>
              <span className="text-neutral-600">|</span>
              <span className="text-neutral-300">
                Bank {formatIDR(profile?.bankBalance ?? 0)}
              </span>
            </div>
            <div className="flex items-center gap-1.5 border border-neutral-800 bg-neutral-950/85 px-2 py-0.5 text-[10px] sm:gap-2 sm:px-3 sm:py-1 sm:text-xs">
              <span className="flex items-center gap-1 text-neutral-300">
                <Users className="h-3 w-3 text-sky-400 sm:h-3.5 sm:w-3.5" />
                {hud.onlineCount} Online
              </span>
              <span className="text-neutral-600">|</span>
              <span
                className={
                  profile?.isOnDuty
                    ? profile.jobCode === 'police'
                      ? 'font-semibold text-blue-400'
                      : 'font-semibold text-teal-400'
                    : 'text-neutral-400'
                }
              >
                {profile?.jobCode === 'police'
                  ? `Polisi · ${profile.isOnDuty ? 'ON DUTY' : 'OFF DUTY'}`
                  : profile?.jobCode === 'nurse'
                    ? `Perawat · ${profile.isOnDuty ? 'ON DUTY' : 'OFF DUTY'}`
                    : 'Warga Sipil'}
              </span>
            </div>
            <div className="border border-neutral-800/80 bg-neutral-950/75 px-2 py-0.5 font-mono text-[10px] text-neutral-400 sm:text-[11px]">
              {hud.fps} FPS ·{' '}
              <span
                className={
                  hud.pingMs === null
                    ? 'text-red-400'
                    : hud.pingMs < 80
                      ? 'text-emerald-400'
                      : hud.pingMs < 180
                        ? 'text-amber-400'
                        : 'text-red-400'
                }
              >
                {hud.pingMs === null ? '--' : hud.pingMs}ms Ping
              </span>{' '}
              · {hud.frameTimeMs}ms · {hud.drawCalls} DC · LOD{hud.activeLodLevel}
            </div>
          </div>

          {/* Toast Notification */}
          {notice && (
            <div className="pointer-events-none absolute top-24 left-1/2 z-30 max-w-[90vw] -translate-x-1/2 border border-amber-600/60 bg-neutral-950/90 px-3 py-1 text-center text-[11px] font-medium text-amber-200 shadow-lg sm:top-20 sm:px-4 sm:py-1.5 sm:text-xs">
              {notice}
            </div>
          )}

          {/* Contextual Interact Prompt (Desktop keyboard hint; mobile uses tappable button) */}
          {hud.nearPrompt && !(mobileControlsOn && !dockOpen) && (
            <div className="pointer-events-none absolute bottom-16 left-1/2 -translate-x-1/2 flex items-center gap-2 border border-neutral-700 bg-neutral-950/90 px-3.5 py-1.5 text-xs font-medium text-white shadow-lg">
              <span className="inline-flex h-5 w-5 items-center justify-center bg-amber-600 text-[11px] font-bold text-white">
                {hud.nearPrompt.key}
              </span>
              <span>{hud.nearPrompt.label}</span>
            </div>
          )}

          {/* Vehicle Speedometer Cluster */}
          {hud.inVehicleId && (
            <div
              className={`pointer-events-none absolute border border-neutral-700 bg-neutral-950/90 px-3 py-1.5 text-right shadow-xl sm:px-4 sm:py-2.5 ${
                mobileControlsOn && !dockOpen
                  ? 'top-20 left-1/2 -translate-x-1/2 sm:top-16'
                  : 'right-4 bottom-14'
              }`}
            >
              <div className="flex items-baseline justify-end gap-1.5 sm:gap-2">
                <span className="font-mono text-2xl font-bold tracking-tight text-white sm:text-3xl">
                  {hud.speedKmh}
                </span>
                <span className="text-[10px] uppercase text-neutral-400 sm:text-xs">km/h</span>
              </div>
              <div className="mt-0.5 h-1 w-24 bg-neutral-800 sm:mt-1 sm:w-32">
                <div
                  className="h-full bg-amber-500 transition-all duration-75"
                  style={{ width: `${Math.round(hud.rpmNorm * 100)}%` }}
                />
              </div>
              <div className="mt-1 flex items-center justify-end gap-2 font-mono text-[10px] text-neutral-400 sm:mt-1.5 sm:gap-2.5 sm:text-[11px]">
                <span className="text-amber-400">
                  G:{hud.gear === -1 ? 'R' : hud.gear === 0 ? 'N' : hud.gear}
                </span>
                <span className={hud.headlights ? 'text-sky-300' : 'text-neutral-600'}>
                  LMP
                </span>
                {hud.inVehicleHasSiren && (
                  <span className={hud.siren ? 'text-red-400' : 'text-neutral-600'}>
                    SRN
                  </span>
                )}
                <span className="hidden sm:inline">{hud.inVehiclePlate}</span>
              </div>
              {hud.inVehicleSoundLabel && (
                <div className="mt-0.5 text-[9px] uppercase tracking-wider text-neutral-400 sm:text-[10px]">
                  {hud.inVehicleSoundLabel}
                </div>
              )}
            </div>
          )}

          {/* Combat Hint Badge */}
          {hud.combatHint && (
            <div className="pointer-events-none absolute top-32 left-1/2 z-30 max-w-[90vw] -translate-x-1/2 border border-red-500/70 bg-neutral-950/90 px-3 py-1 text-center text-[11px] font-semibold text-red-100 shadow-lg sm:top-28 sm:px-4 sm:py-1.5 sm:text-xs">
              {hud.combatHint}
            </div>
          )}

          {/* Inventory Drawer (HP only opens from here) */}
          {invOpen && (
            <div className="pointer-events-auto fixed bottom-14 left-1/2 z-40 w-[308px] max-w-[94vw] -translate-x-1/2 rounded-xl border border-amber-500/40 bg-neutral-950/95 p-3 shadow-2xl backdrop-blur-md">
              <div className="mb-2 flex items-center justify-between border-b border-white/10 pb-2">
                <div className="flex items-center gap-1.5 text-xs font-bold text-amber-300">
                  <Backpack className="h-4 w-4" />
                  Tas &amp; Inventori
                </div>
                <button
                  type="button"
                  onClick={() => setInvOpen(false)}
                  className="rounded p-1 text-neutral-400 hover:bg-neutral-800 hover:text-white"
                >
                  <X className="h-4 w-4" />
                </button>
              </div>
              <div className="flex flex-col gap-2">
                <button
                  type="button"
                  onClick={() => {
                    setInvOpen(false);
                    setPhoneOpen(true);
                  }}
                  className="flex items-center justify-between rounded-lg border border-sky-500/40 bg-sky-950/50 px-3 py-2 text-left text-xs font-semibold text-sky-100 hover:bg-sky-900/60"
                >
                  <span className="flex items-center gap-2">
                    <Smartphone className="h-4 w-4 text-sky-300" />
                    Handphone (Nusantara Smart)
                  </span>
                  <span className="rounded bg-sky-500/20 px-1.5 py-0.5 text-[10px] text-sky-200">
                    Buka HP
                  </span>
                </button>

                <button
                  type="button"
                  onClick={() => {
                    engineRef.current?.setPistolEquipped(false);
                    setInvOpen(false);
                  }}
                  className={`flex items-center justify-between rounded-lg border px-3 py-2 text-left text-xs font-semibold ${
                    !hud.pistolEquipped
                      ? 'border-emerald-500/60 bg-emerald-950/50 text-emerald-100'
                      : 'border-white/10 bg-neutral-900/80 text-neutral-200 hover:bg-neutral-800'
                  }`}
                >
                  <span>Tangan Kosong (Kombo Pukul)</span>
                  <span className="text-[10px] text-neutral-400">
                    {!hud.pistolEquipped ? 'Aktif' : 'Pilih'}
                  </span>
                </button>

                <button
                  type="button"
                  onClick={() => {
                    if (hud.pistolOwned) {
                      engineRef.current?.setPistolEquipped(!hud.pistolEquipped);
                      setInvOpen(false);
                    } else {
                      showNotice('Beli Pistol 9mm di Toko Senjata Gurun (cek HP > Pesan).');
                    }
                  }}
                  className={`flex items-center justify-between rounded-lg border px-3 py-2 text-left text-xs font-semibold ${
                    hud.pistolEquipped
                      ? 'border-red-500/60 bg-red-950/60 text-red-100'
                      : 'border-white/10 bg-neutral-900/80 text-neutral-200 hover:bg-neutral-800'
                  }`}
                >
                  <span className="flex items-center gap-2">
                    <Crosshair className="h-4 w-4 text-red-300" />
                    Pistol 9mm Semi-Auto
                  </span>
                  <span className="text-[10px] text-neutral-300">
                    {hud.pistolOwned
                      ? `${hud.ammoInMag ?? 0}/${hud.ammoReserve ?? 0} ${hud.pistolEquipped ? '· Lepas' : '· Pakai'}`
                      : 'Belum punya'}
                  </span>
                </button>
              </div>
            </div>
          )}

          {/* Smartphone Overlay (strictly rendered only after opened from Inventory) */}
          {phoneOpen && (
            <SmartphoneOverlay
              cash={profile?.cash ?? 0}
              bank={profile?.bankBalance ?? 0}
              timeOfDay={hud.timeOfDay}
              pistolOwned={Boolean(hud.pistolOwned)}
              ammo={(hud.ammoInMag ?? 0) + (hud.ammoReserve ?? 0)}
              onClose={() => setPhoneOpen(false)}
              onTeleportGunShop={() => engineRef.current?.teleportToGunShop()}
              onToggleDuty={(job) => {
                if (!profile) return;
                if (job === 'citizen') {
                  void handleJobAction('citizen', false);
                } else {
                  const nextDuty = profile.jobCode === job ? !profile.isOnDuty : true;
                  void handleJobAction(job, nextDuty);
                }
              }}
              onNotify={(msg) => showNotice(msg)}
            />
          )}

          {/* Desert Illegal Gun Shop Modal */}
          {gunShopOpen && (
            <div className="pointer-events-auto fixed inset-0 z-50 flex items-center justify-center bg-black/65 p-4 backdrop-blur-sm">
              <div className="w-full max-w-sm rounded-xl border border-red-500/60 bg-neutral-950/95 p-4 shadow-2xl">
                <div className="mb-3 flex items-center justify-between border-b border-red-500/30 pb-2">
                  <div>
                    <h2 className="text-sm font-bold text-red-300">
                      Toko Senjata Gurun — Pasar Gelap
                    </h2>
                    <p className="text-[11px] text-neutral-400">
                      Tunai Anda: <span className="font-semibold text-emerald-300">{formatIDR(profile?.cash ?? 0)}</span>
                    </p>
                  </div>
                  <button
                    type="button"
                    onClick={() => setGunShopOpen(false)}
                    className="rounded p-1 text-neutral-400 hover:bg-neutral-800 hover:text-white"
                  >
                    <X className="h-4 w-4" />
                  </button>
                </div>

                <div className="flex flex-col gap-2.5">
                  <div className="flex items-center justify-between rounded-lg border border-white/10 bg-neutral-900/90 p-3">
                    <div>
                      <div className="text-xs font-bold text-white">Pistol 9mm Semi-Auto</div>
                      <div className="text-[10px] text-neutral-400">
                        Bonus 15 peluru mag + 15 cadangan
                      </div>
                    </div>
                    <button
                      type="button"
                      onClick={() => {
                        if (!profile) return;
                        if (profile.cash < 350000) {
                          showNotice('Uang tunai tidak cukup (butuh Rp 350.000).');
                          return;
                        }
                        void handleEconomyReward('withdraw', -350000, 0, 'Beli Pistol 9mm (Pasar Gelap)').then(
                          (ok) => {
                            if (ok) {
                              engineRef.current?.grantGunShopPurchase('pistol_9mm');
                              showNotice('Pistol 9mm berhasil dibeli & langsung dipegang!');
                            }
                          },
                        );
                      }}
                      className="rounded-lg bg-red-600 px-3 py-1.5 text-[11px] font-bold text-white hover:bg-red-500"
                    >
                      Rp 350.000
                    </button>
                  </div>

                  <div className="flex items-center justify-between rounded-lg border border-white/10 bg-neutral-900/90 p-3">
                    <div>
                      <div className="text-xs font-bold text-white">Peluru 9mm (Isi 15)</div>
                      <div className="text-[10px] text-neutral-400">
                        Stok saat ini: {hud.ammoInMag ?? 0}/{hud.ammoReserve ?? 0}
                      </div>
                    </div>
                    <button
                      type="button"
                      onClick={() => {
                        if (!profile) return;
                        if (profile.cash < 45000) {
                          showNotice('Uang tunai tidak cukup (butuh Rp 45.000).');
                          return;
                        }
                        void handleEconomyReward('withdraw', -45000, 0, 'Beli Peluru 9mm (x15)').then(
                          (ok) => {
                            if (ok) {
                              engineRef.current?.grantGunShopPurchase('ammo_9mm');
                              showNotice('+15 Peluru 9mm ditambahkan ke tas!');
                            }
                          },
                        );
                      }}
                      className="rounded-lg bg-amber-600 px-3 py-1.5 text-[11px] font-bold text-white hover:bg-amber-500"
                    >
                      Rp 45.000
                    </button>
                  </div>
                </div>
              </div>
            </div>
          )}

          {/* Mobile / Touch Virtual Controls */}
          {mobileControlsOn && !dockOpen && (
            <MobileControls
              hud={hud}
              onMove={(x, y) => engineRef.current?.setTouchMove(x, y)}
              onActions={(partial) => engineRef.current?.setTouchActions(partial)}
              onClear={() => engineRef.current?.clearTouchControls()}
              onContextAction={() => engineRef.current?.triggerContextAction()}
              onToggleCrouch={() => engineRef.current?.toggleCrouch()}
              onCycleCamera={() => engineRef.current?.cycleCameraMode()}
              onToggleHeadlights={() => engineRef.current?.toggleHeadlights()}
              onToggleSiren={() => engineRef.current?.toggleSiren()}
              onHornChange={(active) => engineRef.current?.setHornActive(active)}
              onToggleSignal={(side) => engineRef.current?.toggleSignal(side)}
              onResetVehicle={() => engineRef.current?.resetActiveVehicle()}
              onPunch={() => engineRef.current?.triggerPunch()}
              onShoot={() => engineRef.current?.triggerShoot()}
              onReload={() => engineRef.current?.reloadPistol()}
            />
          )}

          {/* Collapsible Bottom Control Dock (Collapsed by default so 3D viewport stays open) */}
          <div className="absolute bottom-0 left-0 right-0 z-30 flex flex-col items-center">
            <div className="flex max-w-full items-center overflow-x-auto">
              <button
                onClick={() => setDockOpen((v) => !v)}
                className="flex shrink-0 items-center gap-1.5 border-x border-t border-neutral-700 bg-neutral-950/92 px-3 py-1 text-[11px] font-medium text-neutral-200 hover:bg-neutral-900 sm:gap-2 sm:px-4 sm:text-xs"
              >
                {dockOpen ? <ChevronDown className="h-3.5 w-3.5" /> : <ChevronUp className="h-3.5 w-3.5" />}
                <span>{dockOpen ? 'Tutup Panel' : 'Panel'}</span>
                <span className="hidden sm:inline">Benchmark</span>
                <span className="ml-1 hidden text-[11px] text-neutral-500 lg:inline">
                  [WASD] Gerak · [C] Jongkok · [F] Pukul/Mobil · [G] Tembak · [R] Reload
                </span>
              </button>
              <button
                onClick={() => {
                  setInvOpen((v) => !v);
                  setDockOpen(false);
                }}
                className={`flex shrink-0 items-center gap-1 border-r border-t px-2.5 py-1 text-[11px] font-medium sm:gap-1.5 sm:px-3 sm:text-xs ${
                  invOpen
                    ? 'border-amber-600/80 bg-amber-950/90 text-amber-200 hover:bg-amber-900'
                    : 'border-neutral-700 bg-neutral-950/92 text-neutral-300 hover:bg-neutral-900'
                }`}
                title="Buka tas / inventori (keluarkan Handphone & senjata dari sini)"
              >
                <Backpack className="h-3.5 w-3.5" />
                <span>Tas</span>
              </button>
              <button
                onClick={() => setMobileControlsOn((v) => !v)}
                className={`flex shrink-0 items-center gap-1 border-r border-t px-2.5 py-1 text-[11px] font-medium sm:gap-1.5 sm:px-3 sm:text-xs ${
                  mobileControlsOn
                    ? 'border-emerald-600/80 bg-emerald-950/90 text-emerald-200 hover:bg-emerald-900'
                    : 'border-neutral-700 bg-neutral-950/92 text-neutral-300 hover:bg-neutral-900'
                }`}
                title="Tampilkan / sembunyikan kontrol sentuh HP"
              >
                <Gamepad2 className="h-3.5 w-3.5" />
                <span>Kontrol HP</span>
              </button>
              <button
                onClick={() => engineRef.current?.toggleAudioMuted()}
                className={`flex shrink-0 items-center gap-1 border-r border-t px-2.5 py-1 text-[11px] font-medium sm:gap-1.5 sm:px-3 sm:text-xs ${
                  hud.audioMuted
                    ? 'border-neutral-700 bg-neutral-950/92 text-neutral-500 hover:text-neutral-200'
                    : 'border-sky-700/70 bg-sky-950/85 text-sky-200 hover:bg-sky-900'
                }`}
                title={hud.audioMuted ? 'Nyalakan suara kendaraan' : 'Matikan suara kendaraan'}
              >
                {hud.audioMuted ? (
                  <VolumeX className="h-3.5 w-3.5" />
                ) : (
                  <Volume2 className="h-3.5 w-3.5" />
                )}
                <span className="hidden sm:inline">{hud.audioMuted ? 'Bisu' : 'Suara'}</span>
              </button>
              <button
                onClick={() => {
                  setDockTab('assets');
                  setDockOpen(true);
                }}
                className="flex shrink-0 items-center gap-1 border-r border-t border-amber-600/70 bg-amber-950/90 px-2.5 py-1 text-[11px] font-medium text-amber-200 hover:bg-amber-900 sm:gap-1.5 sm:px-3 sm:text-xs"
              >
                <Upload className="h-3.5 w-3.5" />
                <span>Impor 3D</span>
                <span className="hidden sm:inline">(.glb)</span>
              </button>
            </div>

            {dockOpen && (
              <div className="max-h-[72vh] w-full max-w-5xl overflow-y-auto border-x border-t border-neutral-700 bg-neutral-950/95 px-4 py-3 shadow-2xl">
                <div className="mb-3 flex flex-wrap items-center gap-1 border-b border-neutral-800 pb-2">
                  {[
                    { id: 'qc', label: 'Studio QC & PBR', icon: ScanEye },
                    { id: 'graphics', label: 'Grafik & Waktu', icon: SlidersHorizontal },
                    { id: 'garage', label: 'Garasi & Warna', icon: Car },
                    { id: 'roleplay', label: 'Job & Bank RP', icon: Shield },
                    { id: 'assets', label: 'Pipeline GLB', icon: Box },
                    { id: 'chat', label: 'Radio & Chat', icon: MessageSquare },
                  ].map((t) => {
                    const Icon = t.icon;
                    return (
                      <button
                        key={t.id}
                        onClick={() => setDockTab(t.id as DockTab)}
                        className={`flex items-center gap-1.5 px-3 py-1.5 text-xs font-medium transition ${
                          dockTab === t.id
                            ? 'bg-amber-600 text-white'
                            : 'text-neutral-400 hover:bg-neutral-900 hover:text-neutral-100'
                        }`}
                      >
                        <Icon className="h-3.5 w-3.5" />
                        {t.label}
                      </button>
                    );
                  })}
                </div>

                {dockTab === 'qc' && (
                  <div className="space-y-3 text-xs">
                    {/* Performance & Memory KPI Bar */}
                    <div className="grid grid-cols-3 gap-1.5 md:grid-cols-6 font-mono">
                      {[
                        { k: 'FPS', v: `${hud.fps}` },
                        { k: 'Frame Time', v: `${hud.frameTimeMs} ms` },
                        { k: 'Draw Calls', v: `${hud.drawCalls}` },
                        { k: 'Triangles', v: hud.triangles.toLocaleString('id-ID') },
                        { k: 'Hero LOD', v: `LOD ${hud.activeLodLevel}` },
                        { k: 'Est. VRAM', v: `${hud.vramMB} MB` },
                      ].map((kpi) => (
                        <div key={kpi.k} className="border border-neutral-800 bg-neutral-900 px-2.5 py-1.5">
                          <div className="text-[10px] uppercase text-neutral-500">{kpi.k}</div>
                          <div className="text-xs font-semibold text-amber-300">{kpi.v}</div>
                        </div>
                      ))}
                    </div>

                    <div className="grid grid-cols-1 gap-3 md:grid-cols-3">
                      {/* QC Camera Focus Targets */}
                      <div>
                        <p className="mb-1.5 font-semibold text-neutral-300">
                          Fokus Kamera Inspeksi (Seret mouse untuk orbit)
                        </p>
                        <div className="grid grid-cols-2 gap-1">
                          {([
                            { id: 'vehicle_ext', label: 'GT-R Eksterior' },
                            { id: 'vehicle_int', label: 'Kokpit Kulit' },
                            { id: 'character', label: 'Karakter' },
                            { id: 'hospital', label: 'RS Nusantara' },
                            { id: 'police', label: 'Polres Metro' },
                            { id: 'bank', label: 'Bank Nusantara' },
                          ] as { id: QCFocusTarget; label: string }[]).map((target) => (
                            <button
                              key={target.id}
                              onClick={() => engineRef.current?.setQCFocus(target.id)}
                              className={`border px-2 py-1 text-left transition ${
                                hud.qcFocus === target.id
                                  ? 'border-amber-500 bg-amber-600/20 text-amber-200'
                                  : 'border-neutral-700 bg-neutral-900 text-neutral-300 hover:border-neutral-500'
                              }`}
                            >
                              {target.label}
                            </button>
                          ))}
                        </div>
                        {hud.qcFocus !== 'none' && (
                          <button
                            onClick={() => engineRef.current?.setQCFocus('none')}
                            className="mt-1.5 w-full border border-neutral-600 bg-neutral-800 py-1 text-neutral-200 hover:bg-neutral-700"
                          >
                            Kembali ke Kamera Bermain
                          </button>
                        )}
                        <p className="mt-2.5 mb-1 font-semibold text-neutral-300">
                          Pindah Wilayah (Peta 10×10 km)
                        </p>
                        <div className="grid grid-cols-2 gap-1 sm:grid-cols-4">
                          <button
                            onClick={() => engineRef.current?.teleportToRegion('city')}
                            className="border border-sky-700/70 bg-sky-950/50 px-1.5 py-1 text-[11px] text-sky-200 hover:bg-sky-900/60"
                          >
                            Kota Besar
                          </button>
                          <button
                            onClick={() => engineRef.current?.teleportToRegion('forest')}
                            className="border border-emerald-700/70 bg-emerald-950/50 px-1.5 py-1 text-[11px] text-emerald-200 hover:bg-emerald-900/60"
                          >
                            Hutan
                          </button>
                          <button
                            onClick={() => engineRef.current?.teleportToRegion('desert')}
                            className="border border-amber-700/70 bg-amber-950/50 px-1.5 py-1 text-[11px] text-amber-200 hover:bg-amber-900/60"
                          >
                            Gurun
                          </button>
                          <button
                            onClick={() => engineRef.current?.teleportToRegion('mountain')}
                            className="border border-cyan-700/70 bg-cyan-950/50 px-1.5 py-1 text-[11px] text-cyan-200 hover:bg-cyan-900/60"
                          >
                            Gunung
                          </button>
                        </div>
                      </div>

                      {/* Lighting & LOD Controls */}
                      <div className="space-y-2.5">
                        <div>
                          <p className="mb-1.5 font-semibold text-neutral-300">Preset Pencahayaan</p>
                          <div className="flex gap-1">
                            <button
                              onClick={() => handleLightingPreset('day')}
                              className="flex flex-1 items-center justify-center gap-1 border border-neutral-700 bg-neutral-900 py-1.5 hover:border-amber-500"
                            >
                              <Sun className="h-3.5 w-3.5 text-yellow-400" /> Siang
                            </button>
                            <button
                              onClick={() => handleLightingPreset('sunset')}
                              className="flex flex-1 items-center justify-center gap-1 border border-neutral-700 bg-neutral-900 py-1.5 hover:border-amber-500"
                            >
                              <Sunset className="h-3.5 w-3.5 text-orange-400" /> Sore
                            </button>
                            <button
                              onClick={() => handleLightingPreset('night')}
                              className="flex flex-1 items-center justify-center gap-1 border border-neutral-700 bg-neutral-900 py-1.5 hover:border-amber-500"
                            >
                              <Moon className="h-3.5 w-3.5 text-sky-400" /> Malam
                            </button>
                          </div>
                        </div>
                        <div>
                          <p className="mb-1.5 font-semibold text-neutral-300">Uji Level Detail (THREE.LOD)</p>
                          <div className="flex gap-1">
                            {(['auto', 0, 1, 2] as VehicleLODOverride[]).map((lv) => (
                              <button
                                key={String(lv)}
                                onClick={() => {
                                  setLodOverride(lv);
                                  engineRef.current?.setVehicleLODOverride(lv);
                                }}
                                className={`flex-1 border py-1 font-mono text-[11px] uppercase ${
                                  lodOverride === lv
                                    ? 'border-amber-500 bg-amber-600/20 text-amber-300'
                                    : 'border-neutral-700 bg-neutral-900 text-neutral-400'
                                }`}
                              >
                                {lv === 'auto' ? 'AUTO' : `L${lv}`}
                              </button>
                            ))}
                          </div>
                        </div>
                      </div>

                      {/* Real 6-Channel PBR Map Inspector */}
                      <div>
                        <div className="mb-1.5 flex items-center justify-between">
                          <span className="font-semibold text-neutral-300">
                            Inspektor Peta PBR ({pbrMaps.length}/6)
                          </span>
                          {activePbrSet && (
                            <span className="font-mono text-[10px] text-emerald-400">
                              Seam Δ: {activePbrSet.seamScore.toFixed(1)}
                            </span>
                          )}
                        </div>
                        <div className="mb-1.5 flex flex-wrap gap-1">
                          {pbrMaps.map((m) => (
                            <button
                              key={m.id}
                              onClick={() => setSelectedPbrId(m.id)}
                              className={`border px-1.5 py-0.5 text-[10px] capitalize ${
                                activePbrSet?.id === m.id
                                  ? 'border-amber-500 bg-amber-600/20 text-amber-200'
                                  : 'border-neutral-700 bg-neutral-900 text-neutral-400'
                              }`}
                            >
                              {m.id}
                            </button>
                          ))}
                        </div>
                        {activePbrSet ? (
                          <div className="grid grid-cols-6 gap-1">
                            {([
                              { k: 'albedo', l: 'Alb' },
                              { k: 'normal', l: 'Nrm' },
                              { k: 'roughness', l: 'Rgh' },
                              { k: 'metalness', l: 'Mtl' },
                              { k: 'ao', l: 'AO' },
                              { k: 'height', l: 'Hgt' },
                            ] as const).map((ch) => (
                              <div key={ch.k} className="text-center">
                                <img
                                  src={activePbrSet.previews[ch.k]}
                                  alt={`${activePbrSet.label} ${ch.l}`}
                                  className="aspect-square w-full border border-neutral-700 object-cover"
                                />
                                <span className="text-[9px] uppercase text-neutral-400">{ch.l}</span>
                              </div>
                            ))}
                          </div>
                        ) : (
                          <p className="text-[11px] text-neutral-500">
                            Mengekstrak 6 kanal PBR dari tekstur sumber...
                          </p>
                        )}
                      </div>
                    </div>
                  </div>
                )}

                {dockTab === 'graphics' && (
                  <div className="grid grid-cols-1 gap-4 md:grid-cols-3 text-xs">
                    <div>
                      <p className="mb-1.5 font-semibold text-neutral-300">Preset 1080p PC</p>
                      <div className="flex gap-1.5">
                        {(['medium', 'high', 'ultra'] as QualityPreset[]).map((p) => (
                          <button
                            key={p}
                            onClick={() => {
                              setPreset(p);
                              engineRef.current?.setQualityPreset(p);
                            }}
                            className={`flex-1 border px-2 py-1.5 uppercase font-semibold ${
                              preset === p
                                ? 'border-amber-500 bg-amber-600/20 text-amber-300'
                                : 'border-neutral-700 bg-neutral-900 text-neutral-400'
                            }`}
                          >
                            {p}
                          </button>
                        ))}
                      </div>
                    </div>

                    <div>
                      <div className="mb-1.5 flex items-center justify-between">
                        <span className="font-semibold text-neutral-300">Waktu Kota</span>
                        <span className="flex items-center gap-1 font-mono text-amber-400">
                          {timeOfDay >= 6 && timeOfDay < 18 ? (
                            <Sun className="h-3.5 w-3.5" />
                          ) : (
                            <Moon className="h-3.5 w-3.5" />
                          )}
                          {Math.floor(timeOfDay).toString().padStart(2, '0')}:
                          {Math.floor((timeOfDay % 1) * 60)
                            .toString()
                            .padStart(2, '0')}
                        </span>
                      </div>
                      <input
                        type="range"
                        min={0}
                        max={23.9}
                        step={0.2}
                        value={timeOfDay}
                        onChange={(e) => {
                          const h = Number(e.target.value);
                          setTimeOfDay(h);
                          engineRef.current?.setTimeOfDay(h);
                        }}
                        className="w-full accent-amber-500"
                      />
                    </div>

                    <div>
                      <p className="mb-1.5 font-semibold text-neutral-300">Mode Kamera</p>
                      <div className="flex gap-1.5">
                        {([
                          { id: 'third_person', label: '3rd Person' },
                          { id: 'orbit_inspect', label: 'Inspeksi' },
                          { id: 'cockpit', label: 'Kokpit' },
                        ] as { id: CameraMode; label: string }[]).map((cm) => (
                          <button
                            key={cm.id}
                            onClick={() => engineRef.current?.setCameraMode(cm.id)}
                            className={`flex-1 border px-2 py-1.5 font-medium ${
                              hud.cameraMode === cm.id
                                ? 'border-amber-500 bg-amber-600/20 text-amber-300'
                                : 'border-neutral-700 bg-neutral-900 text-neutral-400'
                            }`}
                          >
                            {cm.label}
                          </button>
                        ))}
                      </div>
                    </div>
                  </div>
                )}

                {dockTab === 'garage' && (
                  <div className="grid grid-cols-1 gap-4 md:grid-cols-3 text-xs">
                    <div>
                      <p className="mb-1.5 font-semibold text-neutral-300">Fokus Kendaraan</p>
                      <div className="flex flex-col gap-1.5">
                        {[
                          { id: 'gtr_hero_1', label: 'Nusantara GT-R (Hero Coupe)' },
                          { id: 'police_cruiser_1', label: 'Polres Patrol Interceptor' },
                          { id: 'ambulance_1', label: 'RS Nusantara Ambulance' },
                        ].map((v) => (
                          <button
                            key={v.id}
                            onClick={() => engineRef.current?.focusVehicle(v.id)}
                            className="border border-neutral-700 bg-neutral-900 px-2.5 py-1.5 text-left hover:border-amber-500"
                          >
                            {v.label}
                          </button>
                        ))}
                      </div>
                      <p className="mb-1.5 mt-3 font-semibold text-neutral-300">
                        Suara per Kategori Mobil
                      </p>
                      <div className="grid grid-cols-1 gap-1 sm:grid-cols-2 md:grid-cols-1">
                        {VEHICLE_SOUND_PROFILE_LIST.map((sp) => {
                          const targetVehId =
                            sp.group === 'police'
                              ? 'police_cruiser_1'
                              : sp.group === 'ambulance'
                                ? 'ambulance_1'
                                : 'gtr_hero_1';
                          return (
                            <button
                              key={sp.id}
                              type="button"
                              onClick={() =>
                                engineRef.current?.setVehicleSoundProfile(
                                  targetVehId,
                                  sp.id as VehicleSoundProfileId,
                                )
                              }
                              className="flex items-center justify-between border border-neutral-800 bg-neutral-900/80 px-2 py-1 text-left text-[10px] text-neutral-300 hover:border-sky-500 hover:text-white"
                            >
                              <span className="truncate">{sp.label}</span>
                              <Volume2 className="ml-1.5 h-3 w-3 shrink-0 text-sky-400" />
                            </button>
                          );
                        })}
                      </div>
                    </div>

                    <div>
                      <p className="mb-1.5 font-semibold text-neutral-300">Cat Metalik Clearcoat (GT-R)</p>
                      <div className="grid grid-cols-3 gap-1.5">
                        {PAINT_SWATCHES.map((s) => (
                          <button
                            key={s.hex}
                            onClick={() => void handlePaintChange(s.hex, interiorTheme)}
                            className={`flex items-center gap-1.5 border px-2 py-1.5 ${
                              paintColor === s.hex ? 'border-amber-400' : 'border-neutral-700'
                            }`}
                          >
                            <span
                              className="h-3.5 w-3.5 shrink-0 border border-white/20"
                              style={{ backgroundColor: s.hex }}
                            />
                            <span className="truncate text-[10px]">{s.name.split(' ')[0]}</span>
                          </button>
                        ))}
                      </div>
                    </div>

                    <div>
                      <p className="mb-1.5 font-semibold text-neutral-300">Tema Interior Kabin</p>
                      <div className="flex flex-col gap-1.5">
                        {([
                          { id: 'obsidian_red', label: 'Obsidian Crimson Leather' },
                          { id: 'tan_executive', label: 'Executive Saddle Tan' },
                          { id: 'carbon_slate', label: 'Carbon Slate Sport' },
                        ] as { id: InteriorThemeId; label: string }[]).map((th) => (
                          <button
                            key={th.id}
                            onClick={() => void handlePaintChange(paintColor, th.id)}
                            className={`border px-2.5 py-1.5 text-left ${
                              interiorTheme === th.id
                                ? 'border-amber-500 bg-amber-600/20 text-amber-300'
                                : 'border-neutral-700 bg-neutral-900 text-neutral-300'
                            }`}
                          >
                            {th.label}
                          </button>
                        ))}
                      </div>
                    </div>
                  </div>
                )}

                {dockTab === 'roleplay' && (
                  <div className="grid grid-cols-1 gap-4 md:grid-cols-2 text-xs">
                    <div className="space-y-2">
                      <p className="font-semibold text-neutral-300">
                        Status Pekerjaan (Kunci: 1 Karakter = 1 Job)
                      </p>
                      <div className="flex flex-wrap gap-2">
                        <button
                          onClick={() =>
                            void handleJobAction(
                              'police',
                              profile?.jobCode === 'police' ? !profile.isOnDuty : true,
                            )
                          }
                          className="flex items-center gap-1.5 border border-blue-700 bg-blue-950/60 px-3 py-1.5 text-blue-200 hover:bg-blue-900"
                        >
                          <Shield className="h-3.5 w-3.5" />
                          {profile?.jobCode === 'police' && profile.isOnDuty
                            ? 'Off Duty Polisi'
                            : 'On Duty Polisi'}
                        </button>
                        <button
                          onClick={() =>
                            void handleJobAction(
                              'nurse',
                              profile?.jobCode === 'nurse' ? !profile.isOnDuty : true,
                            )
                          }
                          className="flex items-center gap-1.5 border border-teal-700 bg-teal-950/60 px-3 py-1.5 text-teal-200 hover:bg-teal-900"
                        >
                          <HeartPulse className="h-3.5 w-3.5" />
                          {profile?.jobCode === 'nurse' && profile.isOnDuty
                            ? 'Off Duty Perawat'
                            : 'On Duty Perawat'}
                        </button>
                        {profile?.jobCode !== 'citizen' && (
                          <button
                            onClick={() => void handleJobAction('citizen', false)}
                            className="border border-neutral-600 bg-neutral-900 px-3 py-1.5 text-neutral-300 hover:bg-neutral-800"
                          >
                            Lepas Pekerjaan
                          </button>
                        )}
                      </div>
                    </div>

                    <div className="space-y-2">
                      <p className="font-semibold text-neutral-300">Layanan Bank Nusantara</p>
                      <div className="flex flex-wrap gap-2">
                        <button
                          onClick={() =>
                            void handleEconomyReward('deposit', -50000, 50000, 'Setor Tunai ke Bank')
                          }
                          className="border border-emerald-700 bg-emerald-950/60 px-3 py-1.5 text-emerald-200 hover:bg-emerald-900"
                        >
                          Setor Rp 50.000
                        </button>
                        <button
                          onClick={() =>
                            void handleEconomyReward('withdraw', 50000, -50000, 'Tarik Tunai ATM')
                          }
                          className="border border-amber-700 bg-amber-950/60 px-3 py-1.5 text-amber-200 hover:bg-amber-900"
                        >
                          Tarik Rp 50.000
                        </button>
                      </div>
                    </div>
                  </div>
                )}

                {dockTab === 'assets' && (
                  <GLBPipelinePanel
                    savedModels={savedModels}
                    pendingGLB={pendingGLB}
                    savingGLB={savingGLB}
                    loadingGLBSlot={loadingGLBSlot}
                    deletingSlot={deletingSlot}
                    busyMetaSlot={busyMetaSlot}
                    assetStatus={assetStatus}
                    glbReport={glbReport}
                    isAdmin={isAdmin}
                    adminEmailHint={ADMIN_EMAILS.join(' / ')}
                    onRefresh={() => void refreshSavedModels()}
                    onUploadSelect={(slot, file) => void handleGLBUpload(slot, file)}
                    onSavePending={() => void handleSavePermanentGLB()}
                    onCancelPending={() => void handleCancelGLBPreview()}
                    onDelete={(slot) => void handleDeletePermanentGLB(slot)}
                    onRename={(slot, nextName) => void handleRenameGLB(slot, nextName)}
                    onPlaceAtPlayer={(slot) => void handlePlaceGLBAtPlayer(slot)}
                    onSavePose={(slot, pose) => void handleSaveGLBPose(slot, pose)}
                    onToggleSpawn={(slot, nextSpawned) => void handleToggleGLBSpawn(slot, nextSpawned)}
                    onFocusModel={(slot) => handleFocusGLB(slot)}
                  />
                )}

                {dockTab === 'chat' && (
                  <div className="flex flex-col gap-2 text-xs">
                    <div className="h-28 overflow-y-auto border border-neutral-800 bg-neutral-900 p-2 space-y-1">
                      {messages.length === 0 ? (
                        <p className="text-neutral-500">Belum ada pesan radio kota.</p>
                      ) : (
                        messages.map((m, i) => (
                          <div key={i}>
                            <span
                              className={
                                m.role === 'police'
                                  ? 'font-bold text-blue-400'
                                  : m.role === 'nurse'
                                    ? 'font-bold text-teal-400'
                                    : m.role === 'system'
                                      ? 'font-bold text-amber-400'
                                      : 'font-bold text-neutral-200'
                              }
                            >
                              [{m.sender}]
                            </span>{' '}
                            <span className="text-neutral-300">{m.text}</span>
                          </div>
                        ))
                      )}
                    </div>
                    <div className="flex gap-2">
                      <input
                        value={chatDraft}
                        onChange={(e) => setChatDraft(e.target.value)}
                        onKeyDown={(e) => {
                          if (e.key === 'Enter') handleSendChat();
                        }}
                        placeholder="Kirim pesan radio / RP ke pemain online..."
                        className="flex-1 border border-neutral-700 bg-neutral-900 px-3 py-1.5 text-white outline-none focus:border-amber-500"
                      />
                      <button
                        onClick={handleSendChat}
                        className="bg-amber-600 px-4 py-1.5 font-semibold text-white hover:bg-amber-500"
                      >
                        Kirim
                      </button>
                    </div>
                  </div>
                )}
              </div>
            )}
          </div>
        </>
      )}
    </div>
  );
}
