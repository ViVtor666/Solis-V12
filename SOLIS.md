# Solis 3.7.0 HF5 · V12 Max field guide

[Downloads](README.md#downloads) · [繁體中文](SOLIS.zh-TW.md) · [Install](#install) · [Six keys](#six-keys) · [Flight](#flight-dashboard) · [GPS](#gps-navigation) · [Summary](#flight-summary) · [PC simulator](#pc-simulator)

**HelloRadioSky V12 Max · EdgeTX · 320 × 240**  
Open the Solis3 widget on a flight model. The full-screen landscape gives way to the instruments when the radio receives telemetry. After landing, unplug the aircraft and use **2** to review your track or **3** to review the flight while the radio stays on the same model.

| Waiting for telemetry | In flight | After disarm |
| :---: | :---: | :---: |
| ![Standby artwork under the model name, time and TX battery](Preview/v37/standby.png) | ![Flight dashboard with battery, horizon and link readings](Preview/v37/flight.png) | ![Flight summary with elapsed time and recorded extremes](Preview/v37/summary.png) |

Widget screenshots use simulated telemetry. The display targets Betaflight flight modes and ExpressLRS 3.x telemetry. Sensor names, LCD colors, sound timing and programmable lights can vary with firmware and hardware. Keep the radio and flight controller warnings enabled. Telemetry can be delayed or incomplete. Always keep a separate primary flight reference.

## Install

1. Disconnect the aircraft battery. Back up the SD card, especially any custom sounds, themes and startup images. Select **USB Storage (SD)** on the radio. Leave the firmware drive alone.
2. Extract the full system or Solis ZIP. Open `COPY` on your computer. Use the table below to copy the contents of each chosen folder to its matching location on the SD card. **Merge folders and overwrite only matching files.** If your computer only offers to replace a whole folder, open both folders and copy the files inside instead.
3. Check for `/WIDGETS/Solis3/main.lua`, `nav.lua` and `rgb.lua` together with the PNG files. There should be no extra `COPY` level on the SD card. Safely eject and restart.
4. On your flight model, open **UI Setup → Screen 1**. Select one full-screen zone, hide the top bar, flight mode, sliders and trims, then choose **Setup widgets → Solis3**. Use one instance per model. Open the widget in full screen if the available area is smaller than 320 × 240.
5. Set `Cells` to your pack's series count. With propellers removed, power the aircraft, open **MDL → Telemetry → Discover new**, wait for the sensors, then stop discovery. Check voltage, attitude and flight mode before use.

| Inside COPY | Destination and purpose |
| --- | --- |
| `WIDGETS/Solis3/` | `/WIDGETS/Solis3/` contains the dashboard, navigation, RGB driver and artwork. Copy the entire set. |
| `SOUNDS/SOLIS/` | `/SOUNDS/SOLIS/` contains the widget's 15 audio cues. Keep your existing system voice pack. |
| `THEMES/` | Optional. Add the individual S35 and S36 folders to `/THEMES/` for matching EdgeTX menus and wallpapers. |
| `IMAGES/` | Solis Signature. The same two images work across all six themes. Support varies by firmware. |

### Solis Signature

| Startup | Shutdown countdown (simulation) |
| :---: | :---: |
| ![Solis sunrise](COPY/IMAGES/splash.png) | ![EdgeTX countdown over dusk](Preview/v37/signature-countdown.png) |

The fixed startup and shutdown artwork is independent of the widget and menu themes. EdgeTX draws the power symbol, countdown and final power screen. Keys **4 / 5** still cycle the widget themes.

For an artwork-only update, back up the original `splash.png` and `shutdown.png` on your computer. Copy both PNGs from the Signature ZIP or `COPY/IMAGES` into the existing `/IMAGES/` folder on the SD card. Replace only those two files. Eject safely and restart. Restore both originals to roll back.

### Upgrade and rollback

- **From Solis 2.x** — Leave the old `/WIDGETS/Solis/` in your backup. Add `Solis3` as a new widget on each model and check your settings again. Disable any old `solis` or `locate` RGB functions under Special Functions and Global Functions before using the built-in lighting.
- **From Solis 3.x** — Update the full `Solis3` folder contents. Keep the existing widget and review `Default Theme`, `ArmCH`, `Cells` and `CamTilt` on each model. Earlier seven-theme builds included Midnight. Choose Apex or Canopy again by the new number below. Move stale matching `.luac` caches to your backup if older code still loads.
- **To roll back** — Restore your backed-up files, screen selection, theme and LED settings. The installation requires no changes to `MODELS`, `RADIO`, `SCRIPTS`, receiver binding or firmware. Preserve other widgets and your ExpressLRS tools.

## Six keys

![Quick Keys guide for the two banks of three buttons](Preview/v37/keys.png)

Count the keys from left to right across the speaker. On supported V12 firmware, Solis reads enabled customizable switch sources automatically. Existing mixes and special functions still respond to those keys. Check for conflicts before use.

| Key | Flight model | Model named SIM |
| --- | --- | --- |
| 1 · HOME | Live dashboard when linked, landscape when offline | Unassigned by Solis |
| 2 · GPS | Open GPS navigation or review the recorded map | Unassigned by Solis |
| 3 · FLIGHT | Live data, latest summary or interrupted record | Unassigned by Solis |
| 4 · THEME − | Previous theme | Previous theme |
| 5 · THEME + | Next theme | Next theme |
| 6 · HELP | Show the guide for six seconds. Press again to close. | Unassigned by Solis |

A link change returns to HOME once. You can then reopen the map or data. A reported failsafe or active lamp test takes priority over shortcuts. `NoKeys` disables automatic key handling. `KeyHint` controls the close reminder inside the GPS and data guides. A key assigned to `LampTest` stays reserved.

**Alternate navigation** — Assign an unused switch to `MapKey` to toggle the map. An active six-key shortcut takes precedence on a shared key. Tap or ENTER also works when EdgeTX forwards the event to a full-screen widget. From offline HOME with a completed flight, the first tap opens the summary.

## Themes

| Theme | Landscape | Optional EdgeTX theme |
| --- | --- | --- |
| 1 · Orbit | Blue atmospheric rim and amber city lights | S36 Orbit |
| 2 · Aurora | Turquoise curtains above a mountain lake | S35 Aurora |
| 3 · Eclipse | Black sun, gold rim and a lighthouse | S35 Eclipse |
| 4 · Daybreak | Orange sunrise across blue mountain ridges | S35 Daybreak |
| 5 · Apex | Coral light on an indigo summit | S36 Apex |
| 6 · Canopy | Sunbeams through a green forest | S36 Canopy |

Choose **Widget Settings → Default Theme** on each model, including `SIM`. The choice appears immediately and returns whenever you reload the model or restart the radio. A firmware that omits display labels may show `Theme` in the same slot. Keys **4 / 5** change the current view temporarily. They leave the saved number alone.

The EdgeTX menu palette and Signature power screens are independent of Solis. The **Theme tip (s)** field sets how long the theme name appears when using 4 / 5 on the ground. Leave it at 0 for the original 1.4 seconds, or choose 1–5 seconds. The existing KeyHint and NoKeys settings keep their positions.

## Flight dashboard

- **Left** — Pack voltage, mean volts per cell, consumed mAh and current when available. For example, 15.4 V on a 4S pack gives 3.85 V per cell. The estimate cannot reveal the weakest cell. **TX** at the top estimates the radio's own two-cell battery from voltage.
- **Center** — The reference wings stay fixed while the horizon rotates. The pitch ladder, bank scale, arm state and flight mode share this area. **ATT LOST** replaces the moving horizon with a decorative inset if usable pitch or roll disappears.
- **Right** — LQ measures packet reception, SNR compares signal to noise and RSSI gives received power in dBm. These describe the control link. The video link has separate indicators. The LQ number uses its own color bands. The **LOW LINK** warning uses your configured thresholds.
- **Footer** — RF packet rate, yaw rate and transmit power. Dashes mark unavailable readings.

**Camera setup** — Start with `CamTilt` at 0°. Raising the nose should move the horizon down. Lowering the right side should raise the horizon on the right. If only pitch is reversed, toggle `RawPitch` and repeat. Then enter your upward camera angle from 0° to 60°. With a 25° mount, pitching the aircraft down 25° centers the horizon. **P** and **R** keep showing airframe angles. `Still` pauses decorative motion while telemetry stays live.

### Arming and warnings

| Warning lamps | Telemetry interrupted |
| :---: | :---: |
| ![Dashboard with active warnings](Preview/v37/warning.png) | ![Offline landscape with yellow TELEM LOST](Preview/v37/loss.png) |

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
| ![North-up track, home marker and navigation values](Preview/v37/gps.png) | ![NO GPS and unavailable navigation values](Preview/v37/no-gps.png) |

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

![SIM stick monitor with animated runway, throttle and axis values](Preview/v37/sim.png)

Duplicate a suitable model and name the copy `SIM`. Turn both RF modules off **on the copy only**. Confirm no active receiver link and keep `LampTest` off. Select Solis3 and use USB Joystick (HID) for your computer. The USB cable alone does not select this view.

Yaw and throttle move the left marker. Roll and pitch move the right. Trails show recent input, the center dial shows throttle and the clock times the session. Game rates and dead zones can change the response in your simulator. The six scenes use a coarser pixel style than standby. HF3 animates Daybreak's birds and removes the stationary meteor from Aurora. `Still` hides both effects. For the playable simulator on the radio, use the separate **ARCADE** model with **GlowFly**.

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
| No key response or competing colors | Check enabled SW1–SW6 sources, `NoKeys`, `NoLED`, lamp assignments and duplicate RGB functions. |
| **NO FLIGHT** | No confirmed arm has started a record in this widget session. Check FM telemetry. |

Solis derives from **V12FlightTest 1.1 by Lucas Weakley**. See the [MIT notice](COPY/WIDGETS/Solis3/LICENSE.txt). EdgeTX, Betaflight and ExpressLRS are independent projects.
