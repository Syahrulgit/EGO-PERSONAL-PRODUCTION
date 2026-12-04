# Dashboard Visual Audit & Implementation Specification

Status: Dashboard visual passes A–D implemented on isolated feature branch; automated validation and device QA tracked separately
Branch: `feat/ego-visual-design-system-foundation`
Target route: `/` — `src/routes/_authenticated/index.tsx`
Audited source revision: `3e1ff212f1391d9666c7e8410e493f8c0ada3d31`
Scope: Frontend presentation only

## Audit findings

The Dashboard is an established, feature-rich page, not a blank/simple template. The current implementation contains:
- A Midnight Navy + Champagne Gold primary liquid-balance hero.
- Robo EGO companion art in the balance hero and a separate interactive Robo briefing control.
- Owner greeting, balance privacy toggle, cashflow indicators, net-worth summary, and pending AI-draft indicator.
- Thumb-zone quick actions.
- Financial charts, summary cards, reminders, goal simulator, ecosystem overview, smart-budget monitor, recent transactions, and transaction detail/cancellation flow.
- Existing loading states, empty states, responsive breakpoints, and reduced-motion-aware interactions.

Source size at audit: 1,626 lines; 219 `dark:` utility occurrences; 332 literal hex color occurrences; 8 section elements. These counts show why a blind global color replacement would be unsafe.

## Visual direction

1. Keep the primary balance hero as the signature Navy + Gold surface. Maintain readable white financial figures and purposeful Emerald/Coral cashflow states.
2. Keep supporting finance cards predominantly white/light-neutral in Light mode. In Dark mode, use the semantic raised/muted surfaces rather than making every component an equally dark flat panel.
3. Keep the existing Robo EGO hero composition and interactive briefing control. They are separate intentional functions; do not duplicate, remove, or relocate either.
4. Preserve the existing quick-action workflow and one-row mobile arrangement where the current viewport supports it. Do not reduce the number of available actions.
5. Give charts, KPI cards, reminders, goals, ecosystem shortcuts, budget monitor, and recent transactions distinct but consistent surface hierarchy.
6. Reserve Magenta for AI-specific emphasis; Emerald and Coral remain functional financial states; Gold remains premium hierarchy/Owner emphasis.
7. Keep numeric values tabular, high contrast, and easy to scan. Privacy masking must continue to apply wherever the current implementation applies it.
8. Keep touch targets comfortable on mobile, avoid horizontal overflow, and retain keyboard focus visibility.
9. All decorative animation must respect reduced motion. Existing business logic and action timing must not be changed as part of visual-only work.

## Component sequence for the Dashboard pass

- Pass A — hero and quick actions: refine spacing, responsive composition, typography hierarchy, Robo visibility/contrast, and quick-action rhythm.
- Pass B — chart and KPI surfaces: align borders, radii, elevation, titles, legends, and numeric alignment.
- Pass C — reminders, goals, ecosystem and budget monitor: align card rhythm while retaining their distinct statuses and destinations.
- Pass D — recent transactions and detail sheet: align row density and functional colors without changing transaction behavior.

## Acceptance checklist

- [x] All audited Dashboard sections and actions remain present in the source review.
- [x] Visual-pass commits modify CSS only; no finance calculations, queries, mutation handlers, or transaction workflows were edited.
- [x] Source review confirms the hero companion and interactive briefing companion are separate intended placements; the quick-action Robo icon is a separate navigation shortcut.
- [x] CSS defines light supporting-card surfaces and layered Navy dark-mode surfaces.
- [ ] No clipping or horizontal overflow at narrow mobile widths (requires actual device/browser QA).
- [ ] Desktop layout remains balanced and readable (requires actual browser QA).
- [x] New decorative transitions respect reduced-motion; existing Robo motion has its own reduced-motion handling.
- [ ] TypeScript, lint/build, and CI pass for the latest Pass D commit.
- [ ] Actual iPhone/Android/desktop visual QA is completed before merge.

## Guardrails

- No Supabase, database, Auth, RLS, API, or financial-data changes.
- No paid dependency or service.
- No merge or deployment without Owner approval.
- Do not use PR #77 or PR #78 as source material.
