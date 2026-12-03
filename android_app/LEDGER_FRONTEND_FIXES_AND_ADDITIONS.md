# Ledger (`android_app`) — Fixes & Additions Spec

Companion to `FRONTEND.md`. Written to be handed to a coding agent. Each item has: **Problem / Goal → Requirements → Files → Acceptance criteria**.

**Rules for the implementing agent**
- Do items in the order of the phases in the Summary Table (Section 0). Finish and test one phase before the next.
- Keep the offline-first, free-tier-only, no-backend-required principle. Nothing here may require a paid service.
- Money stays integer paise. Dates stay IST `YYYY-MM-DD`. Do not change either.
- Every new user-visible string goes into all three ARB files (`en`, `hi`, `gu`).
- Every new feature needs light + dark theme support and 48dp minimum touch targets.
- Do not break existing keys/IDs used by tests (`mic_fab_mobile`, `mic_fab_rail`, `add_person_fab`, `people_search_clear`, `subtitle_saved_icon`).

---

## 0. Summary Table

| # | Item | Type | Priority | Phase |
|---|------|------|----------|-------|
| 1 | WhatsApp button contrast | Fix | High | 1 |
| 2 | Terminology: "Jama" collision | Fix | High | 1 |
| 3 | Groq key autosave validation | Fix | High | 1 |
| 4 | Bottom-sheet keyboard insets audit | Fix | High | 1 |
| 5 | Verify docs vs `pubspec.yaml` | Fix | Low | 1 |
| 6 | App lock (PIN / biometric) | Add | Critical | 2 |
| 7 | Hide balances (widget + in-app) | Add | High | 2 |
| 8 | Screenshot / recents protection | Add | Medium | 2 |
| 9 | Local reminder notifications | Add | Critical | 3 |
| 10 | Encrypted backup export/import | Add | High | 4 |
| 11 | Safer APK update flow | Fix | High | 4 |
| 12 | PDF statement export | Add | High | 5 |
| 13 | Large-ledger performance + in-person search | Add | Medium | 5 |
| 14 | Navigation reorganisation | Change | Medium | 6 |
| 15 | Settings regrouping | Change | Medium | 6 |
| 16 | Empty / error / loading states | Add | Medium | 7 |
| 17 | Accessibility pass | Add | Medium | 7 |
| 18 | Testing suite | Add | High | 8 |
| 19 | Documentation additions | Add | Medium | 9 |
| 20 | Per-customer credit limit & warnings | Add | High | 10 |
| 21 | Bulk WhatsApp reminder queue | Add | High | 10 |
| 22 | Undo for delete / edit / settle | Add | High | 10 |
| 23 | Bill photo attachments on entries | Add | Medium | 10 |
| 24 | Entry edit history (audit trail) | Add | Medium | 10 |
| 25 | Duplicate contact detection | Add | Medium | 10 |
| 26 | Customer notes, tags & optional interest | Add | Low | 10 |
| 27 | Expanded voice commands | Add | Medium | 11 |
| 28 | Onboarding, sample data & app shortcuts | Add | Medium | 11 |
| 29 | Tablet two-pane layout & dashboard period filter | Add | Low | 11 |
| 30 | Release hardening: size, crash log, auto-backup folder | Add | Medium | 12 |

---

## Phase 1 — Correctness Fixes

### 1. WhatsApp button contrast

**Problem.** Light-mode `whatsapp` = `#128C7E` with white text is about **4.1:1**, below WCAG AA 4.5:1 for normal text. The doc claims AA compliance; that is wrong for light mode. Dark `#15803D` with white is fine (about 5:1).

**Requirements**
- Change light `whatsapp` to `#0F766E` (about 5.5:1 with white). Keep dark as is.
- Compute and unit-test contrast for every foreground/background pair in `KhataColors` (see Section 18).
- Also check: `focus` `#3B5BDB` on `paper`, `warning` `#B45309` on `warningLight`, `debit`/`credit` on their Light fills, `ink` on `surface`. Fix any pair under 4.5:1 (3:1 only for large text of 18sp+ or 14sp bold).

