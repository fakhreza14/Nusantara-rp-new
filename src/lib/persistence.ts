import {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  collection,
  query,
  where,
  limit,
  getDocs,
  serverTimestamp,
  addDoc,
} from 'firebase/firestore';
import type { User } from 'firebase/auth';
import {
  db,
  OperationType,
  handleFirestoreError,
  getAuthDisplayName,
} from './firebase.ts';
import type {
  JobCode,
  OutfitId,
  VehicleModelId,
  InteriorThemeId,
} from '../game/types.ts';

export interface CharacterProfile {
  ownerId: string;
  characterName: string;
  jobCode: JobCode;
  isOnDuty: boolean;
  outfitId: OutfitId;
  cash: number;
  bankBalance: number;
  health: number;
  lastX: number;
  lastY: number;
  lastZ: number;
  lastYaw: number;
  activeVehicleId: string;
}

export interface VehicleRecord {
  id: string;
  ownerId: string;
  modelId: VehicleModelId;
  plate: string;
  paintColor: string;
  interiorTheme: InteriorThemeId;
  fuel: number;
}

const VALID_HEX = /^#[0-9A-Fa-f]{6}$/;

function clamp(v: number, min: number, max: number): number {
  return Math.max(min, Math.min(max, v));
}

function sanitizeName(name: string): string {
  const cleaned = name.trim().slice(0, 40);
  return cleaned.length >= 2 ? cleaned : 'Warga Baru';
}

export async function ensureUserAndCharacter(
  user: User,
  desiredName?: string,
): Promise<{ character: CharacterProfile; vehicles: VehicleRecord[] }> {
  const uid = user.uid;
  const email = (user.email || 'player@nusantara.rp').slice(0, 200);
  const displayName = getAuthDisplayName(user).slice(0, 64);

  // 1. User document
  const userPath = `users/${uid}`;
  try {
    const userRef = doc(db, 'users', uid);
    const snap = await getDoc(userRef);
    if (!snap.exists()) {
      await setDoc(userRef, {
        uid,
        email,
        displayName,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      });
    } else if (snap.data().displayName !== displayName || snap.data().email !== email) {
      await updateDoc(userRef, {
        displayName,
        email,
        updatedAt: serverTimestamp(),
      });
    }
  } catch (err) {
    handleFirestoreError(err, OperationType.WRITE, userPath);
  }

  // 2. Character document (1 character per UID)
  const charPath = `characters/${uid}`;
  let character: CharacterProfile;
  try {
    const charRef = doc(db, 'characters', uid);
    const snap = await getDoc(charRef);
    if (!snap.exists()) {
      const initialName = sanitizeName(desiredName || displayName);
      character = {
        ownerId: uid,
        characterName: initialName,
        jobCode: 'citizen',
        isOnDuty: false,
        outfitId: 'civilian',
        cash: 250000,
        bankBalance: 2500000,
        health: 100,
        lastX: 0,
        lastY: 0,
        lastZ: 34,
        lastYaw: Math.PI,
        activeVehicleId: 'gtr_hero_1',
      };
      await setDoc(charRef, {
        ...character,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      });
    } else {
      const d = snap.data();
      character = {
        ownerId: d.ownerId,
        characterName: d.characterName,
        jobCode: d.jobCode,
        isOnDuty: Boolean(d.isOnDuty),
        outfitId: d.outfitId,
        cash: Number(d.cash ?? 0),
        bankBalance: Number(d.bankBalance ?? 0),
        health: Number(d.health ?? 100),
        lastX: Number(d.lastX ?? 0),
        lastY: Number(d.lastY ?? 0),
        lastZ: Number(d.lastZ ?? 34),
        lastYaw: Number(d.lastYaw ?? Math.PI),
        activeVehicleId: String(d.activeVehicleId ?? 'gtr_hero_1'),
      };
      if (desiredName && sanitizeName(desiredName) !== character.characterName) {
        const nextName = sanitizeName(desiredName);
        await updateDoc(charRef, {
          characterName: nextName,
          updatedAt: serverTimestamp(),
        });
        character.characterName = nextName;
      }
    }
  } catch (err) {
    handleFirestoreError(err, OperationType.WRITE, charPath);
  }

  // 3. Owned vehicle record
  let vehicles: VehicleRecord[] = [];
  const vehPath = 'vehicles';
  try {
    const q = query(
      collection(db, vehPath),
      where('ownerId', '==', uid),
      limit(10),
    );
    const snap = await getDocs(q);
    if (snap.empty) {
      const defaultId = `veh_${uid.slice(0, 12)}_gtr`;
      const defaultVeh: Omit<VehicleRecord, 'id'> = {
        ownerId: uid,
        modelId: 'gtr_hero',
        plate: 'B 1945 NRP',
        paintColor: '#b91c1c',
        interiorTheme: 'obsidian_red',
        fuel: 100,
      };
      await setDoc(doc(db, 'vehicles', defaultId), {
        ...defaultVeh,
        createdAt: serverTimestamp(),
        updatedAt: serverTimestamp(),
      });
      vehicles = [{ id: defaultId, ...defaultVeh }];
    } else {
      vehicles = snap.docs.map((d) => {
        const v = d.data();
        return {
          id: d.id,
          ownerId: v.ownerId,
          modelId: v.modelId,
          plate: v.plate,
          paintColor: v.paintColor,
          interiorTheme: v.interiorTheme,
          fuel: Number(v.fuel ?? 100),
        };
      });
    }
  } catch (err) {
    handleFirestoreError(err, OperationType.LIST, vehPath);
  }

  return { character, vehicles };
}

