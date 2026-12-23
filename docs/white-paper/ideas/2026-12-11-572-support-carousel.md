# #572: support-carousel

| Date | Idea | From | Status | Why | Where |
|---|---|---|---|---|---|
| 2026-12-11 | Support us as a carousel: one section a page, ‹ › and dots, swipe, L1/R1; the pictures nearly full width | Deovandski (the carousel), Claude (the bigger pictures) | Kept | "a carousel style on the support us page instead of the current scroll"; with one section a page there's room for the pictures *(inferred)* | `Carousel` (scripts/ui/carousel.gd), `support_screen.gd` |
| 2026-12-22 | The cards loop: on from the last is the first, back from the first is the last (the arrows, L2/R2 and a swipe) | Deovandski | Done | "allow loop back on the supports us card flip buttons" | `Carousel.turn()` (scripts/ui/carousel.gd) |
| 2026-12-22 | The "deovandski.com" button reads "Personal Website" (same link) | Deovandski | Done | "Actually rename \"deovandski.com\" to \"Personal Website\"" | `support_screen.gd` |
