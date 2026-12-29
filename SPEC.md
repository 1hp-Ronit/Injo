# Injo — Flutter App Specification

> **Status:** Final v2.0 (all design decisions confirmed; ready for implementation)  
> **Target Platform:** Android only (`com.injo.app`), mobile-first portrait (clean Dart architecture so iOS can be added later)  
> **Reference Viewport:** `1080×2412` px (approx. `412×915` dp logical resolution)  
> **Design References:** [`Design/`](Design/) (10 screenshots)

---

## 1. Product Overview

**Injo** is a minimal, free, offline-first **interstitial journaling** app — **no accounts, no cloud sync, no paywall, and no trial gating**. Between tasks, users pause briefly, tap **Check in**, write a line or two about how the last thing went and what comes next, and optionally pick a mood on a 5-point scale.

Check-ins form a reverse-chronological thread on **Today** connected by a **mood-driven linear gradient**, giving an at-a-glance sense of how mood shifted throughout the day. **Review** plots those transitions horizontally over time with a blended mood bar, **History** archives past days with tap-to-review headers, and **Settings** provides 10 curated Light/Dark themes, a full custom Accent + Background scheme picker, gentle local reminders, and Markdown export.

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
    Onb1 -->|"Skip"| Main["Main Shell (4-Tab Bottom Nav)"]
    Onb2 -->|"Skip"| Main
    Onb3 -->|"Turn on reminders"| Perm["Android Notification Permission"]
    Perm --> Main
    Onb3 -->|"Not now"| Main
    Launch -->|"onboardingComplete == true"| Main

    subgraph Main["Main Shell (Persistent Bottom Navigation)"]
        Today["Today Tab"]
        Review["Review Tab (Today)"]
        History["History Tab"]
        Settings["Settings Tab"]
    end

    Today -->|"+ Check in FAB"| Create["Check-in Composer (Create)"]
    Today -->|"Tap entry"| Edit["Check-in Composer (Edit / Delete)"]
    History -->|"Tap entry"| Edit
    History -->|"Tap date header"| DayReview["Day Review Route (/review/:date)"]
    Settings -->|"Custom swatch"| CustomTheme["Custom Color Scheme Sheet"]
    Settings -->|"09:00 / 18:00"| TimePicker["Time Picker Dialog"]
    Settings -->|"Export journal"| Export["Android Share / Save Sheet (.md)"]
