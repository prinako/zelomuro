<!-- Note: Exported from Google Stitch project 13215457562896242928 ("On-Device Android Privacy Guardian"). Original title "Aegis On-Device" is renamed to "Zelomuro" across the implementation. -->

---
name: "Aegis On-Device"
description: "Material Design 3 privacy, network firewall, and on-device security design system for Android and Flutter."
---

## Overview

Aegis On-Device is a calm, transparent Android privacy and network-security companion that operates 100% locally without cloud accounts, remote servers, or telemetry. The visual language pairs Material Design 3 structural clarity with a deep navy-slate dark surface system (`#0B1120` / `#151E30`) and crisp daylight mode (`#F8FAFC` / `#FFFFFF`) so security telemetry feels trustworthy, sober, and immediately scannable—never alarmist or theatrical.

- **Audience:** Privacy-conscious Android users, journalists, and mobile professionals who want verifiable, plain-language visibility into on-device app behavior and network connections.
- **Style:** Minimalist, Material Design 3, rounded tonal cards with subtle 1px borders, outline iconography, tabular numeric metrics, and zero neon or hacker clichés.
- **Flutter Readiness:** Built on a strict 4px/8px grid, explicit surface-container tiers, and semantic status roles (`protected`, `warning`, `danger`) that map directly to Flutter `ColorScheme` and `ThemeExtension` tokens.

## Colors

Dark mode anchors on deep navy `#0B1120` for the root canvas and `#151E30` for elevated cards, paired with `#F8FAFC` primary text and `#94A3B8` secondary text. Light mode mirrors the same structural hierarchy on `#F8FAFC` and `#FFFFFF`. Semantic hues (`#3B82F6` primary, `#10B981` protected, `#F59E0B` warning, `#EF4444` danger) are reserved strictly for interactive focus, protection state, and risk severity—never decorative fills.

```yaml
colors:
  light:
    background: "#F8FAFC"
    on-background: "#0B1120"
    surface: "#FFFFFF"
    on-surface: "#0B1120"
    surface-container: "#F1F5F9"
    on-surface-container: "#0B1120"
    surface-variant: "#E2E8F0"
    on-surface-variant: "#475569"
    outline: "#CBD5E1"
    outline-variant: "#E2E8F0"
    primary: "#005AC2"
    on-primary: "#FFFFFF"
    primary-container: "#EDF0FF"
    on-primary-container: "#001A42"
    protected: "#006C49"
    on-protected: "#FFFFFF"
    protected-container: "#BEFFDB"
    on-protected-container: "#002113"
    warning: "#855300"
    on-warning: "#FFFFFF"
    warning-container: "#FFEEDE"
    on-warning-container: "#2A1700"
    danger: "#B91A24"
    on-danger: "#FFFFFF"
    danger-container: "#FFEDEB"
    on-danger-container: "#410004"
  dark:
    background: "#0B1120"
    on-background: "#F8FAFC"
    surface: "#151E30"
    on-surface: "#F8FAFC"
    surface-container: "#1C273D"
    on-surface-container: "#F8FAFC"
    surface-variant: "#1E293B"
    on-surface-variant: "#94A3B8"
    outline: "#334155"
    outline-variant: "#1E293B"
    primary: "#3B82F6"
    on-primary: "#0B1120"
    primary-container: "#002E6A"
    on-primary-container: "#D8E2FF"
    protected: "#10B981"
    on-protected: "#002113"
    protected-container: "#003824"
    on-protected-container: "#6FFBBE"
    warning: "#F59E0B"
    on-warning: "#2A1700"
    warning-container: "#472A00"
    on-warning-container: "#FFDDB8"
    danger: "#EF4444"
    on-danger: "#410004"
    danger-container: "#68000A"
    on-danger-container: "#FFDAD7"
```

## Typography

A clean, technical Google Fonts pairing: **Metrophobic** for screen titles and key status headlines, **Geist** for UI labels, body copy, and controls, and **Geist Mono** for package identifiers, IP addresses, ports, domains, and byte counters. All numeric metrics and timestamps use `tabular-nums` so live counters never jitter.

