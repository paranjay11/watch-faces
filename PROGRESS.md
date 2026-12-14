# Satisfy Watch Face — Progress Status

_Last updated: 2026-12-15 ~02:32. Read this file before doing anything; it is the single source of truth for a fresh session._

## 1. Goal

Recreate the Coros "Satisfy" retro-LCD watch face design for the user's **Amazfit Active Edge** as a real, installable Zepp OS watch face, and keep a **device-agnostic JSON spec** that other watch platforms can consume later.

Reference artwork: `D:\watch-face\watchFace-coros-satisfy.png` (three variants side by side; zoomed crops `face0.png`–`face2.png`). On-device photos: `watch-screenshot-1.jpg` (initial layout) and `watch-screenshot-2.jpg` (user-annotated cleanup requests).

- Shared design elements: dashed battery scale + needle + three-digit counter, `DDD.DD.MM` date row, chunky time, four data rows, halftone dome with textured weather readout, and a variant-dependent elevation curve. Corner markers and the `SATISFY` label are intentionally omitted at the user's request.
- Only the **physical** variant is coded; environment and training remain spec-only.

## 2. Device and toolchain

| Fact | Value |
|---|---|
| Watch | Amazfit Active Edge international (`Etna 海外版`, deviceSource 8388865) |
| Screen | 360 × 360 round |
| Device OS | Zepp OS 3.5 |
| Project runtime | Classic globals (`WatchFace`/`hmUI`/`hmSensor`); `runtime.apiVersion` **1.0.x**, not 2.0.0 |
| zeus-cli | v1.10.3; interactive prompts crash on Node 24, so always pass CLI flags |
| User's zeus account | Logged in |

## 3. Current deliverables

| What | Path | Status |
|---|---|---|
| Device-agnostic design spec | `satisfy-watchface.spec.json` | Updated for the circular-safe physical layout |
| Zepp project | `satisfy-face/` | Working on device; latest UI revision builds |
| Asset generator | `tools/gen-assets.ps1` | Regenerates all sprites/background and both previews |
| Fonts | `assets-src/fonts/` | Archivo Black for clock; Press Start 2P for data |
| Generated sprites | `satisfy-face/assets/360x360-amazfit-active-edge/` | 32 PNGs |
| Square preview | `tools/preview-physical.png` | Regenerated |
| Circular-safe preview | `tools/preview-physical-round.png` | New; visually checked |
| Runtime lifecycle test | `tools/test-runtime.js` | Passes normally and with forced clock-widget failure |
| Latest package | `satisfy-face/dist/28156-Satisfy-1.0.0-20261215023130.zab` | Build passed 2026-12-15 02:31 |

## 4. Confirmed working baseline and latest UI pass

The earlier black-screen problem is resolved. The user's on-device photo confirms the background, clock, date, battery counter, four metrics, and weather value render. The decisive black-screen fix was changing `app.json` from runtime apiVersion 2.0.0 to compatible/target 1.0.x for this classic-global watchface.

The **02:31 revision** implements the annotations in `watch-screenshot-2.jpg`:

1. Removed all four corner markers.
2. Removed the `SATISFY` wordmark.
3. Extended the dome's dot texture through the formerly blank weather area. The readout region uses the same grid with finer 1px dots (versus 3px elsewhere) so the icon and temperature stay legible without a blank cutout.
4. Kept the raised, circular-safe elevation curve.

The preceding 02:19 UI revision addressed visible issues in `watch-screenshot-1.jpg`:

1. **Battery arc restored:** GDI+ arc angles now use 270° as 12 o'clock. The old 90° calculation drew the scale at the bottom, where it was not visible.
2. **Round-screen gauge:** battery sweep is now **−35° to +35°**, avoiding the top brackets and circular edge. Needle source points straight up at 0°, and its fullscreen `IMG_POINTER` is positioned at `(0,0)` with pivot `(180,234)`.
3. **Brackets corrected:** all four L orientations are explicit; top brackets use a 54px inset and bottom brackets clear the KCAL row.
4. **Date/clock separation:** date widgets moved from y=97 to **y=88**; clock moved from y=105 to **y=112**.
5. **Metric/unit spacing:** RUN/HEART/RECOVERY value right edges are now 292/276/308, leaving 4px before baked units. KCAL remains at 328.
6. **Dome and curve fit:** dot grid/pill start at y=280; temperature widget is y=288. The curve is narrower and higher, with apex `(180,318)` and endpoints `(96,330)`/`(264,330)`, so it remains visible on the round display.
7. **Sun icon:** eight rays instead of four, avoiding the magnifying-glass appearance in the device photo.

