# EGO Page-by-Page Visual Inventory

Status: Audit baseline for the EGO Visual Design System
Branch: `feat/ego-visual-design-system-foundation`
Scope: Frontend presentation only; no behavior or data changes

## Shared application frame

The current application shell is shared by all authenticated pages:
- Desktop sidebar and mobile bottom navigation use Midnight Navy as persistent brand anchors.
- The top header is light in Light mode and navy in Dark mode.
- Main content currently uses a light neutral canvas in Light mode and a deep navy canvas in Dark mode.
- Page transitions, navigation feedback, and reduced-motion handling are centralized in the existing EGO motion layer.

Design direction: keep the navigation and brand frame recognizable, but allow each page's content surface to express its own role. A navy navigation bar does not require every content card or page to be dark.

## Route inventory and intended visual role

| Route | Page | Intended visual role |
|---|---|---|
| `/` | Dashboard | Navy + Champagne Gold for the financial overview and hero; neutral supporting surfaces; Robo EGO remains in approved placements |
| `/transaksi` | Transaksi | White / light neutral surfaces with functional Emerald and Coral states; clear, high-contrast transaction rows and controls |
| `/akun` | Akun | Neutral account surfaces with a focused Navy + Gold liquidity hero; preserve the connected account-balance presentation |
| `/aset` | Aset | Neutral asset inventory surfaces with Navy + Gold portfolio summary; prioritize legibility of asset values |
| `/utang` | Utang | Neutral operational surfaces; Coral for debt and due-state information; Navy + Gold for summary hierarchy |
| `/anggaran` | Anggaran | Light neutral planning surfaces; Emerald / Coral for budget health and variance; restrained Gold for emphasis |
| `/analitik` | Analitik | Neutral data workspace; clear chart hierarchy, consistent legends, and functional colors |
| `/laporan` | Laporan | Navy + Gold report identity with readable light/neutral data panels |
| `/simulasi` | Simulasi | Neutral scenario workspace; Magenta only for AI-assisted or interactive scenario emphasis |
| `/rencana` | Rencana & Tagihan | Neutral planning surfaces; Gold for targets and Coral for due/overdue states |
| `/pengingat` | Pengingat | Neutral task surface; status colors reserved for urgency and completion |
| `/owner` | EGO AI / Owner Control | Navy + Neon Magenta AI identity, Gold for Owner authority and confirmation; preserve approval boundaries |
| `/pengguna` | Manajemen Pengguna | Neutral administrative surface with clear access/status distinctions |
| `/pengaturan` | Pengaturan | Neutral utility surface; clear grouped settings and explicit theme selection |
| `/auth` | Authentication | Focused, secure entry surface; retain legibility and avoid unnecessary decoration |

## Current implementation observations

- The shared shell already provides consistent navigation, page framing, responsive behavior, and theme selection.
- The theme provider defaults to Light mode when no saved preference exists. It restores the explicit `ego_theme` value from local storage; it does not automatically follow the Android system theme.
- The page implementations still contain many direct Tailwind color literals and per-page dark-mode classes. The semantic tokens added in `src/index.css` are foundations and have not yet been broadly adopted by page components.
- Several pages already use navy hero panels while keeping supporting cards light. This hybrid pattern should be preserved where it supports the page's purpose rather than flattening every route into one theme.
- Robo EGO remains part of selected hero and AI surfaces. The visual pass must preserve its existing placements and avoid creating a second overlapping rendering.

## Implementation sequence

1. Shared shell and design primitives: establish consistent surface, border, elevation, focus, and spacing behavior without changing navigation or route behavior.
2. Dashboard: refine the main hero, balance hierarchy, Robo EGO composition, quick actions, and supporting financial sections.
3. Financial operations: Transaksi, Akun, Aset, and Utang; prioritize data clarity and functional status colors.
4. Planning and insight: Anggaran, Rencana, Pengingat, Simulasi, Analitik, and Laporan.
5. AI and administration: EGO AI / Owner Control, Manajemen Pengguna, and Pengaturan.
6. Responsive and accessibility review: mobile and desktop, Light and Dark themes, reduced motion, focus visibility, and readable financial data.

## Non-negotiable guardrails

- Preserve every route, existing feature, financial workflow, and existing Robo EGO placement.
- Do not change Supabase, database schema, Auth, RLS, API contracts, or financial data.
- Do not add paid dependencies or services.
- Do not merge or deploy until checks and responsive visual QA have passed and Owner approves.
