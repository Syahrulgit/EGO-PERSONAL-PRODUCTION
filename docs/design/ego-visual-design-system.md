# EGO Visual Design System

Version: 1.0.0 (foundation)
Status: Initial implementation on an isolated feature branch
Scope: Frontend visual foundations only

## Product direction

EGO is a premium personal-finance and AI command-center experience. The interface is not required to be minimal, flat, or template-like. Visual richness is welcome when it improves hierarchy, trust, clarity, and delight without obstructing financial information or actions.

## Approved brand palette

| Token | Value | Intended role |
|---|---|---|
| Midnight Navy | `#101827` | Primary brand, dark surfaces |
| Champagne Gold | `#D4AF37` | Primary accent, premium emphasis |
| Gold Highlight | `#E6C768` | Highlight and fine detailing |
| White | `#FFFFFF` | Light surfaces and contrast |
| Neon Magenta | `#FF4DDE` | AI interaction and expressive accents |
| Emerald | `#14B8A6` | Positive / success state |
| Coral | `#EF4444` | Error / destructive state |

## Semantic foundations

The CSS custom properties in `src/index.css` define shared semantic tokens for:
- Canvas, surface, raised surface, and muted surface.
- Primary and muted text, borders, and focus rings.
- Control, card, and panel radii.
- Card and elevated shadows.
- Fast, standard, and emphasized motion durations.

Light and dark surface values are defined separately. Existing component styles are intentionally not bulk-rewritten in this foundation phase, reducing regression risk.

## Visual quality principles

1. Prefer bespoke EGO components over generic template appearance.
2. Use layered surfaces, intentional depth, restrained gradients, fine borders, and purposeful lighting where they improve the composition.
3. Use rich illustrations and character assets when the page benefits from them; do not substitute generic flat icons for the approved Robo EGO character.
4. Maintain strong hierarchy and legibility for balances, transactions, debts, and financial actions.
5. Keep mobile layouts deliberately art-directed, not merely compressed desktop layouts.
6. Motion must communicate state or interaction, respect `prefers-reduced-motion`, and never block work.
7. Preserve all existing routes, functionality, Robo EGO placements, and financial workflows.

## Guardrails

- No Supabase, database, Auth, RLS, API, or financial-data changes.
- No paid dependencies or services.
- Do not delete existing legacy aliases until every usage is inventoried and migrated.
- Do not remove or relocate existing Robo EGO placements without explicit Owner approval.
- Validate TypeScript, tests, production build, and responsive behavior before merge.