**Files:** `core/theme.dart`, new `test/core/theme_contrast_test.dart`.

**Acceptance:** test passes for all pairs in both modes; `FRONTEND.md` colour table updated.

### 2. "Jama" terminology collision

**Problem.** "Jama" is used for the *Received* entry type and also for the *Advance* balance label. A shopkeeper can read "Received (Jama)" as "money the customer deposited in advance", which is a different thing from a normal repayment of an earlier udhar.

**Requirements**
- Define terms once, and use them consistently in all three languages:
  - Entry type `GAVE` → label **"Gave (Udhar)"**.
  - Entry type `RECEIVED` → label **"Received"** (payment from customer). Remove "(Jama)" from this label.
  - Balance state where the customer has paid more than they owe → **"Advance (Jama)"**.
- Add a small info icon next to the Dashboard totals and Person balance card opening a bottom sheet: "You'll get = customer owes you. Advance (Jama) = customer has paid you in advance."
- Audit all ARB strings and the WhatsApp templates for the old wording.

**Files:** `l10n/app_en.arb`, `app_hi.arb`, `app_gu.arb`, `entry_form_sheet.dart`, `home_screen.dart`, `person_detail_screen.dart`, new `common/glossary_sheet.dart`.

**Acceptance:** grep finds no "Received (Jama)" anywhere; glossary sheet opens from both screens; golden tests updated.

### 3. Groq API key autosave validation

**Problem.** 500ms debounced autosave can store a half-typed key. Also a bad key fails only later, in the voice flow.

**Requirements**
- Debounced autosave only if the value matches the expected shape (Groq keys start with `gsk_` and have no whitespace). Otherwise show inline error and do not save.
- Trim whitespace and newlines on paste.
- Add a **"Test key"** button: calls a lightweight Groq endpoint (for example list models) via `dio`, shows success/invalid/network error. Never log the key.
- Voice Proxy URL: must be `https://`, parse with `Uri`, reject otherwise. Autosave only when valid.
- Show which mode is active: "Using: Offline only / Your Groq key / Proxy". State clearly which is recommended (proxy, if the user runs one; otherwise own key).
- Add "Remove key" action that deletes it from secure storage and the consent flag stays independent.

**Files:** `settings_screen.dart`, `voice/transcription_gateway.dart`, `providers.dart`.

**Acceptance:** typing `gs` does not persist; pasting a valid key persists; Test key shows a correct result for valid, invalid and offline cases.

### 4. Bottom-sheet keyboard inset audit

**Problem.** The shell uses `resizeToAvoidBottomInset: false`, so each modal must handle the keyboard itself.

**Requirements**
- For `EntryFormSheet`, `PromiseModal`, `SettleModal`, `AddPersonDialog`, `VoiceSheet`, Settings text fields: pad with `MediaQuery.viewInsetsOf(context).bottom`, use `isScrollControlled: true`, and wrap the content in `SingleChildScrollView`.
- Focused field must scroll into view (`Scrollable.ensureVisible`).
- Test on a 360×640 device with keyboard open and with 200% font scale.

**Acceptance:** widget test pumps each sheet with `viewInsets.bottom = 300` and finds the primary action button hittable.

### 5. Verify doc against `pubspec.yaml`

Confirm versions listed in Section 1 of `FRONTEND.md` (Dart `^3.14.0`, riverpod `^3.5.0`, go_router `^18.1.4`, drift `^2.35.4`, intl `^0.20.3`). Update the doc to match the real file; do not change `pubspec.yaml` to match the doc.

---

## Phase 2 — Privacy & Security

### 6. App lock

**Goal.** Protect customer names, phone numbers, and balances if the phone is borrowed or lost.

