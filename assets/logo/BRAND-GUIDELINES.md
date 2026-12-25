# MathDB — Logo & Brand Guidelines

> **Concept:** **Bridge M** — two vertical domain pillars joined by a 45° V-bridge over a grounded Halmos Q.E.D. proof square (`■`), pairing Scholarly Ink with Proof Vermilion.

## 1. The Logo & Files

- **Idea:** Bridges between mathematical domains resting on a verified proof foundation.
- **Versions:** Horizontal (primary) · Stacked · Symbol-only · Wordmark-only · Small-size favicon cut.
- **Master files:** Pure filled vector SVG paths (zero `<text>`, filters, masks, rasters, or strokes). Ready for web, print, and vector editors.

| Folder | Contents | Primary Use |
|---|---|---|
| `masters/` | Colour, dark-mode, small-size, stacked, and wordmark master SVGs | Source of truth |
| `dist/symbol/` | Black, white, mono (`#111827`, `#C84B31`), square, app-icon, favicon SVGs + 512/1024 px PNGs + full web/PWA icon set (`favicon.ico`, `apple-touch-icon.png`, `icon-192/512.png`, `maskable-512.png`, `site.webmanifest`, `head-snippet.html`) | Browser tabs, avatars, apps, badges |
| `dist/horizontal/` | Colour, on-dark, black, white, mono SVGs + 1200 px PNGs | Website headers, GitHub README, papers |
| `dist/stacked/` | Colour, black, white, mono SVGs + 1024 px PNGs | Posters, slide title cards, social covers |
| `dist/wordmark/` | Colour, black, white, mono SVGs + 1024 px PNGs | Tight horizontal slots where the symbol is already present |
| `presentation/` | `mathdb-presentation.html` + exported PNG slides (`slides/`) | Brand overview & software mockups |

## 2. Clear Space

Keep a clear zone of **1 × Q** around the logo on all sides, where **Q** is the height of the Q.E.D. proof square (`44` units on the `256 × 256` symbol canvas). The zone scales proportionally with the logo — never use a fixed pixel distance.

## 3. Minimum Size

| Version | Screen | Print |
|---|---|---|
| Horizontal lockup | 96 px wide | 25 mm wide |
| Stacked lockup | 64 px wide | 18 mm wide |
| Symbol only | 16 px (use `mathdb-symbol-favicon.svg` / `favicon.ico`) | 6 mm |

## 4. Colour Palette

| Name | Role | HEX | RGB | CMYK (approx.) | Pantone (approx.) |
|---|---|---|---|---|---|
| **Scholarly Ink** | M-bridge, wordmark, dark tile | `#111827` | `17, 24, 39` | `56 / 38 / 0 / 85` | `433 C` |
| **Proof Vermilion** | Q.E.D. square (light surfaces) | `#C84B31` | `200, 75, 49` | `0 / 63 / 76 / 22` | `7579 C` |
| **Proof Vermilion Light** | Q.E.D. square (dark surfaces) | `#E05A3F` | `224, 90, 63` | `0 / 60 / 72 / 12` | `7578 C` |
| **Pure White** | Reversed mark on dark tiles | `#FFFFFF` | `255, 255, 255` | `0 / 0 / 0 / 0` | — |

**Approved logo/background pairs:**
- **Light backgrounds:** full-colour (`#111827` + `#C84B31`), mono `#111827`, or black `#000000` on white/light-neutral surfaces.
- **Dark backgrounds (`#111827` or darker):** `on-dark` (`#FFFFFF` + `#E05A3F`) or reversed white `#FFFFFF`.
- **Single-colour print/embroidery:** black `#000000`, Scholarly Ink `#111827`, or Proof Vermilion `#C84B31`.

## 5. Typography

The **`MathDB`** wordmark is custom-drawn vector geometry — **never retype it in a font**. For surrounding UI, documentation, and academic papers:
- **Headlines & UI:** `Inter` or `IBM Plex Sans` (SemiBold / Bold headings, Regular body)
- **Code, IDs & CLI output:** `JetBrains Mono` or `IBM Plex Mono`
- **System fallback:** `system-ui, -apple-system, 'Segoe UI', Helvetica, Arial, sans-serif`

## 6. Do's & Don'ts

**Do** use the dedicated `mathdb-symbol-small.svg` / `favicon.svg` at 16–32 px · use `on-dark` versions on dark surfaces · preserve the `1 × Q` clear space · link directly to the SVG masters on the web.

**Don't** stretch or squash · don't recolour outside the approved palette · don't rotate or skew · don't add drop shadows, outlines, glows, or gradients · don't rearrange or resize parts of a lockup · don't place on busy imagery without a solid container · don't recreate the `MathDB` wordmark using live text.

## 7. Technical Notes & Handover

- **SVG audit:** All 7 master SVGs pass `svg_audit.py` with **0 errors and 0 warnings** (`100/100` on 6 masters, `99/100` on stacked due to 4-decimal transform precision).
- **Web drop-in:** Copy the contents of `dist/symbol/` to your site root and paste `dist/symbol/head-snippet.html` into `<head>`.
- **Master location:** `assets/logo/masters/`
