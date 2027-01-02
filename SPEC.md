# Injo — Flutter App Specification

> **Status:** Final v3.0 (v1.0 released; v1.1 branch `feat/v1.1-photos-calendar-todos` planned)  
> **Target Platform:** Android only (`com.injo.app`), mobile-first portrait (clean Dart architecture so iOS can be added later)  
> **Reference Viewport:** `1080×2412` px (approx. `412×915` dp logical resolution)  
> **Design References:** [`Design/`](Design/) (10 screenshots)

---

## 1. Product Overview

**Injo** is a minimal, free, offline-first **check-in journaling** app — **no accounts, no cloud sync, no paywall, and no trial gating**. Between tasks, users pause briefly, tap **Check in**, write a line or two about how the last thing went and what comes next, and optionally pick a mood on a 5-point scale.

Check-ins form a reverse-chronological thread on **Today** connected by a **mood-driven linear gradient**, giving an at-a-glance sense of how mood shifted throughout the day. In **v1.1**, check-ins can also attach a **local photo** (displayed as a circular punch on the right that expands full-screen), **Todos** holds a persistent task list whose status (`In progress` / `Completed`) changes **only** through a check-in via `#task`, **Review** plots mood transitions horizontally over time with a blended mood bar, **History** offers a swipeable **story-archive-style circular calendar** (with day photos or mood-ringed day numbers leading to `/day/:date`), and **Settings** provides 10 curated Light/Dark themes, a custom Accent + Background scheme picker, gentle local reminders, Markdown export & import, and an offline-first developer **About** section.

### Core Principles
- **Low-friction capture:** One tap to write; keyboard opens immediately.
- **Mood as a continuum:** Node colors encode mood and blend smoothly via linear gradients along both vertical threads and the horizontal Review timeline.
- **Quiet editorial craft:** Warm surfaces, `1 px` hairlines, generous whitespace, serif reflective prompts paired with clean sans-serif UI.
- **100% local & free:** Zero payment code, analytics, or network calls. Local SQLite storage + Markdown export.

### Reference Screenshots

| Screen / State | Screenshot | Notes vs. v2.0 Spec |
| --- | --- | --- |
| Onboarding 1 — Concept | [`Screenshot_2026-12-29-21-37-22-00`](Design/Screenshot_2026-12-29-21-37-22-00_c0ed9aad1f13b923d2a1557de295e0ba.jpg) | Exact match |
| Onboarding 2 — Check-in thread | [`Screenshot_2026-12-29-21-37-26-02`](Design/Screenshot_2026-12-29-21-37-26-02_c0ed9aad1f13b923d2a1557de295e0ba.jpg) | Mock thread updated to reflect hollow first-of-day node + mood gradient |
| Onboarding 3 — Reminders opt-in | [`Screenshot_2026-12-29-21-37-29-62`](Design/Screenshot_2026-12-29-21-37-29-62_c0ed9aad1f13b923d2a1557de295e0ba.jpg) | Exact match |
| Today — Empty state | [`Screenshot_2026-12-29-21-37-36-73`](Design/Screenshot_2026-12-29-21-37-36-73_c0ed9aad1f13b923d2a1557de295e0ba.jpg) | **`✦ 7 days left` badge removed** |
| Check-in composer | [`Screenshot_2026-12-29-21-37-43-73`](Design/Screenshot_2026-12-29-21-37-43-73_c0ed9aad1f13b923d2a1557de295e0ba.jpg) | Extended to also support edit/delete mode & tappable time |
| Today — Populated thread | [`Screenshot_2026-12-29-21-38-02-84`](Design/Screenshot_2026-12-29-21-38-02-84_c0ed9aad1f13b923d2a1557de295e0ba.jpg) | **`✦ 7 days left` badge removed**; connector renders linear mood gradient |
| Review — "Your day" summary | [`Screenshot_2026-12-29-21-38-06-39`](Design/Screenshot_2026-12-29-21-38-06-39_c0ed9aad1f13b923d2a1557de295e0ba.jpg) | Continuous multi-hour gradient axis + soft-blended gradient mood bar |
| History — Empty state | [`Screenshot_2026-12-29-21-38-10-78`](Design/Screenshot_2026-12-29-21-38-10-78_c0ed9aad1f13b923d2a1557de295e0ba.jpg) | Exact match |
| Settings — Top | [`Screenshot_2026-12-29-21-38-17-51`](Design/Screenshot_2026-12-29-21-38-17-51_c0ed9aad1f13b923d2a1557de295e0ba.jpg) | Expanded to 10 presets + `Custom` color scheme picker |
| Settings — Scrolled | [`Screenshot_2026-12-29-21-38-19-73`](Design/Screenshot_2026-12-29-21-38-19-73_c0ed9aad1f13b923d2a1557de295e0ba.jpg) | Adds inline interval chips (`60/90/120/180 min`) when check-in reminder is ON |

---

## 2. Information Architecture & Navigation

```mermaid
flowchart TD
    Launch["App Launch"] -->|"onboardingComplete == false"| Onb1["Onboarding 1: Pause between tasks"]
    Onb1 -->|"Next"| Onb2["Onboarding 2: One check-in, a few words"]
    Onb2 -->|"Next"| Onb3["Onboarding 3: A few gentle reminders?"]
    Onb1 -->|"Skip"| Main["Main Shell (5-Tab Bottom Nav)"]
    Onb2 -->|"Skip"| Main
    Onb3 -->|"Turn on reminders"| Perm["Android Notification Permission"]
    Perm --> Main
    Onb3 -->|"Not now"| Main
    Launch -->|"onboardingComplete == true"| Main

    subgraph Main["Main Shell (Persistent Bottom Navigation)"]
        Today["Today Tab"]
        Todos["Todos Tab"]
        Review["Review Tab (Today)"]
        History["History Tab (Calendar)"]
        Settings["Settings Tab"]
    end

    Today -->|"+ Check in FAB"| Create["Check-in Composer (Create + #task + Photo)"]
    Today -->|"Tap entry"| Edit["Check-in Composer (Edit / Delete)"]
    Today -->|"Tap circular punch"| Viewer["Full-Screen Image Viewer"]
    Todos -->|"+ Add task / Tap task"| TaskSheet["Add / Edit / Delete Task Sheet"]
    History -->|"Tap day circle"| DayDetail["Day Detail Route (/day/:date)"]
    DayDetail -->|"Tap entry"| Edit
    DayDetail -->|"Tap circular punch"| Viewer
    DayDetail -->|"Day review button"| DayReview["Day Review Route (/review/:date)"]
    Settings -->|"Custom swatch"| CustomTheme["Custom Color Scheme Sheet"]
    Settings -->|"09:00 / 18:00"| TimePicker["Time Picker Dialog"]
    Settings -->|"Export / Import journal"| Export["Android Share / SAF Picker (.md)"]
```