**Requirements**
- New setting **Security → App lock** (off by default; prompt once after first entry is added).
- Methods: device biometric/credential via `local_auth`, plus an app PIN fallback (4–6 digits).
- PIN storage: never store the PIN. Store a salted hash (PBKDF2 or Argon2 via `cryptography`) in `flutter_secure_storage`.
- Lock triggers: cold start, and return from background after a configurable timeout (Immediately / 30s / 1 min / 5 min).
- Lock screen is a route above the shell; no content from tabs is rendered behind it.
- Failed-attempt backoff: after 5 wrong PINs, 30s delay, doubling each further 5.
- Voice FAB and widget deep links (`add_entry`, `voice`, `people`) must go through the lock first, then continue to the target.
- Forgot PIN: only path is "Reset app data" with a clear warning, plus an advice to restore from backup. Do not add a backdoor.

**Files:** new `features/security/` (`app_lock_controller.dart`, `lock_screen.dart`, `pin_setup_screen.dart`), `app.dart` (redirect/guard), `settings_screen.dart`, `home_widget_service.dart`.

**Acceptance:** enable lock → background for longer than timeout → reopen shows lock; deep link from widget opens lock then target; 5 wrong PINs triggers delay.

### 7. Hide balances

**Requirements**
- Setting **"Hide amounts on home widget"** (default on once app lock is enabled): widget shows counts and "Open to view" instead of amounts. Update `HomeWidgetService` payload with a `hideAmounts` flag; native widget layout shows `••••`.
- In-app **"Privacy mode"** toggle (eye icon in Dashboard header): masks amounts on Dashboard totals, People list, and Person detail with `₹ ••••`. Tap the eye to reveal temporarily; auto re-mask after 15s or on background.

**Acceptance:** widget payload contains no amounts when flag is on; privacy mode masks all three screens.

### 8. Screenshot and recents protection

- Setting **"Block screenshots & hide in recent apps"**: sets Android `FLAG_SECURE` through a small MethodChannel in `MainActivity.kt`.
- Default on when app lock is enabled.

---

## Phase 3 — Reminders

### 9. Local reminder notifications

**Problem.** Promise dates and overdue items drive the app, but nothing alerts the shopkeeper unless they open it.

**Requirements**
- Packages: `flutter_local_notifications`, `timezone` (use `Asia/Kolkata`), `workmanager` or `android_alarm_manager_plus` for rescheduling after reboot (declare `RECEIVE_BOOT_COMPLETED`).
- Android 13+: request `POST_NOTIFICATIONS` at the first moment it makes sense (when the user sets the first promise), not at launch. Prefer inexact alarms; only request exact-alarm permission if truly needed, and degrade gracefully if denied.
- Notification types:
  1. **Promise due today** — scheduled at a user-set time (default 9:00 AM IST) on the promise date.
  2. **Broken promise** — next morning if the promise date passed and the balance is still open.
  3. **Overdue digest** — optional daily summary: "3 customers overdue".
- Per-customer notification content must respect Privacy mode (no amounts shown when hidden).
- Tapping a notification deep-links to `/people/:id` (through the app lock).
- Reschedule everything on: promise set/cleared, entry settled to zero, contact deleted/restored, timezone change, app update, device reboot.
- Settings → **Reminders**: master switch, reminder time, digest on/off, "Open system notification settings" shortcut.
- Keep notification IDs deterministic (for example hash of `personId + type`) so they can be cancelled precisely.

**Files:** new `features/reminders/` (`reminder_service.dart`, `reminder_scheduler.dart`), `promise_modal.dart`, `settings_screen.dart`, `AndroidManifest.xml`, ARB files.

**Acceptance:** set a promise for 2 minutes ahead (debug build) → notification fires with the app closed; clear promise → notification cancelled; reboot → still scheduled.

---

## Phase 4 — Data Safety

### 10. Encrypted backup export / import

**Problem.** Excel and JSON exports leave the device as plain text through the share sheet.

**Requirements**
- Before any export, show a choice: **Encrypted backup (recommended)** or **Plain file**. Plain shows a warning that anyone with the file can read all customer data.
- Encrypted format `.ledgerbak`:
  - Header: magic bytes, format version, KDF id, salt (16 bytes), iterations, nonce.
  - Key: PBKDF2-HMAC-SHA256 (at least 600,000 iterations) or Argon2id from the user's passphrase.
  - Cipher: AES-256-GCM, authenticated; the whole JSON payload is encrypted.
  - Use the `cryptography` package; no custom crypto.
