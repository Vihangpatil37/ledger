# Ledger (`android_app`) — Phone Frontend Reference

A complete guide to the Flutter mobile frontend in `android_app/`.

---

## 1. Overview & Tech Stack

- **Framework**: Flutter (Material 3, Dart SDK `^3.14.0`)
- **State Management**: `flutter_riverpod` (`^3.5.0`) — reactive providers in `lib/features/providers.dart`
- **Navigation**: `go_router` (`^18.1.4`) — `StatefulShellRoute.indexedStack` + root-pushed detail routes
- **Local Database**: `drift` (`^2.35.4`) + `sqlite3_flutter_libs` (offline-first SQLite with WAL mode & foreign keys)
- **Localization**: `flutter_localizations` + `intl` (`^0.20.3`) — English (`en`), Hindi (`hi`), Gujarati (`gu`)
- **Key UI & Device Packages**:
  - `qr_flutter` — NPCI UPI QR code rendering
  - `excel` — `.xlsx` workbook export and import
  - `record` + `dio` + `connectivity_plus` — Voice recording and Groq Whisper transcription
  - `flutter_secure_storage` — Encrypted storage for Groq API key, proxy URL, and consent flag
  - `flutter_contacts` + `permission_handler` — Native phone contact picker
  - `file_picker` + `path_provider` + `share_plus` — Real file export (`XFile`) and import (`.xlsx`, `.csv`, `.json`)
  - `url_launcher` — WhatsApp (`wa.me`), UPI (`upi://pay`), and GitHub Releases links

---

## 2. Design System & Theme (`lib/core/theme.dart`)

The app uses the **Heritage Khata** theme (`KhataTheme.lightTheme` and `KhataTheme.darkTheme`) via a custom `ThemeExtension<KhataColors>`:

| Token | Light Mode | Dark Mode | Usage |
| :--- | :--- | :--- | :--- |
| `paper` | `#F8F6F0` | `#121110` | Scaffold background |
| `surface` | `#FFFFFF` | `#1C1A17` | Cards, bottom sheets, inputs |
| `ink` | `#1E1B18` | `#F5F2EB` | Primary text, primary buttons, FAB |
| `rule` | `#E5E0D4` | `#2D2A25` | Card borders, dividers, drag handles |
| `debit` | `#B93826` | `#F87171` | *You'll get* / Udhar (receivables), destructive actions |
| `credit` | `#246645` | `#34D399` | *Advance (Jama)* / Received, saved checkmark |
| `focus` | `#3B5BDB` | `#818CF8` | Active tab, subtitle pill, promises, focus rings |
| `whatsapp` | `#0F766E` | `#15803D` | WhatsApp reminder buttons (WCAG AA contrast >= 4.5:1 with white text) |
| `warning` | `#B45309` | `#FBBF24` | Overdue & moderate reliability badges |
| `debitLight` / `creditLight` / `focusLight` / `warningLight` | Tinted light fills | Tinted dark fills | Badge & avatar backgrounds |

### Shared Theme Rules
- **Tabular Figures**: `KhataTheme.tabularFigures` (`[FontFeature.tabularFigures()]`) is applied to currency amounts so digits align cleanly.
- **Cards**: Flat (`elevation: 0`), `12px`–`16px` radius, `1px` `khata.rule` border.
- **Dividers**: `DividerThemeData(color: khata.rule, thickness: 1)`.
- **Bottom Sheets**: `khata.surface` background with `24px` rounded top corners.

---

## 3. Navigation & Adaptive Layout (`lib/app.dart`, `lib/features/shell/adaptive_shell.dart`)

### Routing Architecture
- **4 Stateful Tabs** (`StatefulShellRoute.indexedStack`):
  1. `/` — **Dashboard** (`HomeScreen`)
  2. `/people` — **People** (`PeopleScreen`)
  3. `/trash` — **Trash** (`TrashScreen`)
  4. `/settings` — **Settings** (`SettingsScreen`)
  - Tab state (scroll position, search query, form inputs) is preserved when switching tabs.
- **Root-Pushed Detail Route**:
  - `/people/:id` (`PersonDetailScreen`) uses `parentNavigatorKey: rootNavigatorKey` and is opened with `context.push('/people/$id')`, so it displays a native Back button, hides the bottom nav bar, and returns to whichever tab opened it.
- **Fallback**: `errorBuilder` falls back to `HomeScreen`.

### Responsive Breakpoints (`AdaptiveShell`)
- **Mobile (`maxWidth <= 600dp`)**:
  - Notched `BottomAppBar` with 4 destinations and a center-docked circular **Mic FAB** (`mic_fab_mobile`).
  - `resizeToAvoidBottomInset: false` keeps the `BottomAppBar` anchored behind the soft keyboard, and `mic_fab_mobile` hides automatically whenever `MediaQuery.viewInsetsOf(context).bottom > 0` so it never overlaps text fields.
  - Scrollable screens include `88dp` bottom padding so content clears the Mic FAB notch.