```

### Persistent Bottom Navigation Bar
- **Height:** `64–72 dp` + bottom safe-area inset.
- **Surface:** Matches `palette.background`, separated from content by a `1 px` top hairline divider (`palette.divider`). No Material 3 pill indicator behind active icons.
- **Items (4):**
  1. **Today** — Sun / rays outline icon
  2. **Review** — Sunrise / half-sun above horizon outline icon
  3. **History** — Calendar outline icon
  4. **Settings** — Horizontal sliders / tune outline icon
- **States:** Active icon & label in `palette.textPrimary`; inactive in `palette.textSecondary`.
- **State preservation:** Uses `StatefulShellRoute.indexedStack` so scroll position persists across tab switches.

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
   - Body: `Interstitial journaling is a short note in the gaps of your day: how the last thing went, and what comes next. A few seconds that help you switch on purpose.`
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
- **Floating primary CTA:** Centered stadium pill (`palette.surfaceElevated`) above the bottom nav bar (`~24 dp` bottom gap), `+ Check in`.
- **Empty state (0 check-ins today):** Vertically centered muted copy:  
  `No check-ins yet today. Pause, and note how you start.`
- **Populated state (≥ 1 check-in today):**
  - Header `Today` (`textSecondary`) above a `1 px` `divider` hairline.
  - Vertically centered when few items fit without scrolling; top-aligned scrollable `ListView` when content exceeds available height.
  - Reverse-chronological rows (`TimelineEntryTile`):
    - Left rail (`~18 dp`): **hollow ring** for chronologically **first check-in of the day** (bottom row), **filled dots** for all subsequent entries. Node color = mood color if tagged, else `palette.accent`.
    - Vertical **linear gradient connector** (`1.5 px`) blending smoothly between adjacent node colors and terminating cleanly at the hollow ring's outer edge.
    - Timestamp (`textSecondary`, tabular, OS 12h/24h format) above note text (`textPrimary`).
    - **Tap any row** → opens Check-in Composer in **Edit mode**.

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
- **Optional mood selector:** Label `How do you feel?` + 5 evenly spaced outlined face icons (`48×48 dp` min touch targets). Single-select toggle (tap selected icon again to clear mood). Selected icon tints with its mood color.
- **Submit button:** Centered pill button `Done` above the keyboard. Disabled (`surfaceButtonDisabled` / `textDisabled`) while trimmed text is empty; enabled otherwise.
- **On submit:** Inserts `CheckIn`, reschedules interval reminder (and skips today's start-of-day reminder if still pending), pops back.

#### Edit Mode (tapping any check-in on Today or History)
- Pre-populates `content`, `mood`, and `createdAt`.
- **Top-left timestamp is a tappable pill/chip** opening `showTimePicker` to adjust the time of day (keeping the same `localDate`).
- **Top-right:** Subtle trash/delete icon (opens compact confirmation dialog: `"Delete this check-in?"` → `Cancel` / `Delete`).
- **Header prompt:** Subtle serif `"Edit check-in"` (`textPrimary`).
- **Primary button:** `Save` (disabled if trimmed text is empty).
- **On save/delete:** Updates Drift DB (Today, Review, History update reactively) and reschedules reminders if the modified/deleted entry belongs to today.

---

### 4.4 Review Screen (`"Your day"` / `/review/:date`)

Dual-purpose: shows **today** on the Review tab, and any **past date** when pushed from a History date header (adds a subtle back chevron next to the title when pushed).

- **Header:**
  - Title (sans-serif): `Your day` (for today) or short weekday/label + date subtitle (`EEEE, d MMMM yyyy`, e.g. `Tuesday, 29 December 2026`).
- **Empty state:** Muted centered copy (e.g., `"No check-ins to review yet today."`).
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

### 4.5 History Screen
- **Header:** Title (sans-serif): `History`. No search bar in v1.
- **Empty state:** Vertically centered `No earlier check-ins yet.` (`textSecondary`).
- **Populated state:**
  - Lazy `ListView` of past calendar dates (`localDate < today`), newest date first.
  - Each date group renders:
    - **Tappable date header** (`EEEE, d MMMM yyyy`, subtle entry count + chevron `›`) above a `1 px` `divider` hairline. Tapping pushes **Day Review** (`/review/:localDate`).
    - Reverse-chronological `TimelineEntryTile` list reusing the hollow first-of-day node and mood-gradient vertical connectors. Tapping any entry opens **Edit mode**.

---

### 4.6 Settings Screen

Scrollable `ListView` with sans-serif title `Settings` and three hairline-divided sections:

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

---

## 5. Data Model, Reminders & Export

### 5.1 Local Storage

#### Drift SQLite Table: `check_ins`
| Column | Type | Notes |
| --- | --- | --- |
| `id` | `TEXT` (UUID v4, PK) | Primary key |
| `content` | `TEXT` | Trimmed non-empty note text |
| `mood` | `INTEGER` (nullable) | `1..5` (`1=Awful` .. `5=Great`) |
| `created_at` | `INTEGER` (UTC epoch ms) | Exact timestamp |
| `local_date` | `TEXT` (`YYYY-MM-DD`, indexed) | Local calendar date for drift-free grouping |
| `updated_at` | `INTEGER` (nullable) | Updated on edit |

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

### 5.3 Markdown Export Format
```markdown
# Injo Journal

## Tuesday, 29 December 2026

- **21:37** — Heyy
- **21:37** *(Great)* — Hello
```
Dates ordered reverse-chronologically; entries within a day ordered reverse-chronologically to match the app thread.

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
- `flutter_local_notifications` + `timezone` + `flutter_timezone` — local reminders
- `path_provider` + `share_plus` — Markdown export & Android share sheet
- `flutter_colorpicker` (or lightweight custom HSV wheel painter) — Custom color scheme wheel + hex input
- Bundled font files: `Newsreader` + `Inter` in `assets/fonts/`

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
│   │   ├── app_database.dart
│   │   └── check_in_dao.dart
│   ├── models/
│   │   ├── mood.dart
│   │   └── app_settings.dart
│   ├── repositories/
│   │   ├── check_in_repository.dart
│   │   └── settings_repository.dart
│   └── services/
│       ├── notification_service.dart
│       └── markdown_export_service.dart
└── features/
    ├── onboarding/
    ├── today/
    ├── checkin/
    ├── review/
    ├── history/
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
5. **Phase 5 — Tests & Visual Verification**  
   Unit tests (gradient stop builder, mood percentages, WCAG contrast derivation, midnight rollover, Markdown export, reminder windows), widget tests (onboarding, empty/populated states, edit/delete, custom theme sheet), and `flutter analyze` + Android debug APK build verification against [`Design/`](Design/).