- Passphrase UI: enter twice, minimum 8 characters, strength hint, clear text "If you forget this passphrase the backup cannot be recovered."
- Restore: detect `.ledgerbak` by magic bytes, ask for the passphrase, show the same validation preview used for Excel/CSV, import atomically in one Drift transaction.
- Wrong passphrase or tampered file → clear error, nothing imported.
- Keep Excel/CSV import and web v2 JSON import unchanged.
- Add **"Last backup"** timestamp in Settings and a gentle reminder on the Dashboard if no backup for 30 days (dismissible).
- Optional: auto-backup to app-private folder weekly, keep last 3 (still encrypted if enabled).

**Files:** new `features/backup/` (`backup_crypto.dart`, `backup_service.dart`), `settings_screen.dart`.

**Acceptance:** round trip test (export → import) yields identical data; flipping one byte fails authentication; wrong passphrase imports nothing.

### 11. Safer APK update flow

**Problem.** Updates come from GitHub Releases, which is sideloading. Doc does not cover integrity checks or the install permission flow.

**Requirements**
- Release process: publish a `SHA256SUMS` asset next to the APK.
- `UpdateService` downloads the APK, computes SHA-256, compares with the published value, and aborts with a clear message on mismatch.
- Only accept releases from `Vihangpatil37/ledger-app`, over HTTPS, and only with a higher version code than installed.
- Android verifies the signing key on install; always sign with the same release keystore. Document keystore backup in the repo's private notes (never commit the keystore).
- Handle "Install unknown apps" permission (`REQUEST_INSTALL_PACKAGES`): if not granted, explain why and deep-link to the system settings page for this app.
- Show release notes in the update dialog; add "Remind me later" and an option to turn off update checks.

**Acceptance:** modified APK (hash mismatch) is rejected; missing permission path guides the user to settings.

---

## Phase 5 — Features Shopkeepers Ask For

### 12. PDF statement export

- Per customer: **Share statement (PDF)** button in Person detail quick actions (alongside WhatsApp).
- Content: shop name (from subtitle/profile, plus an optional new "Shop name" field), customer name and phone, date range, entries table (date, note, gave, received, running balance), closing balance, and UPI QR if UPI is set.
- Date range selector reuses the existing filters (All / This Month / Last 30 Days) plus custom range.
- Packages: `pdf` + `printing` (or `pdf` + `share_plus`). Embed a font supporting Devanagari and Gujarati (for example Noto Sans) as an asset so Hindi/Gujarati names render.
- Language follows the picker used for WhatsApp (en / hi / gu).
- Money formatting stays Indian (`₹1,23,456.78`).

**Acceptance:** PDF opens correctly with Hindi/Gujarati names; totals equal the on-screen balance.

### 13. Large ledgers: performance and search

- **Pagination:** Activity History loads in pages of 50 using Drift `limit/offset` or keyset on `(date, id)`; infinite scroll with a footer loader.
- Home Recent Activity limited to the latest 20.
- **Search inside a person's history:** by note text and amount; debounce 300ms.
- Add Drift indexes if missing: entries by `(personId, date)`, entries by `deletedAt`, people by `name`. Provide a migration with bumped schema version and a migration test.
- Use `ListView.builder` everywhere; avoid building the full list in providers.
- Benchmark target: 5,000 entries across 200 customers, Dashboard cold load under 500 ms on a mid-range phone.

---

## Phase 6 — Navigation & Settings Cleanup

### 14. Navigation reorganisation

**Problem.** Trash occupies one of four tabs while being rarely used. The Dashboard Settings shortcut duplicates a tab.

**Proposed**
- Tabs: **Dashboard**, **People**, **Reports** (new, see below), **Settings**.
- Move **Trash** to Settings → Data → "Trash" (`/settings/trash`, root-pushed, with Back button). Keep the 30-day retention logic untouched.
- Remove the Dashboard header Settings icon; replace it with the privacy-mode eye icon (Item 7).
- **Reports tab (minimal v1):** this month's gave vs received, top 5 debtors, overdue ageing buckets (0–7, 8–30, 30+ days), collection rate for the month. Read-only, computed from Drift queries, no charts library required (simple bars with `CustomPaint` or `LinearProgressIndicator`).
- Update `go_router` config, the `AdaptiveShell` destinations, the NavigationRail, and any widget deep links.