- **Tablet / Wide (`maxWidth > 600dp`)**:
  - Left `NavigationRail` with a top Mic FAB (`mic_fab_rail`).
  - Main content is centered inside `ConstrainedBox(maxWidth: 760)` so cards and forms do not stretch across wide displays.

### Android Home Screen Widget (`lib/features/home/home_widget_service.dart`)
- Syncs `Ledger`, custom subtitle, `You'll get`, `Advance (Jama)`, and `overdueCount` to the native Android home widget whenever `homeSummaryProvider`, `profileProvider`, or `localeProvider` changes.
- Supports 1-tap widget deep-link actions: `people`, `add_entry` (opens `EntryFormSheet`), and `voice` (opens `VoiceSheet`).

---

## 4. Screens (`lib/features/`)

### A. Dashboard (`home/home_screen.dart`)
- **Header**: App title (`Ledger`), custom subtitle pill (e.g. `Personal Khata`), formatted IST date (`Dates.formatTodayHeader()`, e.g. `Tue, 1 Dec 2026`), and a Settings shortcut icon.
- **Totals Card (`_TotalsCard`)**: Two-column summary showing **You'll get** (with contact count) and **Advance Deposit (Jama)** (with contact count), separated by a rule divider from **Net balance**. Uses `FittedBox(BoxFit.scaleDown)` + `tabularFigures` to prevent narrow-screen overflows.
- **Quick Actions**: `Add person` (`AddPersonDialog`) and `Quick entry` (`EntryFormSheet`) buttons (`48dp` min height).
- **Overdue Banner**: Appears when `summary.overdueCount > 0`; tapping **View All** sets `homeFilterProvider` to `'OVERDUE'` and switches to `/people`.
- **Today's Follow-up Queue (`_FollowUpCard`)**: Cards for `brokenPromise` and `overdue` customers showing balance, formatted promise date, optional note, **Set Promise** (`PromiseModal`), and **WhatsApp** reminder (`WhatsAppLanguagePicker` → `wa.me`). Tapping a card pushes `/people/:id`.
- **Recent Activity (`_RecentEntryCard`)**: Chronological feed of latest entries with direction arrow, formatted date, note, and signed amount; tapping opens `/people/:id`. Supports pull-to-refresh (`RefreshIndicator`).

### B. People Directory (`people/people_screen.dart`)
- **Search Bar**: Filters contacts in real time (`searchQueryProvider`) with a one-tap clear (`×`) button (`people_search_clear`).
- **Filter Chips**: Horizontal scrollable chips — `All`, `Debtors`, `Creditors`, `Overdue`, `Settled`.
- **Contact Cards (`_PersonCard`)**: Initials avatar, name, **Reliability Tier** badge (`Excellent`, `Moderate`, `Risky`, `New`), Indian-formatted phone, `Overdue` pill if applicable, balance + subtitle (`You'll get` / `Advance (Jama)` / `Settled`), and an edit button (`40×40dp` touch target) opening `AddPersonDialog`.
- **FAB**: `add_person_fab` opens `AddPersonDialog` (automatically hides while the keyboard is open).

### C. Person Detail (`person_detail/person_detail_screen.dart`)
- **Contact Header**: Avatar, name, phone, Reliability score pill (`%` + tier label), and active Promise row (formatted date + note).
- **Balance Card**: Total **Gave** and **Received** (both `FittedBox` + `tabularFigures`), plus **Running Balance**.
- **Quick Actions (2×2 grid)**: **Settle** (`SettleModal`), **Promise** (`PromiseModal`), **WhatsApp** (full statement reminder), and **Quick entry** (`EntryFormSheet` pre-selected for this contact).
- **Activity History**: Date filter dropdown (`All`, `This Month`, `Last 30 Days`) and entry cards with formatted created/due dates, `(edited)` indicator, edit button, and delete confirmation dialog.

### D. Trash (`trash/trash_screen.dart`)
- Lists soft-deleted contacts and entries within the 30-day retention window (`daysRemaining` badge + amount).
- Supports **Restore** (restoring batch-deleted contacts/entries together), **Purge** (permanent delete with confirmation), and **Empty Trash**.

### E. Settings (`settings/settings_screen.dart`)
1. **Language**: `Phone default`, `English`, `हिन्दी`, `ગુજરાતી` (instant switch via `localeProvider`).
2. **Appearance & Theme**: `System`, `Light`, `Dark` (`themeModeProvider`).
3. **Ledger Profile / Subtitle**: `App Subtitle / Purpose` text field with 500ms debounced autosave (plus immediate save on Done/focus loss) and a green checkmark (`subtitle_saved_icon`) shown on the right when saved.
4. **UPI Payment Details**: `UPI ID` and `Payee Name` fields with Save button.
5. **BYO Groq API Key & Voice Proxy**: Obscured Groq API key field with 500ms debounced + focus-loss autosave, optional `https://` Voice Proxy URL field, and Save button.
6. **Data Backup & Migration**:
   - **Export Excel (.xlsx)** — exports a 3-sheet `.xlsx` file (`Entries`, `Contacts`, `Profile`) via OS share sheet (`XFile`).
   - **Import Excel / CSV (.xlsx, .csv)** — picks `.xlsx`, `.csv`, or `.txt`, shows a validation preview dialog (valid vs. skipped rows), and imports atomically.
   - **Export JSON Backup** — shares a `.json` `XFile`.
   - **Restore JSON Backup** — picks `.json` (supports native v1 and web v2 schemas).