```yaml
typography:
  display-lg:
    fontFamily: "Metrophobic"
    fontSize: 36px
    fontWeight: 400
    lineHeight: 44px
    letterSpacing: -0.25px
  display-lg-mobile:
    fontFamily: "Metrophobic"
    fontSize: 28px
    fontWeight: 400
    lineHeight: 36px
    letterSpacing: -0.25px
  headline-md:
    fontFamily: "Metrophobic"
    fontSize: 22px
    fontWeight: 400
    lineHeight: 28px
    letterSpacing: 0px
  title-lg:
    fontFamily: "Geist"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: 0px
  title-md:
    fontFamily: "Geist"
    fontSize: 15px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0px
  body-md:
    fontFamily: "Geist"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  body-sm:
    fontFamily: "Geist"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0.1px
  label-lg:
    fontFamily: "Geist"
    fontSize: 14px
    fontWeight: 500
    lineHeight: 20px
    letterSpacing: 0.1px
  label-sm:
    fontFamily: "Geist"
    fontSize: 12px
    fontWeight: 500
    lineHeight: 16px
    letterSpacing: 0.3px
  mono-sm:
    fontFamily: "Geist Mono"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0px
```

## Layout & Spacing

Mobile-first Android layout (`390px` viewport) built on a 4-column fluid grid with `16px` horizontal page padding and `12px`–`16px` vertical section rhythm on a strict `4px` base unit. Bottom navigation bar is pinned at `72px` height (with safe-area bottom padding) and hosts five top-level destinations: **Dashboard**, **Apps**, **Firewall**, **Activity**, and **Settings**.

```yaml
spacing:
  unit-xs: 4px
  unit-sm: 8px
  unit-md: 12px
  unit-lg: 16px
  unit-xl: 24px
  section-gap: 20px
  page-margin: 16px
```

## Elevation & Depth

Hierarchy relies on tonal surface stepping (`background` -> `surface` -> `surface-container`) paired with crisp `1px` `outline-variant` or `outline` borders rather than heavy drop shadows. Interactive cards use subtle border contrast on hover/press; bottom navigation and modal sheets use tonal elevation with a top `1px` hairline border.

## Shapes

Material Design 3 rounded geometry: `16px` (`lg`) for primary cards and charts, `12px` (`md`) for nested list rows and interactive tiles, `8px` (`DEFAULT`) for compact badges and inputs, and `full` (`9999px`) for status pills, switches, and primary action buttons.

```yaml
rounded:
  sm: 6px
  DEFAULT: 8px
  md: 12px
  lg: 16px
  xl: 24px
  full: 9999px
```

## Motion & Micro-interaction

Transitions are crisp, predictable, and respect `prefers-reduced-motion`. Protection state toggles and tab switches land in `150ms` using `ease-out`; bottom sheets and detail drawers enter in `240ms` with Material 3 emphasized deceleration. No decorative looping animations; live network indicators update calmly on data ticks.

```yaml
motion:
  state-change:
    duration: 150ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 240ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 160ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone:** Calm, factual, and non-alarmist. Distinguish **observed activity** (e.g., "Contacted 4 tracking domains in the last 24h") from **inferred risk** (e.g., "Unusual background upload volume") and **unavailable data** (e.g., "System-protected app — traffic inspection unavailable"). Never claim guaranteed spyware detection.
- **Capitalisation:** Sentence case across headings, buttons, and list items; uppercase `label-sm` only for micro-metadata tags where needed.
- **Action Labels:** Specific verb-noun phrases (`Pause Protection`, `Review Permissions`, `Open Android Settings`, `Block Domain`), never `OK` or `Submit`.
- **Localization:** All strings designed for concise English (`en`) and Brazilian Portuguese (`pt-BR`) parity without clipping or overflow.

## Flutter & Material Design 3 Implementation (Google Antigravity)

This section maps the Aegis On-Device design system directly to Flutter (`ThemeData(useMaterial3: true)`) and Google Antigravity implementation:

### 1. Theme & ColorScheme Mapping
- **Dark Mode (`ThemeData.dark()`):** Map `scaffoldBackgroundColor` to `dark.background` (`#0B1120`), `colorScheme.surface` to `dark.surface` (`#151E30`), `colorScheme.surfaceContainer` to `dark.surface-container` (`#1C273D`), `colorScheme.primary` to `dark.primary` (`#3B82F6`), and `colorScheme.error` to `dark.danger` (`#EF4444`).
- **Custom Status Extension (`AegisStatusColors`):** Register `protected` (`#10B981` / `#006C49`), `warning` (`#F59E0B` / `#855300`), and their `*-container` / `on-*-container` pairs via `ThemeExtension<AegisStatusColors>` so status badges and shields adapt automatically between light and dark themes.
- **Outline Borders:** Use `BorderSide(color: outlineVariant, width: 1)` on `CardTheme` and `NavigationBar` instead of heavy elevation shadows (`elevation: 0`).