### Persistent Bottom Navigation Bar
- **Height:** `64–72 dp` + bottom safe-area inset.
- **Surface:** Matches `palette.background`, separated from content by a `1 px` top hairline divider (`palette.divider`). No Material 3 pill indicator behind active icons.
- **Items (5):**
  1. **Today** — Sun / rays outline icon
  2. **Todos** — Minimal rounded square/list checklist outline icon (`InjoNavIconType.todos`)
  3. **Review** — Sunrise / half-sun above horizon outline icon
  4. **History** — Calendar outline icon
  5. **Settings** — Horizontal sliders / tune outline icon
- **States:** Active icon & label in `palette.textPrimary`; inactive in `palette.textSecondary`. Keep labels compact (`11–12 sp`, `maxLines: 1`) so all 5 tabs breathe comfortably on `360 dp`+ viewports.
- **State preservation:** Uses `StatefulShellRoute.indexedStack` so scroll position and selected calendar month persist across tab switches.

---

## 3. Design System & Visual Tokens

### 3.1 Semantic Palette Structure (`ThemeExtension<InjoPalette>`)

Every preset (and the user's custom scheme) supplies both a **Dark** and **Light** `InjoPalette`:

| Token | Role |
| --- | --- |
| `background` | Scaffold, bottom nav bar, composer background |
| `surfaceElevated` | `+ Check in` floating pill, selected segmented control (`System`), onboarding primary button (`+3%` subtle lightness shift) |
| `surfaceButtonDisabled` | Disabled `Done` / `Save` button fill |
| `divider` | `1 px` hairlines under headers, composer input underline, nav top border, unselected `Light`/`Dark` borders |
| `borderControl` | Toggle switch outline/thumb (`off` state), subtle control outlines |
| `textPrimary` | Primary UI text, notes, active nav item, prompts |
| `textSecondary` | Body copy, timestamps, date subtitles, section headers, inactive nav items, secondary prompt, unselected mood icons |
| `textDisabled` | Disabled button label |
| `accent` | Theme swatch dot, **untagged (no-mood) check-in node color**, active switch highlight |

### 3.2 Mood Palette (5-Point Scale)

All 10 hues clear WCAG AA (`≥ 4.5:1`) against `Paper` dark (`#141412`) and light (`#F7F6F2`). `Great` dark (`#4FC7A1`) is sampled directly from the screenshots.

| Value | Label | Icon (Outlined Circle) | Dark Hex | Dark Contrast vs `#141412` | Light Hex | Light Contrast vs `#F7F6F2` |
| --- | --- | --- | --- | --- | --- | --- |
| `1` | Awful | Deep frown + downturned brows | `#E07A7A` | 6.35:1 | `#B84242` | 4.98:1 |
| `2` | Low | Frown | `#E5A36C` | 8.60:1 | `#A65A1E` | 4.73:1 |
| `3` | Okay | Straight mouth | `#D4C174` | 10.26:1 | `#806916` | 4.92:1 |
| `4` | Good | Gentle smile | `#7BC9A8` | 9.45:1 | `#2E7D60` | 4.60:1 |
| `5` | Great | Wide open smile | `#4FC7A1` | 8.80:1 | `#187A5B` | 4.89:1 |

*Mood node color helper:* `colorForEntry(CheckIn entry, InjoPalette palette)` returns `mood.colorFor(brightness)` when `entry.mood != null`, otherwise `palette.accent`.

### 3.3 Mood Linear Gradient Rules (Shared Utility)
- **Vertical thread (`Today` & `History`):**
  - Entries display reverse-chronologically (newest at top, oldest at bottom).
  - For each consecutive pair `(upperEntry, lowerEntry)`, paint the connecting `1.5 px` vertical segment with a `LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [colorFor(upperEntry), colorFor(lowerEntry)])`.
  - Lines terminate cleanly at each node's outer perimeter — never cutting through the interior of the hollow first-of-day ring.
  - A single entry on a day renders only its hollow ring with no connector line.
- **Horizontal axis (`Review`):**
  - Chronological left-to-right (oldest → newest) spanning the active hour window (`[startHour, endHour]`).
  - Axis segment between the first and last check-in dot renders a `LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: dotColors, stops: normalizedPositions)` (duplicate positions nudged cleanly or merged to latest dot color at identical timestamps).
  - Unused leading/trailing tails outside `[firstDotX, lastDotX]` render in `palette.divider`.
- **Mood distribution bar (`Review`):**
  - Calculated over **mood-tagged check-ins only** (untagged entries excluded from the denominator, matching the observed screenshot `Great 100%` + `2 check-ins`).
  - Full-width stadium bar (`12–14 dp` tall) using a **soft-blended proportional `LinearGradient`**: moods are ordered left-to-right from `Awful → Great` (or dominant), where each mood occupies its proportional span `[start, end]` with a smooth feathered blend (`±6%` transition band, clamped) into its neighbor. A single mood renders as a solid rounded bar; zero tagged entries renders a subtle empty track (`palette.surfaceElevated`).

### 3.4 10 Curated Theme Presets (Light & Dark, WCAG AA Verified)

Every preset below was contrast-checked (`textPrimary` `> 15:1`, `textSecondary` `≥ 5.9:1`, `accent` `≥ 4.6:1`).

| # | Name | Dark `bg` | Dark `elevated` | Dark `divider` | Dark `textPri` | Dark `textSec` | Dark `accent` | Light `bg` | Light `elevated` | Light `divider` | Light `textPri` | Light `textSec` | Light `accent` |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | **Paper** *(default)* | `#141412` | `#262523` | `#343331` | `#E9E8E4` | `#9D9A95` | `#C3C1BB` | `#F7F6F2` | `#EAE8E2` | `#DAD7CE` | `#1B1A17` | `#615E57` | `#6E6A61` |
| 2 | **Sage** | `#111612` | `#202821` | `#2D382F` | `#E6ECE7` | `#95A698` | `#9DB7A4` | `#F3F6F3` | `#E4EBE5` | `#CFDBD1` | `#161F17` | `#4E6051` | `#4C7458` |
| 3 | **Dusk** | `#151219` | `#25202C` | `#342E3D` | `#ECE8F0` | `#A49BAD` | `#B2A1CA` | `#F6F3F9` | `#EAE4F0` | `#D9D0E3` | `#1E1826` | `#5D526B` | `#6E5694` |
| 4 | **Ocean** | `#10131A` | `#1E2430` | `#2B3444` | `#E5EAF2` | `#94A1B5` | `#99B2CC` | `#F2F5F9` | `#E2E9F2` | `#CDD8E6` | `#141C27` | `#4C5C72` | `#446B96` |
| 5 | **Clove** | `#171217` | `#292029` | `#382C38` | `#EFE8EE` | `#AC9AAA` | `#C49BBF` | `#F9F3F8` | `#EEE4EC` | `#DFCFE0` | `#241823` | `#665164` | `#864F80` |
| 6 | **Clay** | `#181310` | `#2B221D` | `#3B2F28` | `#F1E9E4` | `#AF9D92` | `#D49A7A` | `#F9F4F0` | `#EFE5DD` | `#E0D2C6` | `#251B16` | `#695448` | `#A35C38` |
| 7 | **Moss** | `#141610` | `#24281D` | `#323729` | `#EBEDE5` | `#A0A691` | `#B2BD8D` | `#F5F6F1` | `#E8EBE0` | `#D6DACB` | `#1C1F15` | `#575D49` | `#64723D` |
| 8 | **Amber** | `#17140F` | `#29231B` | `#393125` | `#F0EBE2` | `#ADA18D` | `#D9B675` | `#FAF6EE` | `#EFE8DA` | `#E0D5C0` | `#241E14` | `#665B46` | `#855E17` |
| 9 | **Slate** | `#121417` | `#21252B` | `#2F343C` | `#E6E9ED` | `#98A0AB` | `#9BA8BA` | `#F3F5F7` | `#E5E8EC` | `#D2D7DE` | `#171B20` | `#505863` | `#4F6178` |
| 10 | **Rose** | `#181214` | `#2B2024` | `#3B2D32` | `#F2E8EB` | `#B29BA2` | `#D699AB` | `#FAF3F5` | `#F0E4E8` | `#E2CFD5` | `#26181D` | `#6B5159` | `#9F536A` |

*Presets 1–4 match the four named swatches in the Settings screenshots; Preset 5 (`Clove`) honors the partially visible `C...` plum-tinted swatch; Presets 6–10 extend the calm muted aesthetic.*

*For `surfaceButtonDisabled` and `textDisabled`, derive smoothly from `surfaceElevated` and `textSecondary` (e.g., `textSecondary` at 60% opacity over `surfaceElevated`), and set `borderControl` by blending `textSecondary` toward `background` at ~45%.*

### 3.5 Custom Color Scheme (Swatch #11: `Custom`)
- Appears as the 11th horizontally scrollable circular swatch (shows a subtle palette/tune icon + dual dot and label `Custom`).
- Tapping `Custom` selects it AND opens a dedicated **Custom color scheme** bottom sheet (re-editable via tapping again or an inline `Edit colors` link below the swatch row while `Custom` is active).
- **Separate Dark & Light pairs:** Segmented toggle inside the sheet switches between editing **Dark** and **Light** colors (`darkBgHex`, `darkAccentHex`, `lightBgHex`, `lightAccentHex`).
  - If the user edits only one mode, the counterpart auto-derives cleanly (hue-preserved high/low luminance shift) until explicitly edited.
- **Controls per mode:**
  - **Background** picker: color wheel / HSV plane + `#RRGGBB` hex text field.
  - **Accent** picker: color wheel / HSV plane + `#RRGGBB` hex text field.
  - **Live preview card:** Renders a mini mock timeline (`09:15`, hollow ring, gradient connector, note text, pill button) using the live derived palette.
  - **Reset** action restores defaults (`Paper` hex values for the active mode).
- **Automatic token derivation & WCAG contrast safeguard:**
  - `surfaceElevated`: shift `background` lightness by `+0.08` (dark bg) or `-0.05` (light bg).
  - `divider`: shift `background` lightness by `+0.13` (dark) or `-0.11` (light).
  - `borderControl`: shift `background` lightness by `+0.26` (dark) or `-0.24` (light).
  - `textPrimary`: high-contrast off-white tinted 5% toward bg hue (when bg luminance < 0.5) or deep charcoal tinted 5% toward bg hue (when bg luminance ≥ 0.5), guaranteed `≥ 10:1`.
  - `textSecondary`: midpoint neutral tuned to guarantee `≥ 4.5:1` contrast against `background`.
  - `accent`: if user-picked accent falls below `3.5:1` contrast against `background`, display a subtle non-blocking hint (`"Low contrast — text & dots adjusted for readability"`).

### 3.6 Typography
Bundled locally in `assets/fonts/` (zero runtime font fetching):
- **Serif (`Newsreader`):** Onboarding headlines and Check-in composer prompts.
- **Sans-Serif (`Inter`):** Screen titles (`Your day`, `History`, `Settings`), body text, buttons, timestamps, nav labels, notes.
- Enable `FontFeature.tabularFigures()` on all timestamps, time range pickers, and Review percentages.
- **Time format:** Respect OS 12h/24h setting (`MediaQuery.alwaysUse24HourFormatOf(context)`).

| Role | Family | Size (sp) | Weight | Line Height | Color Token | Usage |
| --- | --- | --- | --- | --- | --- | --- |
| Display Prompt | Newsreader | `30–32` | 400 | `1.18` | `textPrimary` / `textSecondary` | Onboarding titles, Check-in prompts |
| Screen Title | Inter | `24–26` | 400–500 | `1.25` | `textPrimary` | `Your day`, `History`, `Settings` |
| Time Range Value | Inter (tabular) | `24` | 400 | `1.2` | `textPrimary` | `09:00`, `18:00` in Settings |
| Entry Text | Inter | `18–19` | 400 | `1.35` | `textPrimary` | Timeline check-in notes |
| Onboarding Body | Inter | `16` | 400 | `1.45` | `textSecondary` | Onboarding paragraphs |
| Row / Button Title | Inter | `16–17` | 500 | `1.3` | `textPrimary` | Settings rows, mood labels, CTAs |
| Timestamp / Meta | Inter (tabular) | `13–14` | 400 | `1.2` | `textSecondary` | Check-in times, date headers, counts |
| Nav Label | Inter | `12` | 400–500 | `1.2` | `textPrimary` / `textSecondary` | Bottom navigation items |
| Helper / Subtitle | Inter | `13–14` | 400 | `1.35` | `textSecondary` | Settings descriptions, hints, empty states |

### 3.7 Spacing, Radii & Motion
- **Horizontal screen margin:** `24 dp`.
- **Pill buttons & FAB:** `BorderRadius.circular(999)`, vertical padding `14–16 dp`, horizontal `28–36 dp`.
- **Segmented mode buttons (`System` / `Light` / `Dark`):** `10 dp` radius, `1 px` border when unselected.
- **Mood distribution bar:** `12–14 dp` height, stadium ends.
- **Theme swatch circles:** `64–68 dp` diameter; selected swatch has `2 px` `textPrimary` outer ring.
- **Motion:** Quiet and fast — `200 ms` `Curves.easeOutCubic` for page/composer transitions, `180 ms` color tweens on theme switches, `150 ms` fade/color change on `Done`/`Save` button state and reminder interval chips expansion.

---

## 4. Screen-by-Screen Specifications

### 4.1 Onboarding Flow (3 Pages)
Shown once on first launch (`onboardingComplete == false`). `PageView` with anchored 3-dot progress indicator and CTA button.

1. **Page 1 — "Pause between tasks."**
   - Top-right: `Skip` text button (`textSecondary`).
   - Serif headline: `Pause between tasks.`
   - Body: `Take a short note in the gaps of your day: how the last thing went, and what comes next. A few seconds that help you switch on purpose.`
   - `CustomPainter` illustration: Two rounded note cards connected by a line interrupted by a centered hollow circle node.
   - Dots `● ○ ○` + `Next` pill button.
2. **Page 2 — "One check-in, a few words."**
   - Top-right: `Skip` text button.
   - Serif headline: `One check-in, a few words.`
   - Body: `Whenever you finish something or switch tasks, tap Check in and write a line or two. Your day builds into a thread you can look back on in History.`
   - Static illustrative 3-entry reverse-chronological thread showing the mood-gradient connector:
     - `11:30` — filled dot (`Great`) — `Outline drafted. Taking a short walk.`
     - `10:10` — filled dot (`Good`) — `Inbox done, felt good.` / `Next: the project outline.`
     - `09:05` — **hollow ring** (`Okay`) — `Slow start, coffee first.` / `Then: answer emails.`
   - Dots `○ ● ○` + `Next` pill button.
3. **Page 3 — "A few gentle reminders?"**
   - No `Skip` button at top-right.
   - Serif headline: `A few gentle reminders?`
   - Body: `A kick-off when your day begins, a reminder when it’s been a while since your last check-in, and a look back when your day ends. You can change this anytime in Settings.`
   - `CustomPainter` illustration: Semicircular day arc over horizon with sunrise icon (left), crescent moon (right), small arc markers, and bell icon at apex.
   - Dots `○ ○ ●` + `Turn on reminders` pill button (requests `POST_NOTIFICATIONS`; enables all 3 reminders if granted) + `Not now` text action below.

---

### 4.2 Today Screen
- **No top-right badge** (trial/paywall removed completely).
- **Cute cat mascot (`assets/images/injo_mascot_{dark,light}.png`):** Shown at `88×88 dp` above the empty-state prompt, and peeking at `34×34 dp` on the right side of the `Today` header row when populated (light/dark transparent variants adapt cleanly to every theme).
- **Floating primary CTA:** Centered stadium pill (`palette.surfaceElevated`) above the bottom nav bar (`~24 dp` bottom gap), `+ Check in`.
- **Empty state (0 check-ins today):** Vertically centered mascot + muted copy:  
  `No check-ins yet today. Pause, and note how you start.`
- **Populated state (≥ 1 check-in today):**
  - Header `Today` (`textSecondary`) + peeking mascot above a `1 px` `divider` hairline.
  - Vertically centered when few items fit without scrolling; top-aligned scrollable `ListView` when content exceeds available height.
  - Reverse-chronological rows (`TimelineEntryTile`):
    - Left rail (`~18 dp`): **hollow ring** for chronologically **first check-in of the day** (bottom row), **filled dots** for all subsequent entries. Node color = mood color if tagged, else `palette.accent`.
    - Vertical **linear gradient connector** (`1.5 px`) blending smoothly between adjacent node colors and terminating cleanly at the hollow ring's outer edge.
    - Timestamp (`textSecondary`, tabular, OS 12h/24h format) above note text (`textPrimary`).
    - **Task update pills** (if linked via `#task`): compact subtle pills right beneath the note text showing `title · In progress` (warm/accent dot) or `title · Completed` (check icon, mood/muted green tint).
    - **Right-side circular photo punch** (if `imagePath != null`): `48×48 dp` circular cropped thumbnail (`cacheWidth: 160`, thin `1 px` border using `palette.divider` or subtle mood tint) aligned on the right edge of the check-in row. **Tapping the circular punch** opens the full-screen **Image Viewer** (`InteractiveViewer` pinch-to-zoom, dark scrim, Hero transition, close `×`) — does NOT trigger edit mode.
    - **Tap anywhere else on the row** → opens Check-in Composer in **Edit mode**.

---

### 4.3 Check-in Composer (Create & Edit)

Full-screen route with `resizeToAvoidBottomInset: true` and auto-focused text field on Create.

#### Create Mode (from `+ Check in`)
- **Top bar:** Current local time at top-left; subtle close `×` icon at top-right (also dismisses on system back).
- **Context-aware dual serif prompts:**
  - First check-in of the day:
    - Primary (`textPrimary`): `How are you starting the day?`
    - Secondary (`textSecondary`): `What comes first?`
  - Subsequent check-ins:
    - Primary (`textPrimary`): `How did that go?`
    - Secondary (`textSecondary`): `What comes next?`
- **Underline-only text field:** Borderless, single `1 px` `divider` bottom line, auto-growing (`minLines: 1`, `maxLines: 6`), sentence capitalization.
- **Helper hint** below underline (`textSecondary`):
  ```
  e.g. A bit slow, coffee first.
  Then: answer emails.
  ```
- **Action row (Image + `#task`):** Quiet horizontal row directly below the hint (above the mood selector):
  - **`Add photo` chip** (camera/image outline icon): opens a minimal 2-option sheet (**Take photo** / **Choose from gallery**) powered by native Android intents via `MethodChannel('com.injo.app/media_picker')` — **zero new packages**.
    - Once attached, displays a **circular punch preview** (`48×48 dp`, tap to preview full-screen, subtle `×` badge to remove/replace).
    - Images are EXIF-rotated, downsampled to max `1600 px`, compressed JPEG quality `85`, and copied into private app storage (`<filesDir>/checkin_images/<uuid>.jpg`) so gallery deletions never break Injo.
  - **`#task` chip** (tappable pill): toggles the inline **Task Picker** panel manually. Typing `#task` (case-insensitive word token) inside the text field **also automatically reveals** the inline Task Picker!
- **Inline `#task` Picker & Linked Task Pills:**
  - Lists all persistent tasks currently in **`To do`** or **`In progress`** (plus any tasks already linked to this check-in).
  - Each row shows the task title and two compact toggle pills: **`In progress`** | **`Done`** (tapping the active pill unstages the update).
  - Staged task updates also render as compact removable pills right above the mood selector so users can clearly see what will change on save (even if they erase the `#task` text token).
  - **Multiple tasks** may be updated in a single check-in.
- **Optional mood selector:** Label `How do you feel?` + 5 evenly spaced outlined face icons (`48×48 dp` min touch targets). Single-select toggle (tap selected icon again to clear mood). Selected icon tints with its mood color.
- **Submit button:** Centered pill button `Done` above the keyboard. Enabled when **trimmed text is non-empty OR at least one task update is staged**; disabled (`surfaceButtonDisabled` / `textDisabled`) otherwise. (If saved with empty text + staged task updates, stores empty string or clean display with task pills only — timeline renders task pills cleanly.)
- **On submit:** Inserts `CheckIn` (with optional `imagePath`) + `check_in_task_updates` rows in one Drift transaction, recomputes affected tasks' canonical status/completion date, reschedules reminders, and pops back.

#### Edit Mode (tapping any check-in on Today or Day Detail)
- Pre-populates `content`, `mood`, `createdAt`, `imagePath`, and existing `check_in_task_updates`.
- **Top-left timestamp is a tappable pill/chip** opening `showTimePicker` to adjust the time of day (keeping the same `localDate`).
- **Top-right:** Subtle trash/delete icon (opens compact confirmation dialog: `"Delete this check-in?"` → `Cancel` / `Delete`).
- **Header prompt:** Subtle serif `"Edit check-in"` (`textPrimary`).
- **Primary button:** `Save` (enabled when trimmed text is non-empty OR ≥ 1 task update is staged).
- **Cleanup guarantees:**
  - Replacing or removing an image deletes the old orphaned `.jpg` file from `checkin_images/`.
  - Deleting a check-in deletes its `.jpg` file (if any) and cascades its `check_in_task_updates`, then **recomputes each affected task's canonical status** from the latest remaining update row (falling back to `'todo'` with `completedAt = null` if none remain).
  - Reschedules reminders if the modified/deleted entry belongs to today.

#### Full-Screen Image Viewer (`/image-viewer` modal route)
- Opened exclusively when tapping a check-in's **circular photo punch** (on Today, Day Detail, or Composer preview).
- Minimal matte-dark scrim (`#0B0B0A` @ 96% opacity), centered `InteractiveViewer` (pinch-to-zoom `1×–4×`), subtle top-right `×` close button, optional timestamp/caption whisper at bottom, tap background or back gesture to dismiss. Hero animation originates smoothly from the circular punch.

---

### 4.4 Todos Screen (`"Todos"` Tab)

Persistent task board with **one core constraint**: tasks **cannot** be checked off or marked in-progress directly on this screen. Status transitions (`In progress` / `Completed`) happen **strictly through a Check-in** via `#task`.

- **Header:** Sans-serif title `Todos` + quiet helper subtitle (`"Update progress from a check-in using #task"`).
- **Floating primary CTA:** Centered stadium pill (`palette.surfaceElevated`) above the bottom nav bar (`~24 dp` bottom gap), `+ Add task`.
  - Opens a minimal bottom sheet (`useRootNavigator: true`) with serif prompt `"New task"`, underline text input, and `Add` pill button.
- **Empty state (0 tasks):** Vertically centered muted copy:  
  `"No tasks yet. Add what you want to work on, then update it in a check-in with #task."`
- **Sections** (hairline-divided, hiding empty sections gracefully):
  1. **`In progress`** — tasks with `status == inProgress`. Leading filled accent/warm dot (read-only indicator, no checkbox).
  2. **`To do`** — tasks with `status == todo`. Leading hollow subtle circle (read-only indicator).
  3. **`Completed today`** — tasks completed on `todayLocalDate`. Leading check icon + subtle muted strikethrough title.
  4. **`Earlier completed`** *(collapsed by default with subtle toggle chevron + count)* — completed tasks grouped reverse-chronologically by `completedLocalDate`.
- **Task management (no status toggles):** Tapping any task opens a minimal **Edit task** bottom sheet to **rename** or **delete** it, plus a quiet hint line: `"To mark In progress or Completed, check in with #task."` (Deleting a task cascades its `check_in_task_updates` without deleting the parent check-in notes.)

---

### 4.5 Review Screen (`"Your day"` / `/review/:date`)

Dual-purpose: shows **today** on the Review tab, and any **past date** when pushed from Day Detail (`/day/:date`) or History (adds a subtle back chevron next to the title when pushed).

- **Header:**
  - Title (sans-serif): `Your day` (for today) or `Day review` + date subtitle (`EEEE, d MMMM yyyy`, e.g. `Tuesday, 29 December 2026`).
- **Empty state:** Muted centered copy (`"No check-ins to review yet today."` / `"No check-ins on this day."`).
- **Continuous Horizontal Mood-Gradient Timeline:**
  - Spans `startHour` (`first.hour`) to `endHour` (`max(first.hour + 1, last.hour + 1)` — so entries within `21:xx` display `21:00`–`22:00`, and entries from `09:15` to `17:40` display `09:00`–`18:00`).
  - Displays start hour label on left (and end hour label on right when span > 1 hour).
  - Vertical tick marks along the axis: **quarter-hour ticks** when span ≤ 2 hours; **hourly ticks** when span > 2 hours.
  - Check-in dots plot chronologically left-to-right at `x = (minutesSinceStartHour) / totalMinutesInSpan` (hollow ring for first-of-day dot, filled dots after; color = mood color or `palette.accent`).
  - Axis segment between the first and last dot renders the **smooth chronological linear mood gradient** (trailing/leading ends use `palette.divider`).
- **Mood Distribution Bar:**
  - Full-width stadium bar (`12–14 dp` tall) using the **soft-blended proportional linear gradient** across mood-tagged check-ins only (empty track if 0 tagged).
- **Mood Breakdown List:**
  - One row per present mood: colored mood face icon + label (`textPrimary`) + right-aligned tabular percentage (`textSecondary`). Percentages sum cleanly to `100%` across mood-tagged check-ins.
- **Footer summary:** `{n} check-in` / `{n} check-ins` (`textSecondary`).

---

### 4.6 History Screen (Story-Style Circular Calendar) & Day Detail (`/day/:date`)

Replaces the long scrolling archive with a calm, Instagram-story-archive-inspired **monthly circular calendar grid** styled strictly in Injo's palette and typography.

#### Calendar View (`History` Tab)
- **Header:** Sans-serif title `History`.
- **Empty state (0 check-ins in database):** Vertically centered `No earlier check-ins yet.` (`textSecondary`).
- **Month `PageView`:**
  - Spans chronologically from the **earliest check-in month** up to the **current month** (initial page = current month, rightmost dot!).
  - Centered month heading (`MMMM yyyy`, e.g. `September 2026`, `Inter` medium `18 sp`, `textPrimary`).
  - 7-column weekday row (`Sun` `Mon` `Tue` `Wed` `Thu` `Fri` `Sat` in `textSecondary`, `12.5 sp`, tabular alignment).
  - 7-column grid of circular day cells (`~42–46 dp` circles with even spacing):
    - **Photo day** *(at least 1 check-in with `imagePath != null`)*: Circular cropped thumbnail of the chronologically **first image of that day** (`cacheWidth: 160`) wrapped in a thin `2 px` ring colored with the day's **dominant mood** (tie-broken by latest check-in; falls back to `palette.accent` if untagged). Tappable → opens `/day/:localDate`.
    - **Text-only check-in day** *(check-ins exist, no image)*: Circular `palette.surfaceElevated` fill with a `1.8 px` ring colored with the day's dominant mood (or `palette.accent`) and crisp day number (`textPrimary`, tabular). Tappable → opens `/day/:localDate`.
    - **Empty day** *(no check-ins)*: Faint uncircled day number (`textSecondary` at ~35% opacity). Non-tappable.
    - **Today highlight:** Subtle `palette.textPrimary` outer accent/bold number when no check-ins yet, so orientation is effortless.
  - **Bottom pagination indicator:** Horizontal row of `6–7 dp` circles matching onboarding dots (active month filled `textPrimary`, inactive muted `borderControl`). When month count exceeds `12`, show a compact text pill (e.g. `3 / 14`) instead of overflowing dots.

#### Day Detail Screen (`/day/:date`)
- Pushed full-screen route when tapping any active day circle on the History calendar.
- **Header:** Back chevron + formatted date (`EEEE, d MMMM yyyy`) + subtle **`Review`** text/icon button pushing `/review/:date`.
- **Body:** Reverse-chronological vertical mood-gradient thread reusing `TimelineEntryTile` (complete with hollow first-of-day ring, task status pills, and right-side circular photo punches!).
  - Tap circular punch → full-screen **Image Viewer**.
  - Tap entry → **Check-in Composer (Edit mode)**.

---

### 4.7 Settings Screen

Scrollable `ListView` with sans-serif title `Settings` and four hairline-divided sections:

1. **`Appearance`**
   - **`Light or dark`:** Segmented control (`System` | `Light` | `Dark`). Active button uses `surfaceElevated`; inactive uses transparent fill + `1 px` `divider` border.
   - **`Theme`:** Horizontally scrollable row of 11 circular swatches:
     - 10 curated presets (`Paper`, `Sage`, `Dusk`, `Ocean`, `Clove`, `Clay`, `Moss`, `Amber`, `Slate`, `Rose`) — each shows `Aa` inside its surface color + accent dot in bottom-right corner.
     - 11th swatch: `Custom` — opens the Custom Color Scheme bottom sheet (with inline `Edit colors` button displayed beneath the row while active).
2. **`Reminders`**
   - **`Your day`:** Tappable `09:00` — `to` — `18:00` window pickers (OS 12h/24h formatted). Prevents `end <= start` with subtle validation message.
   - **`Start of day`** toggle — `A kick-off when your day begins, unless you’ve already checked in.`
   - **`End of day`** toggle — `A look back at what you did when your day ends.`
   - **`Remind me to check in`** toggle — `A gentle reminder when it’s been a while since your last check-in.`
     - When toggled **ON**, smoothly expands an inline row of 4 interval chips: `60 min` | `90 min` *(default)* | `120 min` | `180 min`.
   - Uses custom outlined pill switch (`InjoSwitch`). Enabling any reminder requests `POST_NOTIFICATIONS` if not yet granted (offers app-settings link if permanently denied).
3. **`Your data`**
   - **`Export journal`** — `Save all your check-ins as a Markdown file, readable in any notes app.`
     - Writes `injo-journal-YYYY-MM-DD.md` to temp cache and opens the Android share/save sheet (`share_plus`). Shows SnackBar if there are no check-ins yet.
   - **`Import journal`** — `Restore check-ins from a Markdown file exported by Injo.`
     - Uses native Android `ACTION_OPEN_DOCUMENT` (`MethodChannel('com.injo.app/file_picker')`). Supports 12h/24h timestamps, mood tags, multi-line notes, and automatic duplicate skipping.
4. **`About`** *(static, offline-first)*
   - **Ronit Kumar** (`@1hp-Ronit · Pune, Maharashtra`), bio, external **GitHub** & **Source code** links (`url_launcher` with clipboard fallback), and version footer (`Injo · Offline-first`).

---

## 5. Data Model, Reminders & Export

### 5.1 Local Storage

#### Drift SQLite Schema (`schemaVersion = 2`)

**Table: `check_ins`**
| Column | Type | Notes |
| --- | --- | --- |
| `id` | `TEXT` (UUID v4, PK) | Primary key |
| `content` | `TEXT` | Trimmed note text (may be empty only when ≥ 1 task update is linked) |
| `mood` | `INTEGER` (nullable) | `1..5` (`1=Awful` .. `5=Great`) |
| `created_at` | `INTEGER` (UTC epoch ms) | Exact timestamp |
| `local_date` | `TEXT` (`YYYY-MM-DD`, indexed) | Local calendar date for drift-free grouping |
| `updated_at` | `INTEGER` (nullable) | Updated on edit |
| `image_path` | `TEXT` (nullable, added in v2) | Local path under `<filesDir>/checkin_images/<uuid>.jpg` |

**Table: `tasks` *(added in v2)***
| Column | Type | Notes |
| --- | --- | --- |
| `id` | `TEXT` (UUID v4, PK) | Primary key |
| `title` | `TEXT` | Trimmed non-empty task title |
| `status` | `TEXT` | `'todo'` \| `'inProgress'` \| `'completed'` (derived from check-in updates) |
| `created_at` | `INTEGER` (UTC epoch ms) | Creation timestamp |
| `completed_at` | `INTEGER` (nullable UTC epoch ms) | Set when latest status is `'completed'` |
| `completed_local_date` | `TEXT` (nullable `YYYY-MM-DD`, indexed) | Local date completed (for `Completed today` / `Earlier completed`) |
| `updated_at` | `INTEGER` (nullable) | Updated on rename or status change |

**Table: `check_in_task_updates` *(added in v2)***
| Column | Type | Notes |
| --- | --- | --- |
| `id` | `TEXT` (UUID v4, PK) | Primary key |
| `check_in_id` | `TEXT` (FK → `check_ins.id`, `ON DELETE CASCADE`, indexed) | Owning check-in |
| `task_id` | `TEXT` (FK → `tasks.id`, `ON DELETE CASCADE`, indexed) | Affected task |
| `new_status` | `TEXT` | `'inProgress'` \| `'completed'` |
| `created_at` | `INTEGER` (UTC epoch ms) | Matches owning check-in timestamp for canonical ordering |

**Migration (`v1 → v2`) & Upgrade Safety Guarantees:**
- Keep the exact same Android `applicationId` (`com.injo.app`), signing keystore, and Drift database name (`'injo'`) so updating from `v1.0.0` never wipes app data.
- Wrap `onUpgrade` in a SQLite transaction: **never** drop, truncate, or recreate `check_ins`.
  - `await m.addColumn(checkIns, checkIns.imagePath)` — existing rows automatically get `image_path = NULL` (no photo required).
  - `await m.createTable(tasks)` and `await m.createTable(checkInTaskUpdates)` (+ indexes) — empty initially; existing check-ins have zero linked task updates and continue rendering normally on `Today`, `Review`, and `History`.
- Enable SQLite foreign keys (`PRAGMA foreign_keys = ON`) in `MigrationStrategy.beforeOpen`.
- Verify with an automated migration test that builds a raw `v1` SQLite database containing check-ins (no `image_path` column, no task tables), upgrades via `AppDatabase` (`schemaVersion = 2`), and asserts every row survives intact with `imagePath == null` and empty `taskUpdates`.

**Task Status Consistency Rule:**
- Whenever a check-in's task updates are added, edited, or deleted (including check-in deletion), recompute each affected task's `status`, `completedAt`, and `completedLocalDate` from the **latest remaining row** in `check_in_task_updates` ordered by `created_at DESC, id DESC`. If none remain, reset to `status = 'todo'`, `completedAt = null`, `completedLocalDate = null`.

#### Native Android Media Storage (`MethodChannel('com.injo.app/media_picker')`)
- Methods: `pickImageFromGallery()` and `captureImageFromCamera()` (both return compressed absolute local file path under `<filesDir>/checkin_images/<uuid>.jpg`, or `null` if cancelled).
- Uses Android's `ACTION_PICK` / `ACTION_OPEN_DOCUMENT` for gallery and `MediaStore.ACTION_IMAGE_CAPTURE` with `FileProvider` (`${applicationId}.fileprovider`) for camera — **zero new Flutter packages** and no `CAMERA` permission required.
- Downsamples to max `1600 px`, corrects EXIF orientation (`android.media.ExifInterface`), compresses JPEG at quality `85`.
- Orphaned `.jpg` files are deleted whenever an image is replaced, removed, or its check-in is deleted.

#### `shared_preferences` Keys
| Key | Type | Default |
| --- | --- | --- |
| `onboardingComplete` | `bool` | `false` |
| `themeMode` | `String` (`system` \| `light` \| `dark`) | `system` |
| `themePreset` | `String` (`paper` .. `rose` \| `custom`) | `paper` |
| `customDarkBg` / `customDarkAccent` | `int` (ARGB) | Paper dark defaults |
| `customLightBg` / `customLightAccent` | `int` (ARGB) | Paper light defaults |
| `customDarkEdited` / `customLightEdited` | `bool` | `false` (tracks auto-derivation) |
| `dayStartMinutes` | `int` | `540` (`09:00`) |
| `dayEndMinutes` | `int` | `1080` (`18:00`) |
| `startOfDayReminderEnabled` | `bool` | `false` |
| `endOfDayReminderEnabled` | `bool` | `false` |
| `intervalReminderEnabled` | `bool` | `false` |
| `intervalReminderMinutes` | `int` | `90` |

### 5.2 Notification Scheduling Rules (Android)
- Uses `flutter_local_notifications` + `timezone` + `flutter_timezone`.
- **Start of day:** Daily at `dayStartMinutes`; skipped for today if any check-in already exists on today's `localDate` before `dayStartMinutes`. Tapping opens **Check-in Composer**.
- **End of day:** Daily at `dayEndMinutes`. Tapping opens **Review** tab.
- **Interval check-in reminder:** Scheduled as a one-shot notification at `now + intervalReminderMinutes` whenever a check-in is saved/edited or the setting changes — only if target time falls within `[dayStartMinutes, dayEndMinutes]`. Tapping opens **Check-in Composer**.
- Handle Android 12+ exact-alarm fallback cleanly (use `inexactAllowWhileIdle` so no special `SCHEDULE_EXACT_ALARM` Play Store permission is required!).

### 5.3 Markdown Export & Import Format (v1 + v2 Compatible)
```markdown
# Injo Journal

## Tuesday, 29 December 2026

- **21:37** — Heyy
- **21:37** *(Great)* — Hello
  - *Task:* Finish outline *(Completed)*
  - *Image:* `2b4f8c10.jpg`
```
Dates ordered reverse-chronologically; entries within a day ordered reverse-chronologically to match the app thread.
- `MarkdownImportService` remains fully backward-compatible with v1 `.md` exports and cleanly recognizes/skips `- *Task:*` and `- *Image:*` metadata lines so imported note bodies stay clean. (Task status lines are also ignored safely when no matching task exists.)

---

## 6. Architecture, Stack & Local Environment

### 6.1 Verified Local Environment (Arch Linux)
- **Flutter SDK:** `Flutter 3.47.6` (stable), `Dart 3.13.5`, `DevTools 2.60.0` at `/mnt/storage/development/flutter/bin/flutter` *(not currently on `PATH` — call directly or export in build commands)*.
- **Android SDK:** `/mnt/storage/Android/Sdk`
  - `platforms`: `android-34`, `android-35`, `android-36`
  - `build-tools`: `28.0.3`, `34.0.0`, `35.0.0`
  - `cmdline-tools`, `platform-tools`, and `licenses` present.

### 6.2 Dependencies
- `flutter_riverpod` — state management & reactive DB streams
- `drift` + `drift_flutter` (+ `drift_dev` / `build_runner`) — type-safe SQLite
- `shared_preferences` — settings persistence
- `go_router` — declarative routing & `StatefulShellRoute.indexedStack`
- `intl` — date/time formatting
- `uuid` — IDs
- `flutter_local_notifications` (`^22.3.3`) + `timezone` + `flutter_timezone` — local reminders
- `path_provider` + `share_plus` — Markdown export & Android share sheet
- `flutter_colorpicker` — Custom color scheme wheel + hex input
- `url_launcher` (`^6.3.3`) — external links in `Settings → About`
- Bundled font files: `Newsreader` + `Inter` in `assets/fonts/`
- Bundled mascot assets: `assets/images/injo_mascot_dark.png`, `assets/images/injo_mascot_light.png`
- Native Android `MethodChannel`s (zero extra packages): `com.injo.app/file_picker` (Markdown import) and `com.injo.app/media_picker` (gallery + camera photo attachment)

### 6.3 Feature-First Folder Layout
```text
lib/
├── main.dart
├── app.dart
├── core/
│   ├── theme/
│   │   ├── injo_palette.dart           # ThemeExtension + auto-derivation & contrast guard
│   │   ├── theme_presets.dart          # 10 curated Light/Dark palettes
│   │   ├── custom_theme_builder.dart   # Accent+bg -> safe InjoPalette
│   │   └── app_typography.dart         # Newsreader + Inter TextTheme
│   ├── utils/
│   │   ├── mood_gradient.dart          # Shared vertical/horizontal/bar gradient helpers
│   │   └── time_format.dart            # OS 12h/24h formatter helpers
│   ├── widgets/
│   │   ├── injo_switch.dart
│   │   ├── pill_button.dart
│   │   ├── mood_icon.dart
│   │   └── timeline_entry_tile.dart
│   └── router/
│       └── app_router.dart
├── data/
│   ├── db/
│   │   ├── app_database.dart           # Schema v2 (check_ins, tasks, check_in_task_updates)
│   │   ├── check_in_dao.dart
│   │   └── task_dao.dart
│   ├── models/
│   │   ├── mood.dart
│   │   ├── task.dart
│   │   └── app_settings.dart
│   ├── repositories/
│   │   ├── check_in_repository.dart
│   │   ├── task_repository.dart
│   │   └── settings_repository.dart
│   └── services/
│       ├── notification_service.dart
│       ├── markdown_export_service.dart
│       ├── markdown_import_service.dart
│       └── image_attachment_service.dart
└── features/
    ├── onboarding/
    ├── today/
    ├── todos/
    │   ├── todos_screen.dart
    │   └── widgets/
    │       └── task_editor_sheet.dart
    ├── checkin/
    │   ├── checkin_screen.dart
    │   └── widgets/
    │       ├── image_viewer_screen.dart
    │       └── task_picker_panel.dart
    ├── review/
    ├── history/
    │   ├── history_screen.dart         # Story-archive circular calendar grid
    │   ├── day_detail_screen.dart      # /day/:date thread + Review shortcut
    │   └── widgets/
    │       └── calendar_month_page.dart
    └── settings/
        └── widgets/
            ├── mode_segmented_control.dart
            ├── theme_swatch_picker.dart
            └── custom_theme_sheet.dart
```

### 6.4 Edge Cases & Accessibility
- **Midnight rollover:** Observe `WidgetsBindingObserver` (`resumed`) and schedule a midnight timer so Today, Review, and History refresh automatically.
- **Same-minute check-ins:** Preserve deterministic ordering using `createdAt` (then `id`); handle identical x-positions in Review timeline gradients safely (no duplicate zero-width stop crashes).
- **Large font scale & semantics:** Full `Semantics` labels on mood icons, switches, nav tabs, edit/delete actions, and gradient bar summary (`"Mood summary: 100% Great across 1 tagged check-in"`).
- **Clean keyboard insets:** Composer scrolls gracefully on smaller Android viewports so prompt, input, mood icons, and `Done`/`Save` button remain accessible.

---

## 7. Implementation Milestones

1. **Phase 1 — Scaffold, Fonts & Theme Engine**  
   Create Android-only Flutter project (`com.injo.app`), bundle `Newsreader` + `Inter`, implement all 10 Light/Dark `ThemePreset`s, `custom_theme_builder` with contrast guard, `go_router` 4-tab shell, and core reusable widgets (`InjoSwitch`, `MoodIcon`, `PillButton`, `mood_gradient.dart`).
2. **Phase 2 — Data Layer, Onboarding & Core Check-in Loop**  
   Wire Drift SQLite (`check_ins`), `SettingsRepository`, 3-page Onboarding (with custom painters), `Today` empty/populated mood-gradient thread, and `CheckInScreen` supporting both Create and Edit/Delete (with tappable time picker).
3. **Phase 3 — Review & History**  
   Build `ReviewScreen` (continuous multi-hour gradient axis, soft-blended proportional mood bar, percentage breakdown over tagged entries, day-review route mode) and `HistoryScreen` (empty + grouped inline threads with tap-header-to-review).
4. **Phase 4 — Settings, Custom Theme Picker, Reminders & Export**  
   Wire `System`/`Light`/`Dark`, 10+`Custom` swatches + live-preview HSV/hex sheet, `Your day` time pickers, `60/90/120/180 min` reminder interval chips, Android notification scheduling, and Markdown export/share.
5. **Phase 5 — Tests & Visual Verification *(Complete in v1.0.0)***  
   Unit tests (gradient stop builder, mood percentages, WCAG contrast derivation, midnight rollover, Markdown export/import, reminder windows), widget tests (onboarding, empty/populated states, edit/delete, custom theme sheet), release APK + GitHub Release `v1.0.0`.
6. **Phase 6 — v1.1 Features (Branch: `feat/v1.1-photos-calendar-todos`)**  
   Drift schema v2 migration (`image_path`, `tasks`, `check_in_task_updates`), native Android Gallery+Camera `MethodChannel` + `FileProvider`, circular photo punch & full-screen viewer, `Todos` tab + 5-tab shell, `#task` composer picker & timeline status pills, story-style circular `History` calendar + `/day/:date` Day Detail route, Markdown v2 export/import compatibility, device QA, and merge to `main` once approved.