7. **App Version & GitHub Updates**: Checks `Vihangpatil37/ledger-app` GitHub Releases via `UpdateService` and prompts to download newer APKs.

---

## 5. Modals & Bottom Sheets

| Component | File | Purpose |
| :--- | :--- | :--- |
| `EntryFormSheet` | `entry/entry_form_sheet.dart` | Add or edit a `GAVE` (Udhar) or `RECEIVED` (Jama) entry with contact picker, amount, note, and optional due date. |
| `VoiceSheet` | `voice/voice_sheet.dart` | 5-state voice entry flow (`idle`, `listening`, `processing`, `confirming`, `error`) with consent dialog, 60s/1MB `.m4a` recording, connectivity + DNS check, Groq Whisper transcription, customer fuzzy-matching, and confirmation. |
| `AddPersonDialog` | `people/add_person_dialog.dart` | Create or edit a contact with TRAI phone validation and native phonebook import via `ContactPickerService`. |
| `PromiseModal` | `person_detail/promise_modal.dart` | Set or clear a customer's payment promise date (with quick date presets) and note. |
| `SettleModal` | `person_detail/settle_modal.dart` | Partial/full settlement (`25%`, `50%`, `75%`, `100%`) with NPCI `upi://pay` QR code (`qr_flutter`) and UPI app launch. |
| `WhatsAppLanguagePicker` | `common/whatsapp_language_picker.dart` | Lets the shopkeeper choose English, Hindi, or Gujarati before opening WhatsApp. |

---

## 6. Formatting & Localization (`lib/core/`, `lib/l10n/`)

- **Localization (`l10n/`)**: ARB-generated `AppLocalizations` (`en`, `hi`, `gu`) covering all labels, dialogs, and WhatsApp templates.
- **Dates (`core/dates.dart`)**: All calculations are pinned to IST (`UTC+05:30`). Storage uses strict `YYYY-MM-DD`; UI labels use `Dates.formatDisplayDate` (`Today`, `Yesterday`, `Tomorrow`, or `1 Dec 2026`) and `Dates.formatTodayHeader` (`Tue, 1 Dec 2026`).
- **Money (`core/money.dart`)**: Exact integer paise arithmetic (max `999,999,999` paise = `₹99,99,999.99`) with Indian numbering format (`₹1,23,456.78`).
- **Phone (`core/phone.dart`)**: Normalizes 10-digit Indian mobile numbers (6–9 prefix) to `+91 XXXXX XXXXX` for display and `91XXXXXXXXXX` for `wa.me`.

---

## 7. Frontend File Map

```text
android_app/lib/
├── app.dart                                # GoRouter config, StatefulShellRoute, MaterialApp.router
├── main.dart                               # App entry point
├── core/
│   ├── dates.dart                          # IST date math & display formatting
│   ├── money.dart                          # Integer paise & INR formatting
│   ├── phone.dart                          # Indian phone normalization & WhatsApp digits
│   └── theme.dart                          # KhataColors (light/dark) & KhataTheme
└── features/
    ├── providers.dart                      # Riverpod providers & notifiers
    ├── common/
    │   └── whatsapp_language_picker.dart   # WhatsApp message language chooser
    ├── entry/
    │   └── entry_form_sheet.dart           # Add/edit transaction bottom sheet
    ├── home/
    │   ├── home_screen.dart                # Dashboard tab
    │   └── home_widget_service.dart        # Android home widget bridge
    ├── models/
    │   └── ui_models.dart                  # View state models
    ├── people/
    │   ├── add_person_dialog.dart          # Add/edit contact dialog
    │   ├── contact_picker_service.dart     # Native contacts wrapper
    │   └── people_screen.dart              # People directory tab
    ├── person_detail/
    │   ├── person_detail_screen.dart       # Customer ledger screen
    │   ├── promise_modal.dart              # Payment promise modal
    │   └── settle_modal.dart               # Settlement & UPI QR modal
    ├── settings/
    │   └── settings_screen.dart            # Settings & backup tab
    ├── shell/
    │   └── adaptive_shell.dart             # BottomAppBar / NavigationRail shell
    ├── trash/
    │   └── trash_screen.dart               # 30-day trash recovery tab
    └── voice/
        ├── customer_matcher.dart           # Fuzzy contact matching
        ├── transcription_gateway.dart      # BYO Groq / HTTPS Proxy / Offline gateways
        ├── voice_controller.dart           # Recording, consent & connectivity controller
        ├── voice_parser.dart               # Multilingual intent parser
        └── voice_sheet.dart                # Voice recording & confirmation sheet
```