export async function saveCharacterJobDuty(
  uid: string,
  jobCode: JobCode,
  isOnDuty: boolean,
): Promise<OutfitId> {
  const outfitId: OutfitId = !isOnDuty
    ? 'civilian'
    : jobCode === 'police'
      ? 'police'
      : jobCode === 'nurse'
        ? 'nurse'
        : 'civilian';
  const charPath = `characters/${uid}`;
  try {
    await updateDoc(doc(db, 'characters', uid), {
      jobCode,
      isOnDuty,
      outfitId,
      updatedAt: serverTimestamp(),
    });
    return outfitId;
  } catch (err) {
    handleFirestoreError(err, OperationType.UPDATE, charPath);
  }
}

export async function saveCharacterEconomy(
  uid: string,
  cash: number,
  bankBalance: number,
  ledger?: {
    kind: 'salary' | 'deposit' | 'withdraw' | 'ticket_reward' | 'medical_reward' | 'purchase';
    amount: number;
    note: string;
  },
): Promise<void> {
  const safeCash = Math.round(clamp(cash, 0, 50_000_000));
  const safeBank = Math.round(clamp(bankBalance, 0, 500_000_000));
  const charPath = `characters/${uid}`;
  try {
    await updateDoc(doc(db, 'characters', uid), {
      cash: safeCash,
      bankBalance: safeBank,
      updatedAt: serverTimestamp(),
    });
    if (ledger) {
      await addDoc(collection(db, 'ledger'), {
        ownerId: uid,
        kind: ledger.kind,
        amount: Math.round(clamp(ledger.amount, -10_000_000, 10_000_000)),
        note: ledger.note.trim().slice(0, 120) || 'Transaksi RP',
        createdAt: serverTimestamp(),
      });
    }
  } catch (err) {
    handleFirestoreError(err, OperationType.UPDATE, charPath);
  }
}

export async function saveCharacterPosition(
  uid: string,
  x: number,
  y: number,
  z: number,
  yaw: number,
  health = 100,
): Promise<void> {
  const charPath = `characters/${uid}`;
  try {
    await updateDoc(doc(db, 'characters', uid), {
      lastX: clamp(x, -125, 125),
      lastY: clamp(y, 0, 55),
      lastZ: clamp(z, -125, 125),
      lastYaw: ((((yaw + Math.PI) % (Math.PI * 2)) + Math.PI * 2) % (Math.PI * 2)) - Math.PI,
      health: Math.round(clamp(health, 0, 100)),
      updatedAt: serverTimestamp(),
    });
  } catch (err) {
    handleFirestoreError(err, OperationType.UPDATE, charPath);
  }
}

export async function saveVehiclePaint(
  vehicleId: string,
  paintColor: string,
  interiorTheme: InteriorThemeId,
  fuel = 100,
  plate = 'B 1945 NRP',
): Promise<void> {
  const safeColor = VALID_HEX.test(paintColor) ? paintColor : '#b91c1c';
  const vehPath = `vehicles/${vehicleId}`;
  try {
    await updateDoc(doc(db, 'vehicles', vehicleId), {
      paintColor: safeColor,
      interiorTheme,
      fuel: clamp(fuel, 0, 100),
      plate: plate.toUpperCase().replace(/[^A-Z0-9 ]/g, '').slice(0, 16) || 'B 1945 NRP',
      updatedAt: serverTimestamp(),
    });
  } catch (err) {
    handleFirestoreError(err, OperationType.UPDATE, vehPath);
  }
}
