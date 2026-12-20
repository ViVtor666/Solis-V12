# Solis 4.1.3 Alpha · V12 Max field guide

[Downloads](README.md#downloads) · [繁體中文](SOLIS.zh-TW.md) · [Install](#install) · [Six keys](#six-keys) · [Themes](#themes) · [Flight](#flight-dashboard) · [GPS](#gps-navigation) · [Summary](#flight-summary) · [PC simulator](#pc-simulator)

**HelloRadioSky V12 Max · EdgeTX 2.12 · 320 × 240**  
Solis3 switches from the landscape to the flight dashboard when telemetry arrives. After landing, press **2** for your track or **3** for your flight summary.

| Waiting for telemetry | In flight | After disarm |
| :---: | :---: | :---: |
| ![Standby artwork under the model name, time and TX battery](Preview/v413/standby.png) | ![Flight dashboard with battery, horizon and link readings](Preview/v413/flight-01.png) | ![Flight summary with elapsed time and recorded extremes](Preview/v413/summary.png) |

Previews use simulated inputs and telemetry. Solis targets Betaflight and ExpressLRS 3.x. Telemetry may lag or drop out. Keep your radio and flight controller warnings active and use a separate primary flight reference.

## Install

1. Disconnect the aircraft battery. Back up the SD card, especially any custom sounds, themes and startup images. Select **USB Storage (SD)** on the radio. Leave the firmware drive alone.
2. Extract the [full system or Solis ZIP](README.md#installation). If upgrading, move the previous `Solis3` folder to your backup. Copy the entire `COPY/WIDGETS/Solis3` folder to `/WIDGETS/`. Merge the remaining folders below. Preserve other widgets, system voices and custom files.
3. Look for `main.lua`, `sim.lua`, `nav.lua`, `rgb.lua`, loose PNGs, `Art/` and `Sky/` together in `/WIDGETS/Solis3/`. The SD card path has no `COPY` level. Eject safely and restart.
4. On your flight model, open **UI Setup → Screen 1**. Select one full-screen zone, hide the top bar, flight mode, sliders and trims, then choose **Setup widgets → Solis3**. Use one instance per model. Open the widget in full screen if the available area is smaller than 320 × 240.
5. Set `Cells` to your pack's series count. With propellers removed, power the aircraft, open **MDL → Telemetry → Discover new**, wait for the sensors, then stop discovery. Check voltage, attitude and flight mode before use.

| Inside COPY | Destination and purpose |
| --- | --- |
| `WIDGETS/Solis3/` | Copy the dashboard, SIM, navigation, RGB driver and artwork together to `/WIDGETS/Solis3/`. |
| `SOUNDS/SOLIS/` | `/SOUNDS/SOLIS/` contains the widget's 15 audio cues. Keep your existing system voice pack. |
| `THEMES/` | Optional. Add the individual S35 and S36 folders to `/THEMES/` for matching EdgeTX menus and wallpapers. |
| `IMAGES/` | Optional. Solis Signature adds two shared power screens to `/IMAGES/` on supported firmware. |

### Solis Signature

| Startup | Shutdown countdown (simulation) |
| :---: | :---: |
| ![Solis sunrise](COPY/IMAGES/splash.png) | ![EdgeTX countdown over dusk](Preview/v37/signature-countdown.png) |

All 12 widget themes share this pair of images. EdgeTX draws the power symbol, countdown and final power screen.

For an artwork-only update, back up the original `splash.png` and `shutdown.png` on your computer. Copy both PNGs from the Signature ZIP or `COPY/IMAGES` into the existing `/IMAGES/` folder on the SD card. Replace only those two files. Eject safely and restart. Restore both originals to roll back.

### Upgrade and rollback

- **From Solis 2.x** — Leave the old `/WIDGETS/Solis/` in your backup. Add `Solis3` as a new widget on each model and check your settings again. Disable any old `solis` or `locate` RGB functions under Special Functions and Global Functions before using the built-in lighting.
- **From Solis 3.x or 4.x** — Keep your widget selection and replace the whole `Solis3` folder as above. Check `Theme`, `ArmCH`, `Cells` and `CamTilt` on each model. On standby, press **6** to verify **4.1.3 ALPHA** with shortcuts enabled.
- **To roll back** — Restore your backed-up files, screen selection, theme and LED settings. The installation requires no changes to `MODELS`, `RADIO`, `SCRIPTS`, receiver binding or firmware. Preserve other widgets and your ExpressLRS tools.

## Six keys

| Standby help | In-flight help |
| :---: | :---: |
| ![Quick keys and current theme](Preview/v413/guide.png) | ![Compact key guide over the flight instruments](Preview/v413/compact.png) |

Count the keys from left to right across the speaker. On supported V12 firmware, Solis reads enabled customizable switch sources automatically. Existing mixes and special functions still respond to those keys. Check for conflicts before use.

| Key | Flight model |
| --- | --- |
| 1 · HOME | Live dashboard when linked, landscape when offline |
| 2 · GPS | Open GPS navigation or review the recorded map |
| 3 · FLIGHT | Live data, latest summary or interrupted record |
| 4 / 5 | Unassigned by Solis. Choose the theme in Widget Settings. |
| 6 · HELP | Show the key guide for six seconds. Press again to close. |

In SIM, Solis leaves all six shortcuts unassigned.

A link change returns to HOME once. You can then reopen the map or data. A reported failsafe or active lamp test takes priority over shortcuts. `NoKeys` disables automatic key handling. `KeyHint` controls the close reminder inside the GPS and data guides. A key assigned to `LampTest` stays reserved.

**Alternate navigation** — Assign an unused switch outside the six keys to `MapKey` to toggle the map. Tap or ENTER also works when EdgeTX forwards the event to a full-screen widget. From offline HOME with a completed flight, the first tap opens the summary.

## Themes

Choose **Widget Settings → Theme** on each model, including `SIM`. The default for new widgets is **01 Daybreak**. Themes change only through this menu. SW4 and SW5 no longer cycle them. To keep Orbit after upgrading from 3.7, select **04**.

| No. | Theme | Standby art | Dashboard | Simulator | Optional EdgeTX theme |
| --- | --- | --- | --- | --- | --- |
| 01 | Daybreak | [Art](COPY/WIDGETS/Solis3/rest3.png) | [Flight](Preview/v413/flight-01.png) | [SIM](Preview/v413/sim-01.png) | S35 Daybreak |
| 02 | Aurora | [Art](COPY/WIDGETS/Solis3/rest1.png) | [Flight](Preview/v413/flight-02.png) | [SIM](Preview/v413/sim-02.png) | S35 Aurora |
| 03 | Eclipse | [Art](COPY/WIDGETS/Solis3/rest2.png) | [Flight](Preview/v413/flight-03.png) | [SIM](Preview/v413/sim-03.png) | S35 Eclipse |
| 04 | Orbit | [Art](COPY/WIDGETS/Solis3/rest0.png) | [Flight](Preview/v413/flight-04.png) | [SIM](Preview/v413/sim-04.png) | S36 Orbit |
| 05 | Apex | [Art](COPY/WIDGETS/Solis3/rest5.png) | [Flight](Preview/v413/flight-05.png) | [SIM](Preview/v413/sim-05.png) | S36 Apex |
| 06 | Canopy | [Art](COPY/WIDGETS/Solis3/rest6.png) | [Flight](Preview/v413/flight-06.png) | [SIM](Preview/v413/sim-06.png) | S36 Canopy |
| 07 | Lantern | [Art](COPY/WIDGETS/Solis3/rest7.png) | [Flight](Preview/v413/flight-07.png) | [SIM](Preview/v413/sim-07.png) | — |
| 08 | Sakura | [Art](COPY/WIDGETS/Solis3/rest8.png) | [Flight](Preview/v413/flight-08.png) | [SIM](Preview/v413/sim-08.png) | — |
| 09 | Route 66 | [Art](COPY/WIDGETS/Solis3/rest9.png) | [Flight](Preview/v413/flight-09.png) | [SIM](Preview/v413/sim-09.png) | — |
| 10 | Cappadocia | [Art](COPY/WIDGETS/Solis3/rest13.png) | [Flight](Preview/v413/flight-10.png) | [SIM](Preview/v413/sim-10.png) | — |
| 11 | Cassini | [Art](COPY/WIDGETS/Solis3/rest11.png) | [Flight](Preview/v413/flight-11.png) | [SIM](Preview/v413/sim-11.png) | — |
| 12 | Powder | [Art](COPY/WIDGETS/Solis3/rest12.png) | [Flight](Preview/v413/flight-12.png) | [SIM](Preview/v413/sim-12.png) | — |

**Theme tip (s)** sets how long the theme name appears on standby after a change. Choose 0 for 1.4 seconds or 1–5 for whole seconds. EdgeTX menu colors and Signature images are independent of the widget.

## Flight dashboard

- **Left** — Pack voltage, mean volts per cell, consumed mAh and current when available. For example, 15.4 V on a 4S pack gives 3.85 V per cell. The estimate cannot reveal the weakest cell. **TX** at the top estimates the radio's own two-cell battery from voltage.
- **Center** — The reference wings stay fixed while the horizon rotates. The pitch ladder, bank scale, arm state and flight mode share this area. **ATT LOST** replaces the moving horizon with a decorative inset if usable pitch or roll disappears.
- **Right** — LQ measures packet reception, SNR compares signal to noise and RSSI gives received power in dBm. These describe the control link. The video link has separate indicators. The LQ number uses its own color bands. The **LOW LINK** warning uses your configured thresholds.
- **Footer** — RF packet rate, yaw rate and transmit power. Dashes mark unavailable readings.

**Camera setup** — Start with `CamTilt` at 0°. Raising the nose should move the horizon down. Lowering the right side should raise the horizon on the right. If only pitch is reversed, toggle `RawPitch` and repeat. Then enter your upward camera angle from 0° to 60°. With a 25° mount, pitching the aircraft down 25° centers the horizon. **P** and **R** keep showing airframe angles. `Still` pauses decorative motion while telemetry stays live.

### Arming and warnings

| Warning lamps | Telemetry interrupted |
| :---: | :---: |
| ![Dashboard with active warnings](Preview/v413/alert.png) | ![Offline landscape with yellow TELEM LOST](Preview/v37/loss.png) |

| Readout | Meaning |
| --- | --- |
| **ARM BLOCK** | A supported FM token such as `ANGL!` reports an arming block. Switch ARM off and inspect Betaflight OSD Warnings for the cause. |
| **THR HIGH** | A local advisory when an ARM request coincides with raised throttle and a disarmed FC. With a legacy `*` marker, the widget waits for a rising edge and 0.30 s of continued disarm. |
| **FAILSAFE** | An explicit FC indication such as `!FS!`. The procedure and actual motor state cannot be inferred from the text. |
| **NO RESCUE** / **RTH** | A supported `?` suffix indicates unavailable rescue. Manual and automatic returns can both report RTH. |
| **ARM --** / **MODE --** | The corresponding state is unknown. A brief gap can retain the previous ARM label for up to 0.90 s while the link and local controls remain consistent. |
| **NO LINK** / **TELEM LOST** | Waiting for the first link or offline after receiver activity. Both appear in yellow on standby. Link loss alone cannot confirm disarm or failsafe. |

`ArmCH` defaults to 0 for CH5 / AUX1. Choose 1–16 for a different active-high ARM output, or −1 to disable the local check. The throttle hint assumes a conventional throttle stick with roughly 5% as the low threshold. Custom curves and interlocks can differ. Solis only reads the inputs.

### Battery and link thresholds

| Setting | Default | Effect |
| --- | --- | --- |
| `Cells` | 0 · automatic | Choose 1–8 manually if the initial voltage is ambiguous or **SET CELLS** appears. |
| `VWarn` / `VCrit` | 350 / 330 | Visual warning at or below 3.50 / 3.30 V per cell. Values are in hundredths of a volt. |
| `LQWarn` / `LQCrit` | 70 / 40 | Link warning at or below these percentages. |
| `BatAlarm` | On | Three beeps once after the fresh cell average stays below 3.40 V for more than two seconds. |

A brief sag can turn the display amber without playing a sound. The alarm timer restarts if voltage recovers or goes stale. After an alarm, allow at least five seconds of continuous polling without valid battery voltage between packs, or reload the widget. The audio threshold is independent of the visual settings.

## GPS navigation

| Track and home bearing | Aircraft without GPS |
| :---: | :---: |
| ![North-up track, home marker and navigation values](Preview/v413/gps.png) | ![NO GPS and unavailable navigation values](Preview/v37/no-gps.png) |

Press **2** before arming. Wait for **GPS READY**. Solis needs valid `GPS` coordinates and at least six satellites from `Sats`. A fix while disarmed within 1.2 seconds before the detected ARM transition, plus a valid fix at ARM, establishes the local **H** marker. This reference is independent of the flight controller's rescue configuration.

- The map is north-up and scales to the track. **HOME** gives distance in meters. **TO HOME** gives an absolute bearing from north, hidden within 3 m of home. The aircraft arrow follows valid `Hdg` at about 5 km/h or faster. A dot is used without usable course data.
- **REL ALT** uses the change in `GAlt` or fallback `Alt` from the same source at takeoff. **SPEED** uses `GSpd` in km/h. Missing sensors leave dashes.
- **NO GPS** means the GPS source is absent. **WAIT FIX** means the fix is insufficient. **NO HOME** allows a late track without inventing a launch point. **LAST FIX** marks an older position. Check its age before relying on it.
- The trail is compacted to 48 points. Gaps can break the line. The display is a local track plot with no terrain, obstacle data or flight-control commands.

## Flight summary

A fresh ARMED report starts a record. Press **3** for live metrics. A confirmed DISARMED report opens the summary automatically. **Center the pitch stick, then push it forward** to dismiss a completed report, or press **1**. On Mode 2 this is the right stick. Use **1** to leave live data during flight.

The report shows elapsed time, minimum pack and average cell voltage, peak current, minimum LQ and RSSI, and the change in the `Capa` counter when available. A counter reset can leave mAh blank. With GPS it adds maximum range, relative altitude, speed and the last recorded coordinates. Without GPS, a voltage graph fills the lower section when uninterrupted readings are available.

**After unplugging the aircraft**, press **2** for the stored map or **3** for the report. A completed map shows recorded minima. **PARTIAL** means the link ended without a confirmed disarm. **LINK GAP** or **GPS GAP** indicates missing samples. Reopening a record never completes a flight. Only the current or latest record is held in memory. Save a photo before the next arm, model change, widget reload or power-off. Hide coordinates before sharing screenshots.

## PC simulator

| Sakura | Route 66 | Powder |
| :---: | :---: | :---: |
| ![Sakura stick display over a lake](Preview/v413/sim-08.png) | ![Route 66 desert road](Preview/v413/sim-09.png) | ![Powder ski run](Preview/v413/sim-12.png) |

Duplicate a suitable model and name the copy `SIM`. Turn both RF modules off **on the copy only**. Confirm no active receiver link and keep `LampTest` off. Select Solis3 and use USB Joystick (HID) for your computer. The USB cable alone does not select this view.

The left marker tracks yaw and throttle. The right tracks roll and pitch. Trails show recent inputs. The center bar shows throttle percentage and the clock times your session.

Roll banks the view, yaw pans it, and pitch and throttle change the perspective and speed. `Still` freezes the scenery while the stick readings stay live. The scene follows the radio inputs. Your PC simulator applies its own rates, dead zones and flight physics.

For an on-radio game, use **GlowFly** on a separate **ARCADE** model.

## Audio and RGB

- **Sounds** — `SoundSet` selects 1 Ceramic, 2 Boost, 3 Arcade, 4 Ratchet or 5 Orbit. ARM and DISARM sounds follow confirmed changes in flight-mode telemetry. Entry cues distinguish SIM from flight models. Enable `LinkSnd` for connection sounds. `NoChime` mutes entry and event cues while `BatAlarm` remains independent.
- **Lights** — The widget loads its own RGB driver. On supported firmware, check **MDL → Model Setup → Customizable Switches** and the ON and OFF **Lua Override** settings for the intended keys. Preserve safety indicators. Use `NoLED` to opt out. The power indicator can remain green.
- **Loss behavior** — Following a recent confirmed disarm with no renewed ARM request, the red loss effect holds for about three seconds and fades to the theme over the next second. An unresolved flight loss can keep the warning active even on the landscape.
- **Bench check** — With the aircraft powered off, assign an unused source to `LampTest`, activate it, check **TEST** and the warning lamps, then clear the assignment. In SIM, yaw moves the highlight across keys 1–3 and roll across 4–6. Throttle and pitch vary brightness. An early flash during the firmware splash can occur before Solis takes control.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Still in standby with the receiver powered | Check receiver activity and a positive `RQly` or `LQ`. Rediscover telemetry and keep standard CRSF sensor names. |
| Missing horizon, pack or mode | Check `Ptch`, `Roll`, `RxBt` and `FM`. Current and consumption use `Curr` and `Capa`. |
| **NAV ERR** or **SD ART** | Restore the complete matching Solis3 folder including `nav.lua` and the full-size images. Eject and restart. |
| **SIM LOAD ERROR** | `CHECK SKY` points to `Sky/`, `CHECK ART` to `Art/` or loose PNGs, and `CHECK SIM.LUA` to `sim.lua`. Recopy the complete matching `Solis3` folder, eject and restart. |
| SIM scenery stays still | Turn off `Still`. If the sticks respond but the background remains stuck, check that `Sky/` and `sim.lua` are from the same version. |
| No key response or competing colors | Check enabled SW1–SW6 sources, `NoKeys`, `NoLED`, lamp assignments and duplicate RGB functions. |
| **NO FLIGHT** | No confirmed arm has started a record in this widget session. Check FM telemetry. |

Solis derives from **V12FlightTest 1.1 by Lucas Weakley**. See the [MIT notice](COPY/WIDGETS/Solis3/LICENSE.txt). EdgeTX, Betaflight and ExpressLRS are independent projects.