**Acceptance:** Trash reachable from Settings with Back working; tab state preserved; no broken deep links.

> If you prefer to keep four tabs without Reports, still do the Trash move and put Reminders there. Decide before starting this phase.

### 15. Settings regrouping

Replace the long single list with grouped sections (expandable or sub-screens):
1. **General** — Language, Appearance, Ledger profile/subtitle, shop name.
2. **Payments** — UPI ID, Payee name.
3. **Voice** — consent, Groq key, proxy URL, Test key.
4. **Reminders** — Item 9.
5. **Security & Privacy** — App lock, hide amounts, privacy mode, screenshot block.
6. **Data** — backups, import, last backup, Trash.
7. **About** — version, updates, glossary, licences.

Keep existing widget keys. Preserve the autosave behaviour.

---

## Phase 7 — Quality of Experience

### 16. Empty, error, and loading states

Create shared widgets `EmptyState`, `ErrorState` (with Retry), `LoadingSkeleton`, and use them on every screen.

| Screen | Empty message | Primary action |
|---|---|---|
| Dashboard (no data) | "Add your first customer to start" | Add person |
| People (no results) | "No customers match" | Clear filters |
| Person detail (no entries) | "No entries yet" | Quick entry |
| Trash | "Trash is empty" | — |
| Reports | "Add entries to see reports" | Quick entry |

- Voice errors: mic permission denied, no network, Groq quota/401, timeout, nothing recognised. Each gets a specific message and a next step (open settings, retry, type manually).
- Import errors list row numbers and reasons; allow "Import valid rows only".
- Global error boundary: catch and log (local only) unexpected errors, show a friendly screen, never a red Flutter error screen in release.

### 17. Accessibility pass

- Add `Semantics` labels to icon-only buttons (edit, delete, clear search, eye, mic FAB).
- Amounts are announced as "₹1,234.50, you'll get", not as a raw string.
- Test with text scale 1.0, 1.5, 2.0; no overflow or clipped actions (use `FittedBox` or wrap where needed).
- All touch targets at least 48×48dp (audit the 40×40dp edit button on People cards and raise it).
- Do not rely on colour alone: debit/credit amounts also carry a sign or arrow and a text label.
- Verify TalkBack order on each screen and the focus after closing a modal.

---

## Phase 8 — Testing

### 18. Test suite

- **Unit:** `money.dart` (rounding, max cap, formatting), `dates.dart` (IST boundaries, midnight rollover, `Today/Yesterday/Tomorrow`), `phone.dart` (all prefixes, `+91`, spaces, invalid), voice parser and customer matcher (Hindi, Gujarati, mixed), backup crypto (round trip, tamper, wrong passphrase), reliability score tiers, theme contrast.
- **Drift:** migration tests from every previous schema version, soft delete and batch restore, 30-day purge, atomic import rollback.
- **Widget:** each screen in light/dark, `en/hi/gu`, narrow (320dp) and wide (>600dp) layouts; keyboard-open sheet tests (Item 4).
- **Golden:** Dashboard, People, Person detail, Settings, modals — light and dark.
- **Integration:** add person → add entry → settle → trash → restore; backup → wipe → restore; app lock flow; reminder scheduling (with a fake clock).
- **CI:** GitHub Actions running `flutter analyze`, `flutter test`, and a debug APK build on each PR. Fail on analyzer warnings.

---

## Phase 9 — Documentation

### 19. Additions to `FRONTEND.md`