### 2. Navigation Components
- **Bottom Navigation (`NavigationBar`):** Pinned 5-destination Material 3 bar (`height: 72`, `labelBehavior: alwaysShow`) with outline icons (`Icons.*_outlined`) for inactive tabs and filled icons (`FILL: 1`) inside a `primary-container` pill indicator for the active tab:
  1. **Dashboard** (`Início`) — `shield`
  2. **Apps** (`Apps`) — `apps`
  3. **Firewall** (`Firewall`) — `security`
  4. **Activity** (`Atividade`) — `monitoring`
  5. **Settings** (`Ajustes`) — `settings`
- **Top App Bar (`SliverAppBar` / `AppBar`):** Houses brand mark, `100% On-Device · No Cloud` subtitle, and compact utility actions (theme toggle, language switcher). Detail views replace this with a contextual back arrow, title, and at most one contextual action (e.g., `Open Android Settings`).

### 3. Security Status Indicators
Never rely on color alone—pair every status pill with an icon or explicit label:
- **Protected (`protected-container`):** Local VPN active and filtering.
- **Observed (`primary-container`):** Factually recorded domain connection or tracker request.
- **Inferred Risk (`warning-container`):** Heuristic anomaly (e.g., background upload burst while screen is off). Never claim guaranteed spyware detection.
- **Blocked (`danger-container`):** Outbound request dropped by local firewall or blocklist rule.
- **OS Limit / Unavailable (`surface-container`):** System-protected package or Android permission where actual hardware use (e.g., microphone/camera) is not observable by third-party apps.

### 4. Network Charts
- **Series Palette:** Download uses `primary` (`#3B82F6` dark / `#005AC2` light); Upload uses `protected` (`#10B981` dark / `#006C49` light); Blocked spikes use `warning` (`#F59E0B` dark / `#855300` light).
- **Interaction:** Timeframe selector pills (`1H`, `6H`, `24H`) and tap/drag-to-inspect data points updating a `mono-sm` `tabular-nums` readout above or below the canvas.

### 5. Dialogs, Bottom Sheets & System States
- **Confirmation Dialogs (`AlertDialog`):** `rounded-xl` (`24px`), `1px` `outline` border, used for pausing local VPN or resetting custom firewall rules.
- **Modal Bottom Sheets (`showModalBottomSheet`):** Top `rounded-t-xl` (`24px`), centered `40×4px` drag handle, used for quick per-app Wi-Fi/mobile data toggles and Android Settings deep-links.
- **Loading, Empty & Error States:** Determinate/indeterminate `LinearProgressIndicator` and `CircularProgressIndicator` in `primary`; empty states with centered outline icon + plain-language local-only explanation; permission-denied states with a primary pill CTA (`Open Android Settings` / `Abrir Ajustes do Android`).

### 6. Localization (EN / PT-BR)
| Key | English (`en`) | Brazilian Portuguese (`pt-BR`) |
| :--- | :--- | :--- |
| `onDeviceBadge` | 100% On-Device · No Cloud | 100% Local · Sem Nuvem |
| `statusActive` | Local VPN Active | VPN Local Ativa |
| `pauseBtn` | Pause Protection | Pausar Proteção |
| `enableBtn` | Enable Protection | Ativar Proteção |
| `observed` | Observed | Observado |
| `inferredRisk` | Inferred risk | Risco inferido |
| `osLimit` | OS Limit | Limite do SO |
| `openSettings` | Open Android Settings | Abrir Ajustes do Android |

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Badge** → `@components/badge.html` — `badge-numeric`, `badge-status`, `badge-warning`, `badge-error`, `badge-dot`
- **Button** → `@components/button.html` — `button-primary`, `button-secondary`, `button-primary-disabled`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Loading** → `@components/loading.html` — `loading-linear`, `loading-linear-2`, `loading-circular`, `loading-circular-2`
- **Modal** → `@components/modal.html` — `modal-standard`, `modal-alert`, `modal-drawer`
- **Navigation** → `@components/navigation.html` — `navigation-default`
- **Toggle** → `@components/toggle.html` — `toggle-standard`, `toggle-standard-off`, `toggle-label`, `toggle-description`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