**Latest revision still needs an on-device visual check**, especially the dynamic needle placement/range. Do not claim that these newest changes are device-verified until the user scans the new preview.

## 5. Runtime layout and behavior

Widget order in `satisfy-face/watchface/index.js`:

1. Background `IMG` (`bg.png`).
2. Battery `IMG_POINTER` (`needle.png`, x/y 0, center 180/234, start/end −35/+35).
3. Battery `TEXT_IMG`, right edge 206, y=51, manually zero-padded to three digits.
4. Weekday `IMG` plus day/month `TEXT_IMG`, all y=88; day x=111, month x=159.
5. `IMG_TIME`, x=38, y=112, explicit hour/minute arrays and `minute_follow: 1`.
6. Four right-aligned `TEXT_IMG` rows at y=184/207/230/253.
7. Dome weather `TEXT_IMG`, x=152, y=288, `WEATHER_CURRENT`.

All widgets use the catching `createWidget()` wrapper; property writes and sensor operations also use guards. `IMG_TIME` must retain its explicit `minute_array`. All `TEXT_IMG` widgets register `digitdot.png`.

| Display | Source / mapping |
|---|---|
| RUN | `DISTANCE.current / 1000`, one decimal, KM baked into background |
| HEART RATE | `HEART.current`, fallback `.last`, BPM baked |
| RECOVERY | `100 - STRESS.current`, clamped 0–100, percent baked |
| KCAL | `CALORIE.current` |
| Battery counter | `BATTERY.current`, zero-padded to three digits |
| Battery needle | `IMG_POINTER` bound to `BATTERY` |
| Dome pill | `WEATHER_CURRENT`, integer °C on this runtime |
| Date | `DDD.DD.MM`; current code assumes TIME.week is 1=Sunday |

## 6. Commands

Run from `D:\watch-face` unless noted:

```powershell
powershell -ExecutionPolicy Bypass -File D:\watch-face\tools\gen-assets.ps1
node tools\test-runtime.js
node --check satisfy-face\watchface\index.js
```

Build from `D:\watch-face\satisfy-face`:

```powershell
zeus build
```

Preview from `D:\watch-face\satisfy-face` (run with `!` so the QR remains in the session):

```powershell
zeus preview -t 360x360-amazfit-active-edge
```

## 7. Gotchas

1. zeus-cli prompts crash on Node 24 → use flags, including `zeus create <name> --appType watchface --APILevel 2.0 --template Empty --buildTargets etna` for scaffolding; set the resulting classic watchface runtime to 1.0.x as required.
2. Do not use unverified `hmUI.show_level` constants.
3. Custom-font text must be sprite-based or baked into `bg.png`; watchface `TEXT` only uses the system font.
4. Decimal points need `dot_image`; merely including the PNG does not register it.
5. GDI+ `DrawArc`: 0° is 3 o'clock, positive clockwise, and 270° is 12 o'clock.
6. PowerShell is case-insensitive: `$BG` and `$bg` collide; generator color constants are `$LCD`/`$INKC`.
7. GDI+ font families come from the `PrivateFontCollection.Families` instance.
8. Reading outside the working directories is blocked; the device screenshot must be copied into `D:\watch-face` before reading.
9. Deleting anything under `D:\watch-face` requires explicit user approval.
10. `Supported device: undefined` from the CLI is metadata noise seen on working projects too.

## 8. Next step

Scan a QR preview of the **02:31** build and compare it with `tools/preview-physical-round.png`. Verify that all corner markers and the `SATISFY` label are gone, and that the weather readout remains legible over its finer-dot texture with the elevation curve unclipped. After confirmation, environment/training variants and AOD remain optional future work.