Add these sections so the doc is a full reference, not UI-only:
1. **Data layer:** Drift tables, columns, indexes, schema version history, soft-delete semantics, and how balances are derived.
2. **Provider graph:** list each provider, what it watches, and how `homeSummaryProvider` is computed (a simple diagram is fine).
3. **Sync / web relationship:** state explicitly that the app is single-device with manual backup (or describe real sync if planned), and what "web v2 schema" means and where it comes from.
4. **Security model:** what is encrypted, where keys live, what the app lock does and does not protect.
5. **Permissions table:** each Android permission and why it is requested (contacts, microphone, notifications, boot, install packages, network).
6. **Voice flow state diagram** and error catalogue.
7. **Release process:** versioning, signing, `SHA256SUMS`, changelog.
8. **Accessibility and testing** conventions from Items 17 and 18.
9. **Glossary:** Udhar, Jama, Gave, Received, You'll get, Advance, Settled, Overdue, Promise.
10. **New tables and columns** from Phases 10–11: `entry_attachments`, `entry_revisions`, contact fields (`creditLimitPaise`, `lastRemindedAt`, notes, tags, language, interest rate), `isSample`.
11. **Voice intent catalogue** with example utterances per language (Item 27).

---

## Phase 10 — Credit & Customer Management

### 20. Per-customer credit limit & warnings

**Goal.** Stop udhar from growing past what the shopkeeper is comfortable with.

**Requirements**
- Optional `creditLimitPaise` on each contact (null = no limit). Field in `AddPersonDialog`, using the same money input and validation as entries.
- Optional global default limit in Settings → General, applied to new contacts.
- In `EntryFormSheet`, when a `GAVE` entry would push the balance over the limit, show a non-blocking warning ("This will take Ramesh ₹X over the ₹Y limit") with **Continue anyway** and **Edit amount**. Never block silently.
- People card and Person detail show a small "Over limit" pill using the `warning` token.
- Voice flow must show the same warning on the confirming step.
- Drift migration: nullable column, no data rewrite.

**Files:** `add_person_dialog.dart`, `entry_form_sheet.dart`, `people_screen.dart`, `person_detail_screen.dart`, `voice_sheet.dart`, Drift tables, ARB files.

**Acceptance:** limit ₹5,000, balance ₹4,500, new Gave ₹1,000 → warning appears; Continue saves; no limit set → no warning.

### 21. Bulk WhatsApp reminder queue

**Problem.** Sending reminders one customer at a time is slow when 15 people are overdue.

**Requirements**
- On the Overdue banner and Follow-up queue, add **Remind all** → opens a checklist of overdue/broken-promise customers (all selected by default, untick to skip).
- Pick the message language once (reuse `WhatsAppLanguagePicker`), with an option "Use each customer's preferred language" (see Item 26 for the language field).
- Flow: a "Next" screen opens WhatsApp for customer 1, returns to the app, shows progress (3 of 15), and lets the user Skip or Send next. WhatsApp cannot be auto-sent; the user taps send in WhatsApp each time. Do not use accessibility-service hacks.
- Mark each customer "Reminded today" locally so the same person is not reminded twice in one day without a confirmation.
- Store a `lastRemindedAt` timestamp per contact; show "Reminded 3 days ago" on cards.
- Respect Privacy mode: the preview list shows names only if amounts are hidden.

**Acceptance:** 5 overdue customers → queue walks through all 5; skipped ones are not marked reminded.

### 22. Undo for destructive actions

- After delete entry, delete contact (to Trash), edit entry, and settle, show a `SnackBar` with **Undo** for 6 seconds.
- Undo of delete restores from Trash in the same batch; undo of edit restores the previous version (uses the history from Item 24).
- Do not stack more than one snackbar; a new action replaces the previous one and commits it.
- Keep the existing confirmation dialogs for **Purge** and **Empty Trash** (permanent actions have no undo).

**Acceptance:** delete entry → Undo → entry is back with identical fields and timestamps.

### 23. Bill photo attachments

- On `EntryFormSheet`, an optional **Add photo** (camera or gallery) for a bill or receipt. Allow up to 3 per entry.
- Packages: `image_picker`, `flutter_image_compress`. Compress to roughly 1280px long edge, JPEG quality ~75, aim for under 300 KB each.
- Store files in app-private storage (`path_provider` application documents directory), with the relative path in a new `entry_attachments` table (`id`, `entryId`, `path`, `createdAt`).
- Show thumbnails on the entry card; tap opens a full-screen viewer with pinch-zoom and Share.
- Soft-delete: attachments follow the entry to Trash and are purged with it (delete the files at purge time).
- Backups: encrypted `.ledgerbak` may include attachments (make it a toggle "Include photos"; default on, with a size estimate). Plain Excel/CSV never includes them.
- Orphan cleanup on app start: delete files without a DB row.

