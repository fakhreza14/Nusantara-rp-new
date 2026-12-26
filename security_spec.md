# Security Specification — Nusantara Life RP v2 Firestore Rules

## 1. Data Invariants
1. A player can only read or write their own `/users/{uid}`, `/characters/{uid}`, `/vehicles/{vehicleId}`, and `/ledger/{entryId}` records.
2. **PII Isolation**: `/users/{uid}` contains `email` and is strictly restricted to `isOwner(userId)`. Blanket signed-in reads are forbidden.
3. **One Job Per Character Lock**: `jobCode` can only be `'citizen'`, `'police'`, or `'nurse'`. A character may only transition to `'police'` or `'nurse'` from `'citizen'`, and must resign back to `'citizen'` (`isOnDuty: false`, `outfitId: 'civilian'`) before taking another job.
4. **Uniform Integrity**: `outfitId` must match `'civilian'` when `isOnDuty == false`, `'police'` when `jobCode == 'police' && isOnDuty == true`, and `'nurse'` when `jobCode == 'nurse' && isOnDuty == true`.
5. **Immutable Ledger & Ownership**: `/ledger/{entryId}` is append-only (`update` and `delete` denied). `ownerId` and `createdAt` are immutable across all collections.
6. **Temporal Integrity**: `createdAt` and `updatedAt` must equal `request.time`.

## 2. Dirty Dozen Attack Payloads (Expected: PERMISSION_DENIED)
1. **Cross-user read** on `/users/other_uid`
2. **Identity spoof** creating `/characters/my_uid` with `ownerId: "victim_uid"`
3. **Shadow field injection** adding `isAdmin: true` on `/characters/my_uid`
4. **Direct job switch** updating `jobCode: "nurse"` directly from `"police"` without resigning to `"citizen"`
5. **Fake duty uniform** setting `outfitId: "police"` while `jobCode: "citizen"`
6. **Oversized ID poisoning** writing to `/vehicles/<200-char-junk>`
7. **Economy overflow** setting `cash: 999999999999`
8. **Invalid hex paint** setting `paintColor: "javascript:alert(1)"`
9. **Client timestamp forgery** setting `createdAt: "2020-01-01T00:00:00Z"`
10. **Ledger tamper** calling `update` or `delete` on `/ledger/entry_1`
11. **Unverified email write** where `request.auth.token.email_verified == false`
12. **Unscoped list query** attempting `list` on `/vehicles` without `where('ownerId', '==', uid)`
