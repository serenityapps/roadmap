# bill-split: spec v2 (round-1 findings resolved, 2026-12-25)

Round-1 resolutions: `reviews/round1/resolution-data.md`. Cross-app decisions applied: `reviews/round1/DECISIONS-round1.md`.

## 1. Summary
Split shared costs fairly without an account: a quick tip-and-split calculator for one bill, and groups (trips,
housemates) with expenses, equal/exact/share/percent splits, balances and the fewest payments to settle up. Each
group has one currency; expenses in other currencies use a rate you type (no network). No sync: a group travels as a
QR code, a text code you can paste into any chat, or a file, and importing the same group again merges the changes.
Repo `bill-split`, app id `org.serenityapps.billsplit` (no dash allowed in Android ids).
Store names: en **Split: Bills & Tips** · pt **Divide: Contas e Gorjetas** · es **Divide: Cuentas y Propinas**.
Stores: Google Play, then the App Store as the 7th iOS submission (PLATFORM §7.12: no built-in splitter).

## 2. Who it's for and the job
Friends on a trip, housemates, a table at a restaurant.
**Job:** "Work out who owes whom, fairly to the cent, and settle with as few payments as possible."
**Path from launch:** Quick split (tip helper) is **1 tap** from home; adding an expense to an existing group is
**2 taps** (group → "Add expense").