**Acceptance:** add 2 photos → they survive an app restart; purge entry → files removed; backup with photos round-trips.

### 24. Entry edit history

**Problem.** The UI only shows an `(edited)` marker, so the shopkeeper cannot tell what changed. In a money app this matters for disputes.

**Requirements**
- New `entry_revisions` table: `id`, `entryId`, `amountPaise`, `direction`, `note`, `dueDate`, `editedAt`.
- Write a revision row of the old values on every edit (not on create).
- Tapping `(edited)` opens a bottom sheet listing revisions: old value → new value with timestamps.
- Revisions are kept for the life of the entry and deleted when the entry is purged.
- Exclude revisions from Excel/CSV export, include them in the JSON and encrypted backups.

**Acceptance:** edit amount 500 → 600 → sheet shows the 500 → 600 change with the time.

### 25. Duplicate contact detection

- On `AddPersonDialog` save and on import: normalise the phone (`phone.dart`); if another active contact has the same normalised number, show "Ramesh already has this number" with **Open existing** / **Save anyway**.
- Same-name check (case-insensitive, trimmed) is a softer hint, not a block.
- Import preview shows a "Possible duplicates" count and lets the user choose **Skip** or **Merge into existing** (merge = add entries to the existing contact, keep its details).
- Phone is optional, so contacts without a phone are never flagged on phone.

**Acceptance:** adding a second contact with `98765 43210` and `+91 9876543210` triggers the warning.

### 26. Customer notes, tags & optional interest

Keep this small and optional; hide it behind an "More details" expander so the main form stays quick.
- **Notes:** free text (address, shop name, anything), shown on Person detail.
- **Tags:** a few free-text tags (for example "Neighbour", "Wholesale"). Add a tag filter row to the People screen, after the existing chips.
- **Preferred reminder language:** `en` / `hi` / `gu`, used by Item 21 and the WhatsApp picker default.
- **Optional simple interest:** per-contact annual rate (percent, one decimal) applied to the overdue amount only, calculated on read, never written into the ledger as an entry. Show as an informational line "Interest so far: ₹X" with the formula in an info sheet. Off by default; clearly labelled as informational so it never silently changes balances.
- All fields are nullable; Drift migration only adds columns.

**Acceptance:** tag filter narrows the list; interest line appears only for contacts with a rate set and never changes the running balance.

---

## Phase 11 — Voice, Onboarding & Layout

### 27. Expanded voice commands

Today voice only creates entries. Extend `voice_parser.dart` and `VoiceSheet` with these intents, each still ending in a confirmation step before anything is saved:
- **Balance query:** "Ramesh ka kitna baaki hai?" → shows and reads out the balance (no write).
- **Set promise:** "Ramesh ne Friday tak dene ka kaha" → opens `PromiseModal` prefilled.
- **Settle / received:** "Ramesh se 500 mile" → Received entry.
- **Open customer:** "Ramesh dikhao" → pushes `/people/:id`.
- Support relative dates (aaj, kal, parso, Friday tak) in Hindi, Gujarati and English, resolved in IST.
- Ambiguous names show the top 3 matches from `customer_matcher.dart` to pick from.
- Keep the offline gateway behaviour: if transcription is unavailable, offer a typed command box that goes through the same parser.
- Add a parser test table with at least 40 utterances per language.

**Acceptance:** each intent works from a typed command in all three languages; no intent writes data without the confirm tap.

### 28. Onboarding, sample data & app shortcuts

