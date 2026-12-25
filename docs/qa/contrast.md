# Contrast check — Ensemble
Measured WCAG 2.x relative luminance ratios for the shipped palette. Small text needs 4.5:1; large serif display text needs 3:1.

## Light

| Colour | on paper | on rail | on surface |
|---|---:|---:|---:|
| ink | 14.02 | 12.74 | 14.64 |
| muted | 5.01 | 4.55 | 5.23 |
| faint | 5.06 | 4.60 | 5.28 |
| accent | 5.06 | 4.59 | 5.28 |
| teal | 5.23 | 4.75 | 5.46 |
| ochre | 4.99 | 4.53 | 5.21 |
| slate | 6.11 | 5.55 | 6.38 |
| rose | 4.94 | 4.49 | 5.16 |


## Dark

| Colour | on paper | on rail | on surface |
|---|---:|---:|---:|
| ink | 14.95 | 15.75 | 13.63 |
| muted | 7.04 | 7.41 | 6.42 |
| faint | 5.56 | 5.86 | 5.07 |
| accent | 6.48 | 6.83 | 5.91 |
| teal | 7.57 | 7.98 | 6.91 |
| ochre | 9.16 | 9.65 | 8.35 |
| slate | 6.63 | 6.98 | 6.04 |
| rose | 6.67 | 7.02 | 6.08 |

## Notes
- Light `faint` (`#706654`) is used for 9–10 pt kickers/hints; it clears 4.5:1 on all three light surfaces.
- Light `accent` (`#B34223`) and `ochre` (`#8A601E`) are used for small caps badges and selected mood titles; both clear 4.5:1 on paper and rail.
- `rose` on light rail is 4.49:1 and is used only as a voice/border colour, never as small text.
- Disabled controls are intentionally dimmed (WCAG exempts inactive components) and still readable enough to identify.
- Floating/white text over colour fills is not used; all text sits on paper, rail or surface.