## 3. Why ours beats the built-in app, and incumbents
No built-in on iOS or Android (the iOS Calculator and Android's calculator have no tip or group features).
Incumbents (R#35): **Splitwise** 10M+; research complaints: a **daily cap on adding expenses in the free tier and
ads**; tip calculators with ads. Ours: unlimited groups and expenses, no ads, no account, no one sees your group
but the people you share it with. The honest tradeoff is no live sync; §5 explains why and how sharing works instead.

## 4. Feature list v1.0
| # | Feature | Acceptance criterion | Tier |
| --- | --- | --- | --- |
| F1 | Quick split: bill amount, optional tax, tip % chips with per-locale defaults (below) + "Custom", tip on pre-tax or total, people count, "round up each share" | R$ 187,40, 10% tip, 3 people → total R$ 206,14; each R$ 68,72 with round-up on (from 68,713…), and the panel shows "collects R$ 206,16"; per-locale chip sets and default tip match the table (test per locale); at 320 dp × 2.0 text the chips wrap onto lines (golden) | MVP |
| F2 | Groups: name, currency (ISO 4217, default from device locale), members (2–50) | Create "Rio" in BRL with 4 members → appears on home with R$ 0,00 total | MVP |
| F3 | Expenses: title, amount, paid by, date, split **equally** among chosen members; when a split leaves a remainder the expense says who pays the extra cent(s) | R$ 100,00 among 3 → 33,34 / 33,33 / 33,33 (remainder by member order, deterministic); sum exact; the expense shows "Ana pays 1 cent more (rounding)" (ICU plural for 2+ cents) | MVP |
| F4 | Split **exact amounts**, **shares** (weights) and **percent** | Exact amounts must sum to total (live "R$ 2,00 left to assign"; Save disabled until 0); percent must total 100,00% | MVP |
| F5 | Balances: each member's net; suggested settle-up with **at most n−1 transfers** (greedy; not claimed to be the minimum, which is NP-hard) | Fixture group → suggestions match the expected list; applying them makes every balance 0; seeded property test asserts ≤ n−1 transfers and zero balances | MVP |
| F6 | Record a payment (transfer A→B), from a suggestion in one tap or by hand | "Mark as paid" on "Ana pays Bruno R$ 45,00" adds a transfer and updates balances | MVP |
| F7 | Other-currency expense with a manual rate ("1 USD = 5,4321 BRL"), stored with the original amount; rate 0,000001…1.000.000 (`rate_e6` 1…10^12), multiplication overflow-checked | USD 20,00 at 5,4321 → R$ 108,64 (half-up to the cent); the row shows both amounts; a rate or product outside the bounds shows an inline error and Save stays disabled | MVP |
| F8 | Share group summary as text (balances + settle-up, localized) through the share sheet | Text matches a golden string per locale; amounts locale-formatted | MVP |
| F9 | Share the group as a **QR code** and as a **text code** (in the same share text, optional) | Encode → decode round trip equals the canonical group; QR shown only when the payload fits (§8.4), else a clear "too big for a QR" message | MVP |
| F10 | Import a group: **scan QR**, **from a photo** of a QR, **paste code**, **open file** | Each path ends on the same preview screen; invalid code → specific error, nothing written; "Replace my copy" (MVP) names any local loss on its button and is followed by an Undo toast that restores the snapshot | MVP |
| F11 | Re-import of a group you have **merges** by item (newest edit wins, deletions kept) with a summary; imported `updated_at` later than now + 24 h is clamped to now + 24 h and those rows are flagged in the preview | Local + remote fixtures → merged rows as expected; summary "3 new, 1 updated, 1 deleted"; a fixture with a year-2099 `updated_at` is flagged "2 items have a future date" and doesn't win later edits forever | 1.0 |
| F12 | Edit/delete expenses and members (members with history can be hidden, not deleted), Undo (core `SerenityToast`, accessibility timeout) | Delete expense → Undo restores; hidden member keeps past splits | MVP |
| F17 | Recently deleted: deleted groups and expenses (including deletions that arrived by merge) stay restorable for 30 days | Delete a group → it's under "Recently deleted"; Restore after 10 days (FakeClock) brings back members and expenses and bumps `updated_at` so the restore wins the next merge; after 30 days it's no longer listed (the tombstone stays for merge) | MVP |
| F13 | Simple sums in amount fields ("12,50 + 8 + 3,20") | Field shows 23,70 on blur; invalid expression keeps text and shows inline error | 1.0 |
| F14 | "This is me" per group (local only, never exported) → home shows "You owe R$ 45,00" / "You're owed…" | Exported payload has no "me" field; home line uses it | 1.0 |
| F15 | Backup: export all groups as JSON envelope; per-group CSV (expenses) | Round trip; CSV escaped | MVP |
| F16 | Quick split → "Add to a group" prefilled as an equal-split expense | Values carry over; tip included in amount | 1.0 |

## 5. Out of scope / later, and anti-features
**Later:** multiple payers on one expense; receipt photo attached to an expense; itemized receipt split (who had
what); recurring expenses (rent); Pix/PayPal key copy on a settle-up line.
**Not ever:** live sync or accounts (would need a server: against the org's rules). Fetching exchange rates (network).
**Anti-features specific to bill-split:**
- No payment processing or payment links; we never move money.
- No "remind your friend to pay" messages sent by the app; sharing is always the user's act.
- No contact list access: members are typed names (no `READ_CONTACTS`).
- Imported codes never carry instructions, links or scripts; text fields are shown as plain text.

## 6. Screens
1. **Home.** App bar: title and the labelled Settings gear at the trailing end (PLATFORM §5; no overflow menu).
   "Quick split" card (primary action of the screen) · groups list (name, currency, total spent, your
   balance when "me" is set) · "New group" and "Import a group" buttons (the second opens a sheet: Scan QR · From
   photo · Paste code · From file) · a quiet "Recently deleted (2)" row when the count is > 0. Empty: one sentence +
   "New group" (Quick split still on top).
   **Supporter card** (decision 3): `isIdle` true only when Home is visible, no sheet is open, and ≥ 2 s have passed on
   the injected `Clock`; slot below the groups list.
2. **Quick split.** `MoneyField` bill, optional tax `MoneyField` (shown by default in en-US; behind "Add tax" in pt
   and es), tip `SerenityChip`s in a `Wrap` + "Custom" %, tip base toggle, people `Stepper` (1–50), round-up switch;
   result panel: tip, total, each (`BigReadout`, `CopyableValue`); "Add to a group" (1.0). Help: "Check whether
   service is already on the bill." No empty/error state beyond inline field validation.
   **Per-locale tip defaults** (locale data, D32): en-US chips 15 · 18 · 20 · 25, default 18, tax field shown;
   pt-BR chips 0 · 10 · 12 · 15, default 10, tax behind "Add tax"; es chips 0 · 5 · 10 · 15, default 10, tax behind
   "Add tax"; any other locale uses the es set. The Settings "Default tip" overrides the default.
3. **Group.** Header (total spent, `PersonChip`s), "Settle up" button, expenses list grouped by date (title, payer,
   amount, original currency if any; transfers styled differently with "paid" label, not colour only), "Add expense"
   (primary). App bar: Share, Edit group. Empty: "Add the first expense".
4. **Add/Edit expense.** Amount (`MoneyField`, sums in 1.0), title, paid by (single select chips), date, currency
   (group's by default; changing shows a rate field with "1 USD = ___ BRL"), split mode as four `SerenityChip`s in
   a `Wrap` (Equally · Amounts · Shares · Percent; 4 options exceed the `SegmentedControl` limit of 3, PLATFORM §5),
   member rows with checkboxes or fields, live remainder line, rounding line ("Ana pays 1 cent more (rounding)"),
   Save, Delete.
5. **Balances & settle-up.** Net per member (owes/gets back, words + sign, not colour only), suggested transfers
   with "Mark as paid", "Record a payment" (by hand). All settled state: "Everyone is settled up".
6. **Share group sheet.** QR (`serenity_ui` `CodePreview` fed by `serenity_barcode`, max size, screen-brightness hint text, not forced),
   "Share summary text" (switch "Include import code"), "Share file". Too-big state for QR.
7. **Scan QR.** Camera preview with `CameraOverlayFrame`, `TorchToggle`, "From photo" and "Paste code" buttons.
   Permission denied: `PermissionCard` + the two alternatives stay visible.
8. **Import preview.** Group name, currency, members, expense count, total. New group → "Add group". Existing group
   (same id) → "Merge into my copy" / "Keep as a new copy" (1.0; MVP offers "Replace my copy" / "Keep both").
   **Replace (MVP)** names the loss on the button when local rows would disappear ("Replace my copy (2 local
   expenses will be lost)", ICU plural) and, after applying, shows the toast "Replaced Rio" with Undo: the group's
   previous rows are kept as a snapshot until the toast is gone and the app restores them on Undo (same mechanism
   as 1.0's merge Undo). Rows with a future date are flagged (F11). Different currency for the same id → merge
   disabled with the reason. Errors: "This isn't a Split code", "This code is from a newer version of Split —
   update the app", "Code is damaged or incomplete".
9. **Edit group.** Name, currency (locked once there are expenses, with the reason), members add/rename/hide/reorder,
   "This is me" (1.0), Delete group (Undo).
10. **Settings** (core adds Appearance, Haptics, Support and rate, Help and about). App rows (3): **Default
   currency**, **Default tip**, **Back up** (sheet: Export all as JSON, Export group CSV, Import backup).
11. **Recently deleted.** Groups and expenses deleted in the last 30 days ("Rio · Dinner · deleted 3 days ago", and
   "deleted by an imported code" for merge deletions), each with Restore. Empty: "Nothing here. Deleted items stay
   here for 30 days." Haptics (core switch): success on a decoded scan and on "Mark as paid".

## 7. Permissions and privacy
| Permission | When asked | Denied → |
| --- | --- | --- |
| Camera (`CAMERA`, `NSCameraUsageDescription`) | Tap "Scan QR" | Import from a photo (system photo picker, no permission) or paste code |
No other permissions. Clipboard is read only when the user taps "Paste code" (ANTI-FEATURES 23); copying a code
or amount is a user tap. `network: false`. **Store answers:** Data safety: no data collected; Health declaration:
none; App Store: Data Not Collected. Group data leaves the device only through the user's own Share (§8.4).

## 8. Implementation plan
### 8.1 Architecture
```
domain/money/      Money(minor: int, currency), CurrencyInfo (ISO code, minor digits from intl), Rate (scaled int, 6 dp),
                   Allocator (largest remainder, deterministic order), MoneyParser (locale input, sums for F13)
domain/split/      SplitCalculator (equal/exact/shares/percent → per-member minor amounts, validates totals),
                   BalanceCalculator, SettleUpPlanner (greedy largest-creditor/largest-debtor; ties by member position)
domain/tip/        TipCalculator (pure; F1)
domain/sharing/    GroupCodec (canonical JSON ⇄ deflate ⇄ base45 for QR / base64url for text), GroupValidator,
                   GroupMerger (per-row last-writer-wins with tombstones)
data/services/     SplitDatabase (serenity_db)
data/repositories/ GroupRepository, ExpenseRepository, ImportRepository (decode → validate → preview → apply in one transaction)
ui/home/ ui/quick_split/ ui/group/ ui/expense/ ui/settle/ ui/share/ ui/import/ ui/settings/
```
All money math is integer minor units; floats are never used for money. Each expense stores the split *rule*
(weights) and the computed per-member amounts; on import, amounts are **recomputed** from the rule and any mismatch
rejects the item (stored amounts are never trusted).

### 8.2 Shared packages and new shared pieces
`serenity_core` (export/import envelope, KeyValueStore, SafeLauncher not needed), `serenity_text` (**CsvWriter** PLT-29),
`serenity_ui` (W1 incl. `SerenityChip`, W3 `CameraOverlayFrame`, `TorchToggle`, `PermissionCard`, `CodePreview`,
`QuickAddChips` for tip chips), `serenity_db`, `serenity_camera` (preview + luma frames), `serenity_files`
(`PhotoPicker`; `IncomingShare` for "open with" a `.json` split file on Android), `serenity_permissions` (camera).
**Kit package `serenity_barcode`** (requested here; accepted in PLATFORM round 2 as PLT-27, full API in PLATFORM §2.3),
because `flutter_zxing` is needed by two apps (qr and bill-split) and shared plugins are wrapped in kit. What this app uses:
```dart
abstract interface class BarcodeReader {           // wraps flutter_zxing decode
  Future<Result<List<Barcode>>> decodeFrame(LumaFrame f, {Set<BarcodeFormat>? formats});   // LumaFrame from serenity_core
  Future<Result<List<Barcode>>> decodeImage(Uint8List encodedImage, {Set<BarcodeFormat>? formats});
}
abstract interface class BarcodeWriter {           // wraps flutter_zxing encode
  Result<BitMatrix> encode(String text, {BarcodeFormat format = BarcodeFormat.qr, QrEcc ecc = QrEcc.low});
}
// Shown with serenity_ui CodePreview(width:, height:, isDark:) — quiet zone, semantics label, high contrast always.
// (Round 2: no QrView widget and no own GrayFrame type; PLATFORM change log #78, #79.)
```
`flutter_zxing` moves from `app_direct_dependencies: [qr]` to this package; `qr` uses it too. Fakes in `testing.dart`.
**App-owned composites** (one user, so they stay out of `serenity_ui`, PLATFORM ARC-19): `MoneyField` (on
`serenity_ui` `NumberField` + intl currency formatting) and `PersonChip` (on `SerenityChip`) live in
`lib/ui/core/`, each with its own goldens; they move to kit only when a second app needs them.

### 8.3 Data model (serenity_db v1)
Every shared row has `id TEXT` (UUID v4), `updated_at INTEGER` (ms), `deleted_at INTEGER` (tombstone) for merge.
```sql
CREATE TABLE groups (id TEXT PRIMARY KEY, name TEXT NOT NULL, currency TEXT NOT NULL,
  created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL, deleted_at INTEGER);
CREATE TABLE members (id TEXT PRIMARY KEY, group_id TEXT NOT NULL REFERENCES groups(id), name TEXT NOT NULL,
  position INTEGER NOT NULL, hidden INTEGER NOT NULL DEFAULT 0, updated_at INTEGER NOT NULL, deleted_at INTEGER);
CREATE TABLE expenses (id TEXT PRIMARY KEY, group_id TEXT NOT NULL REFERENCES groups(id),
  kind TEXT NOT NULL CHECK(kind IN('expense','transfer')), title TEXT NOT NULL, day TEXT NOT NULL,
  payer_id TEXT NOT NULL REFERENCES members(id), amount_minor INTEGER NOT NULL CHECK(amount_minor > 0),
  orig_currency TEXT, orig_amount_minor INTEGER, rate_e6 INTEGER,      -- null when in group currency
  split TEXT NOT NULL CHECK(split IN('equal','exact','shares','percent')),
  updated_at INTEGER NOT NULL, deleted_at INTEGER);
CREATE TABLE shares (expense_id TEXT NOT NULL REFERENCES expenses(id) ON DELETE CASCADE, member_id TEXT NOT NULL,
  weight INTEGER NOT NULL,          -- equal: 1/0; exact: minor; shares: weight; percent: basis points
  amount_minor INTEGER NOT NULL, PRIMARY KEY(expense_id, member_id));
CREATE INDEX expenses_group ON expenses(group_id, day);
```
Local-only (not exported, not merged): `KeyValueStore` `billsplit.v1.me.<groupId>`, default currency, default tip.

### 8.4 Group code format (security-relevant; untrusted input)
- Canonical payload: `{"v":1,"g":{id,name,cur,ua},"m":[…],"e":[…]}` with short keys, ids as 22-char base64url UUIDs,
  tombstones included so deletions propagate.
- **QR:** `SPL1` + base45(deflate(payload)) in alphanumeric mode, ECC L. Fits while the deflated payload is
  ≤ ~2,800 bytes (QR v40-L alphanumeric capacity is 4,296 characters); typical trip (6 people, 60 expenses) is
  expected to fit **(measure in BSP-9 with fixtures)**. The alphanumeric-mode assumption is tested in kit: PLT-27's
  round-trip tests include a 4,200-character base45 string that must encode at v40-L (requested from PLATFORM); if
  zxing-cpp picks byte mode, `BarcodeWriter.encode` gets a mode hint and the capacity table is recomputed. Above that, the QR option says "Too big for one QR — share the
  text code or file".
- **Text code:** a line `split:1:<base64url(deflate(payload))>` appended to the summary text when "Include import
  code" is on; the importer finds it anywhere in pasted text.
- **File:** core `ExportEnvelope` with `app: org.serenityapps.billsplit`, `data.groups: [payload]`.
- **Decoder limits:** code ≤ 64 KB; streaming inflate stops at 1 MB (zip-bomb guard); JSON depth ≤ 6; ≤ 50 members,
  ≤ 5,000 expenses, names ≤ 60 chars, titles ≤ 80, amounts 1…10^13 minor units, `rate_e6` 1…10^12 and
  `amount × rate` computed with overflow-checked arithmetic (`BigInt` in `Rate.apply`, result must fit 1…10^13),
  currency ∈ ISO list, every member/payer id referenced exists, split amounts recomputed and must match; names and
  titles have Unicode bidi controls (U+202A–202E, U+2066–2069, U+200E/F) and C0/C1 controls stripped before
  validation; `updated_at` > now + 24 h is clamped to now + 24 h and flagged in the preview; unknown keys ignored;
  `v` > 1 → "update the app". The same `GroupValidator` runs on backup envelopes (F15) and on local input, so a
  typed name can't carry those characters either. Nothing is written until the preview is confirmed; apply runs in
  one transaction. Codec and validator get fuzz tests (random bytes, truncated codes, mutated fixtures including
  semantic mutations: zero, negative, huge, empty lists, bidi names, far-future dates) with fixed seeds (`Random(seed)`
  per case, seeds 0…9,999; a failure prints its seed) and no crash and no partial write.

### 8.5 Merge (F11)
Same group id → for each row id take the version with the greater `updated_at` (tie: keep local); a tombstone wins
if newer; shares follow their expense. Currency mismatch → refuse merge. The device clock can be wrong; imported
times are clamped (§8.4), the preview shows the summary before applying, and Undo (snapshot of the group's rows) is
offered through core `SerenityToast` (accessibility timeout; stays while a screen reader is on). Merge deletions show
up in Recently deleted (F17).
**Recently deleted:** a deleted group or expense keeps its row with `deleted_at` (the tombstone merge already needs).
It's listed for 30 days; Restore clears `deleted_at` and sets `updated_at` = now. After 30 days the row is no longer
listed and its text fields are emptied, but the id, `updated_at` and `deleted_at` stay so a later merge can't
resurrect it.

### 8.6 Third-party packages
App-direct: none. Through kit: `flutter_zxing` (moved into `serenity_barcode`; khoren.dev, MIT, zxing-cpp
Apache-2.0, no ML Kit, its network helper never called), `camera`, `image_picker`, `receive_sharing_intent`,
`sqflite`, `permission_handler`. Deflate uses `dart:io` `ZLibCodec` (raw deflate); base45 is ~40 lines in the app
(RFC 9285). No network.

### 8.7 serenity.yaml
`capabilities: [db, camera, barcode, files, permissions, text]`, `haptics: true`, `permissions: {android: [CAMERA], ios: [NSCameraUsageDescription]}`,
`files: {incoming: [application/json]}` (Android "open with"; iOS uses the in-app picker until the share extension
exists), size budget first measure + 10% (zxing native lib dominates).

## 9. Risks and unknowns
1. **No sync is a real limit.** Two people adding expenses on two phones must re-share; merge (F11) makes it
   workable, with last-writer-wins on the rare same-expense edit. Help explains "one person keeps the group, others
   send their expenses as a code" as the simple pattern.
2. **QR capacity:** dense v40 codes are hard to scan from a phone screen. Mitigation: ECC L, max on-screen size,
   suggest the text code for large groups. Measure scan success with fixture sizes (BSP-9).
3. **Rounding disputes:** deterministic largest-remainder with member order; Help shows the rule.
4. **Currency minor digits** (JPY 0, BHD/KWD 3) from `intl` data; tests for each class.
5. **Untrusted codes:** covered by §8.4 limits and fuzz tests; security review should check the decoder.
6. **Store:** none specific (no money movement, no finance category claims).

## 10. Plan items
Kit prerequisites: PLT-33 (db), PLT-39b (`RecentlyDeletedList`, PLATFORM round 3b), PLT-21/PLT-22/PLT-23/PLT-24 (permissions, camera, files, camera frames), PLT-48 (W9: `QuickAddChips` only, see §8.2), PLT-29
(CsvWriter), PLT-27 (`serenity_barcode`, accepted in PLATFORM round 2; lands before qr; incl. the alphanumeric-mode test).
**Every item adds its strings in en, pt (Brazilian) and es (neutral Latin American) in the same PR and writes the
integration test for its own ACs; BSP-14 only reviews wording. Property and fuzz tests use fixed seeds.**
| Id | Item | Done when |
| --- | --- | --- |
| BSP-1 | Repo from template, serenity.yaml, PRODUCT.md (F1–F17); measure the arm64 APK with and without `serenity_camera` | CI green; size note in `docs/perf.md` (see §11 Q4) |
| BSP-2 | Domain money: Money, CurrencyInfo, Rate (bounds, `BigInt`-checked apply), Allocator, MoneyParser (no sums yet) | 100% coverage; JPY/BHD fixtures; overflow cases |
| BSP-3 | Domain: TipCalculator + per-locale tip defaults + Quick split screen | F1 AC; goldens (320 dp × 2.0, pseudo-locale); a11y |
| BSP-4 | Domain: SplitCalculator (4 modes, remainder owner) + BalanceCalculator + SettleUpPlanner | Seeded property test (seeds 0…9,999): random groups settle to zero with ≤ n−1 transfers |
| BSP-5 | DB v1 + repositories + migration fixtures | Repo tests; tombstones written on delete; restore bumps `updated_at` |
| BSP-6 | Home (gear, Import a group, supporter slot) + groups + edit group screens; app `PersonChip` | F2, F12 (members) ACs |
| BSP-7a | Add/Edit expense: form, payer chips, date, equal split with rounding line, other currency with rate; app `MoneyField` | F3, F7 ACs |
| BSP-7b | Exact / shares / percent editors (chip selector) with live remainder | F4 AC |
| BSP-8 | Balances & settle-up screen, record payment | F5, F6 ACs |
| BSP-9 | GroupCodec + GroupValidator (bidi/control stripping, clamps, rate bounds) + seeded fuzz tests + capacity measurements | Round trip; fuzz 10k seeded cases no crash, no partial write; capacity table in docs |
| BSP-10 | Share sheet: summary text, text code, QR (`CodePreview`), file | F8, F9 ACs |
| BSP-11 | Import: paste code + file + preview + replace (loss named, snapshot Undo) / keep both | F10 AC (paste, file, replace + Undo) |
| BSP-12 | Import: scan QR (camera, asked on "Scan QR" tap) + from photo | F10 AC (scan with fake frames, photo with fixture image) |
| BSP-13 | Backup export/import + CSV; Recently deleted screen | F15, F17 ACs |
| BSP-14 | Wording check en/pt/es (es machine-checked; pt review is protocol row BSP-P2), listing, store answers, icon | **MVP done** |
| BSP-15 | GroupMerger + merge preview (future-date flags) + Undo | F11 AC |
| BSP-16 | Sums in amount fields; "This is me"; Quick split → group | F13, F14, F16 ACs |
| BSP-17 | 1.0 RC: DELIGHT pass, restore test, `docs/device-protocol.md` | Release PR ✅ |

### Maintainer protocol (critic CR-02: not done-whens; on the test build whenever you choose)

| Row | What | How | Minutes |
| --- | --- | --- | --- |
| BSP-P1 | Two-phone share | Make a group, show its QR, scan it with a second phone (or a screenshot): same totals on both | 5 |
| BSP-P2 | pt wording (optional) | Read the pt screens and store text | 10 |
| BSP-P3 | Cold start and "Don't keep activities" (D06, D22) | As in units' protocol | 5 |

## 11. Questions for the maintainer
1. **No sync, ever: groups move by QR, text code or file, with merge on re-import?** Recommended: **yes**. Sync needs a
   server and accounts, which the org rules out; merge covers the common "send me your expenses" case.
2. **Home screen = groups list with Quick split as the first, primary card (1 tap), rather than opening straight
   on the calculator?** Recommended: **yes**: groups are where the data lives; Quick split is one tap away.
3. **Add a `serenity_barcode` kit package (flutter_zxing) shared with qr?** Recommended: **yes**: two apps need it,
   and PLATFORM's rule is that shared plugins are wrapped once in kit. *(Decided by the architect in PLATFORM round 2:
   accepted as PLT-27; no maintainer answer needed.)*
4. **Keep live QR scanning (camera) in MVP rather than shipping photo/paste/file import only?** Recommended:
   **yes, unless BSP-1 measures more than 3 MB extra on the arm64 APK for `serenity_camera`**. The main import moment
   is a friend showing the group QR on their phone at the table; without the camera that becomes "photograph it with
   another app, then pick the photo" (two apps, 5+ taps). The camera is asked only when the user taps "Scan QR"
   (decision 2), and photo, paste and file stay available without it. If the measurement is over 3 MB, live scan
   moves to 1.1 and this question comes back with the number.