- **First run:** a 3-screen intro (what the app does, offline and private, how to add a customer), skippable, with language chosen on the first screen.
- **Sample data:** a "Try with sample data" option that loads 3 fake customers, clearly named "Sample – …", and a one-tap **Remove sample data** in Settings → Data. Never mix sample data into real exports; flag rows with `isSample`.
- **Contextual hints:** one-time tooltips for the Mic FAB and the swipe/long-press actions, tracked in secure/shared preferences.
- **Android app shortcuts** (long-press the launcher icon) using `quick_actions`: Add entry, Add person, Voice entry, Overdue. These reuse the same deep-link handler as the home widget, and go through the app lock.

**Acceptance:** fresh install shows the intro once; sample data can be removed completely; launcher shortcuts open the right sheet.

### 29. Tablet two-pane layout & dashboard period filter

- **Two-pane at width above 900dp:** People list on the left, Person detail on the right (no push navigation in that mode). Keep the existing single-pane flow below 900dp and keep `/people/:id` deep links working for both modes.
- **Dashboard period filter:** chips for This Month / Last 30 Days / All time that scope the Recent Activity feed and the "gave / received this period" line. The totals card (You'll get / Advance / Net) always stays all-time, since it is a live balance. Make the distinction visible in labels.
- Persist the chosen period across restarts.

**Acceptance:** rotating a tablet keeps the selected person; the totals card is unaffected by the period filter.

---

## Phase 12 — Release Hardening

### 30. Release hardening

- **APK size:** enable R8/ProGuard shrinking and resource shrinking, build per-ABI APKs (`--split-per-abi`) and publish all of them on the release; the update flow chooses the right ABI. Subset the Devanagari/Gujarati fonts to the glyphs needed.
- **Local diagnostics log:** a rolling log file (last ~500 lines, no customer names, no amounts, no keys) with Settings → About → **Share diagnostics** so bugs can be reported without a crash service. Nothing leaves the device unless the user shares it.
- **Auto-backup folder:** let the user pick a folder with the Storage Access Framework (`file_picker` directory picker, or a persisted SAF URI). If that folder is synced by Google Drive or similar, backups sync for free without any API keys. Weekly encrypted backup there, keep the last 5, show the last success or failure in Settings.
- **Crash-safe writes:** confirm all multi-row operations (import, restore, batch delete/restore, purge) run in a single Drift transaction.
- **Startup time:** lazy-initialise Groq/connectivity/contacts services; target a cold start under 2 seconds on a mid-range phone.
- **Versioning:** semantic version plus incrementing build number; the changelog is generated from the release notes and shown in the update dialog.

**Acceptance:** per-ABI APK is under the agreed size target (set a number after the first measurement); diagnostics file contains no PII; a killed app mid-import leaves no partial data.

---

## 31. Definition of Done (per item)

- Implemented in all three languages and both themes.
- Unit/widget tests added and passing; `flutter analyze` clean.
- No new network dependency beyond what is listed (Groq/proxy, GitHub Releases).
- `FRONTEND.md` updated for anything user-visible.
- Manually checked on a small phone (360×640), a large phone, and a tablet width.

## 32. New Dependencies (summary)

| Package | Purpose |
|---|---|
| `local_auth` | Biometric / device credential |
| `cryptography` | PBKDF2/Argon2, AES-256-GCM, PIN hashing |
| `flutter_local_notifications`, `timezone` | Reminders |
| `workmanager` (or `android_alarm_manager_plus`) | Reschedule after reboot |
| `pdf`, `printing` | Statement PDFs |
| `crypto` | SHA-256 for APK verification (if not using `cryptography`) |
| `image_picker`, `flutter_image_compress` | Bill photo attachments (Item 23) |
| `quick_actions` | Launcher long-press shortcuts (Item 28) |

## 33. Suggested Android Manifest / Native Changes

- Permissions: `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `REQUEST_INSTALL_PACKAGES`. Add exact-alarm permissions only if truly required.
- `MainActivity.kt`: MethodChannel for `FLAG_SECURE`.
- Native widget layout: support the hidden-amounts state.
- `FileProvider` config for APK install and sharing PDFs/backups/attachments.
- Launcher shortcuts declared through `quick_actions`; enable R8 and resource shrinking in `build.gradle`.
- Camera permission is only needed if you use an in-app camera; the system picker path via `image_picker` avoids it where possible.
