# Design Implementation Notes (Stitch → Flutter)

Source: Google Stitch project `13215457562896242928` (*On-Device Android Privacy Guardian*). Archived design system: [`docs/design/DESIGN.md`](design/DESIGN.md).

Original design system name **"Aegis On-Device"** has been renamed to **Zelomuro** across all screens, labels, and code.

## Tokens & Typography

- **Colors (`lib/core/theme/tokens.dart`, `status_colors.dart`)**: Exact light/dark hex palette from `DESIGN.md`. Dark background `#0B1120`, surface `#151E30`, primary `#3B82F6`, protected `#10B981`. Light background `#F8FAFC`, surface `#FFFFFF`, primary `#005AC2`, protected `#006C49` (for WCAG AA contrast).
- **Spacing / Radii / Motion (`lib/core/theme/dimens.dart`)**: 4px base unit (`4/8/12/16/24`), radii (`6/8/12/16/24/9999`), durations (`150ms` state, `240ms` enter, `160ms` exit).
- **Typography (`lib/core/theme/typography.dart`)**: Bundled `Metrophobic` (display/headline), `Geist` variable (UI/body/label), `GeistMono` variable (package IDs, domains, versions). Variable font weights applied via `FontVariation.weight(...)`; numeric values use `FontFeature.tabularFigures()`.

## Component Mapping

| Stitch Component | Flutter Widget | Notes |
| :--- | :--- | :--- |
| `navigation-default` | `HomeShell` (`NavigationBar`) | 72px height, `alwaysShow` labels, outlined/filled icon pairs (`shield`, `apps`, `security`, `insights`, `settings`). |
| `card-elevated` / `card-action` / `card-interactive` | `ZeloCard` | Flat Material 3 (`elevation: 0`), 1px `outlineVariant` (or `outline` for action) border, `16px` radius. |
| `badge-numeric` | `CountBadge` | Tabular figures pill counter. |
| `badge-status` / `badge-warning` / `badge-error` | `StatusPill` | Always pairs **icon + text + color** (never color alone). Variants: neutral, primary, protected, warning, danger, simulated. |
| `button-*` | `FilledButton` / `OutlinedButton` / `TextButton` / `IconButton` | Stadium (pill) shape, minimum 44–48px touch target. |
| `toggle-*` | `ZeloSwitchTile` | Title, subtitle, optional leading icon, M3 `Switch`. |
| `modal-*` | `dialogTheme` / `bottomSheetTheme` | `24px` radius, hairline border, zero tint. |
| `loading-*` | `CircularProgressIndicator` | Used in `AppsScreen` loading state. |
| *(new for honesty)* | `SimulatedBanner` | Clearly flags synthetic prototype content. |
| *(new for honesty)* | `UnavailableFeatureCard` | Neutral card with disabled action button; never uses emerald. |
| *(new for limits)* | `CoverageNotice` | Explains OS package visibility, non-proof of sensor use, firewall limits, Privacy Dashboard steps. |
| *(brand)* | `BrandMark` | `CustomPainter` minimalist shield + staggered brick wall motif matching adaptive icon. |
| *(header)* | `ZeloTopBar` | Brand mark, title, `100% On-Device · No Cloud` subtitle, quick EN/PT and light/dark toggles. |
| *(chart)* | `TrafficBarChart` | Interactive tap-to-inspect bar chart for simulated Dashboard traffic preview. |

## Screens: Stitch vs Derived

| Screen | Origin | Fidelity Notes |
| :--- | :--- | :--- |
| **Dashboard** | Stitch Concept 1 (`DashboardSentinel.html`) | Preserves top bar, hero, 4-metric grid, range-switchable traffic chart, attention cards, and recent events. Hero intentionally replaced with *Protection unavailable* (truthful M1 state); *Monitored apps* shows real inventory count; simulated sections carry `SimulatedBanner`. |
| **Apps & App Detail** | Derived from `DESIGN.md` & component sheets | No Stitch screen existed. Built with `CoverageNotice`, category summary `FilterChip`s, search, system toggle, sort menu, flat `ZeloCard` rows, and detail view with Android Settings deep links. |
| **Firewall** | Derived from `DESIGN.md` & component sheets | No Stitch screen existed. Built with `UnavailableFeatureCard`, disclosure limits notice, `SimulatedBanner`, and disabled Wi-Fi/mobile switches for fictional example apps. |
| **Activity** | Derived from `DESIGN.md` & component sheets | No Stitch screen existed. Built with `SimulatedBanner`, filter chips (All / Observed / Inferred / Gaps), and `EventRow` cards separating event types. |
| **Settings, Privacy, About** | Derived from `DESIGN.md` & component sheets | No Stitch screen existed. Theme/locale pickers, disabled history controls, privacy commitments, replayable onboarding, and About screen with `showLicensePage`. |
| **Onboarding** | Derived from `DESIGN.md` | 3-page skippable introduction highlighting inventory scope, local-only privacy, and honest limits. |

## Accessibility & Localization Checks

- All text scales gracefully at `TextScaler.linear(2.0)` in both `en` and `pt-BR` across light and dark themes (verified by widget tests).
- Status badges always pair icons and text with color.
- All user-facing copy lives in `app_en.arb` and `app_pt.arb`.
