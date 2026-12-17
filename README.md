# Solis for V12 Max

**A 320 × 240 FPV dashboard for EdgeTX** · v2.4 Moonrise · [繁體中文安裝指南](START-HERE.txt)

[**Download Solis v2.4 for V12 Max · 下載安裝包**](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/Solis-V12-v2.4-Community.zip) · [SHA-256](https://github.com/ViVtor666/Solis-V12/blob/main/downloads/SHA256SUMS)

Solis brings a sunset attitude display, an animated stick monitor and a set of original sounds to the HelloRadioSky V12 Max. It runs as an EdgeTX widget. Your existing model, mixes and receiver binding stay in place.

[Install](#install) · [Flight](#flight-dashboard) · [Alerts](#alerts-and-signal-loss) · [Simulator](#afterglow-sim) · [Audio and LEDs](#audio-and-leds) · [Bench checks](#check-on-the-bench)

| Flight | Afterglow SIM | Offline |
| :---: | :---: | :---: |
| ![Seeker 3 banked right at sunset](Preview/flight.png) | ![Mode 2 sticks over the runway](Preview/sim.png) | ![Night landscape with TELEM LOST](Preview/bare.png) |

**Compatibility** · 320 × 240 color screen, Betaflight and ExpressLRS 3.x telemetry. Screenshots show simulated inputs in EdgeTX Companion 2.12.6 for V12. Physical LED mapping, speaker timing and firmware support can vary. Independent community project.

## New in 2.4 · Moonrise

**[Download the 2.3 → 2.4 update](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/Solis-V12-v2.3-to-v2.4.zip)** · [Upgrade guide](#upgrade-from-23)

The left SIM lights now track yaw in physical order. Throttle brightens all three together. The right triplet retains the 2.3 response. The shutdown countdown now fits inside a moon over the mountains.

Also fixed stale flight-mode transitions, uneven yaw-rate readings between packets, cell-count detection after USB-powered pack changes and the 3.30 V warning boundary on 6S. Light Echo audio and the original Ceramic ARM cue are unchanged.

## Flight dashboard

| Air65 · 1S | Seeker 3 · 4S | Titan X5 · 6S |
| :---: | :---: | :---: |
| ![3.7 V, disarmed in Angle mode](Preview/air.png) | ![15.4 V, armed and level in Air mode](Preview/level.png) | ![20.8 V with low battery and low link warnings](Preview/warn.png) |

- **Left** — Pack voltage, average volts per cell, consumed mAh and current when available. Set `Cells` to the pack you fly. For the Seeker 3 above, 15.4 V ÷ 4 gives 3.85 V per cell. The **TX** percentage at the top estimates the radio’s own battery.
- **Center** — The gold wings stay fixed while the horizon moves. The pitch ladder and bank scale show orientation. The status strip below shows arming state and flight mode when the flight controller reports them.
- **Right** — LQ shows packet reception, SNR shows signal relative to noise, and RSSI shows received power in dBm. These describe the control link. DJI video quality is separate.
- **Footer** — RF packet rate, yaw rate and transmitter power. Missing values appear as dashes.

### Match the camera angle

| Level · camera 0° | Level · camera +25° | Nose down 25° · camera +25° |
| :---: | :---: | :---: |
| ![Horizon centered on gold wings](Preview/level.png) | ![Horizon below the center with camera tilt applied](Preview/tilt.png) | ![Horizon centered while body pitch reads minus 25 degrees](Preview/tilteq.png) |

Set `CamTilt` to the upward angle of your camera mount, from 0° to 60°. In the middle image the quad is level, but the camera looks up. Pitch down by the same amount and the horizon returns to center. **P** and **R** keep showing airframe pitch and roll. Solis does not read the mount angle from the camera.

| Left bank · 30° | Nose up · 20° | Right bank · 30° |
| :---: | :---: | :---: |
| ![Left bank raises the left edge of the horizon](Preview/left.png) | ![Nose-up attitude moves the horizon down](Preview/up.png) | ![Right bank raises the right edge of the horizon](Preview/right.png) |

Turn on `Still` to freeze decorative motion while keeping attitude, values and alerts live.

## Alerts and signal loss

| Critical alerts | ATT LOST | TELEM LOST |
| :---: | :---: | :---: |
| ![Simulated failsafe with 3.25 V per cell and 34 percent LQ](Preview/crit.png) | ![Attitude missing while battery and link readings remain](Preview/att.png) | ![No live link data and no artificial horizon](Preview/bare.png) |

**ATT LOST** means the widget lacks usable attitude data. Other telemetry may still arrive. **TELEM LOST** means the widget no longer sees an active telemetry link. The night scene is decorative in both cases. **ARM --** means unknown. A failsafe indication alone cannot confirm GPS rescue.

| Alert | Default behavior | Setting |
| --- | --- | --- |
| Battery color | Amber at or below 3.50 V, red at or below 3.30 V per cell | `VWarn` 350 · `VCrit` 330 |
| LOW LINK | Amber at or below 70% LQ, red at or below 40% | `LQWarn` · `LQCrit` |
| Battery sound | Three beeps once after more than two continuous seconds below 3.40 V per cell | `BatAlarm` |

A brief voltage sag can turn the battery amber without sounding the alarm. The timer resets if voltage recovers to 3.40 V or telemetry goes stale. After the beeps, allow at least five seconds without a valid voltage reading between packs, or reload the widget to reset the alert. Solis sees the pack average and cannot identify the weakest cell. If auto-detection shows **SET CELLS**, enter the series count manually to enable cell alerts.

## Afterglow SIM

| Low throttle · 8% | Stick movement · 92% |
| :---: | :---: |
| ![Centered steering with low throttle at the runway](Preview/sim.png) | ![Both stick trails, throttle arc and numeric axis inputs](Preview/sim-turn.png) |

The left pad tracks yaw and throttle. The right tracks roll and pitch. Trails show recent stick movement, the center dial shows throttle, and the clock tracks the session. The skyline responds to local inputs, so game rates and dead zones can make the aircraft behave differently.

**To enter SIM**, select a model named exactly `SIM` with both RF modules off, no active link and LampTest off. Solis stays on the flight page if it cannot verify the RF state. Selecting USB Joystick (HID) alone will not switch views. [Set up a separate SIM model](#check-on-the-bench).

## Audio and LEDs

[Listen to Light Echo · 12 seconds](Preview/Chimes.wav) · [Compare all five ARM and DISARM pairs](Preview/Pairs.wav)

| SoliFX · ARM pairs | SoliFX · alerts | SoliLED · diagnostics |
| :---: | :---: | :---: |
| ![Ceramic, Boost, Arcade, Ratchet and Orbit](Preview/FXcheck.png) | ![Low battery selected for preview](Preview/BatteryCheck.png) | ![Six switches and optional decorative LED channel](Preview/LEDcheck.png) |

With the aircraft powered off, open **SYS → Tools** on the radio.

- **SoliFX** — Turn the wheel to choose a cue and press to play. Slots 01–05 preview paired sounds. Slots 06–10 cover low voltage, link events, SIM, startup and shutdown. Previewing leaves your saved `SoundSet` unchanged.
- **Flight sounds** — Set `SoundSet` to 1 Ceramic, 2 Boost, 3 Arcade, 4 Ratchet or 5 Orbit. ARM and DISARM follow recognized transitions in fresh flight-mode telemetry. Flipping a switch alone does not trigger them. `LinkSnd` enables connection cues. `NoChime` silences widget cues while leaving `BatAlarm` independent.
- **SoliLED** — The first six steps test SW1–SW6. Step seven checks the optional decorative channel. The pulse tests all available channels. RAW + CFS should total six if the firmware accepts every switch command.

### Check the SIM lights

Face the radio and hold the throttle steady. Sweep yaw slowly across the left stick. The coral highlight should slide **SW1 → SW2 → SW3** from left to right, with equal brightness at opposite ends. With yaw centered, SW2 is brightest and SW1 matches SW3. Raising throttle lifts all three without losing the moving highlight. SW4–SW6 keep their blue roll and pitch response.

**Power light** · On the [V12 board](https://github.com/EdgeTX/edgetx/blob/v2.12.6/radio/src/targets/hrs/v12/hal.h#L347-L371) the power/status GPIOs are separate from the RGB strip. [Lua channel 0](https://github.com/EdgeTX/edgetx/blob/v2.12.6/radio/src/lua/api_general.cpp#L2985-L3017) addresses an auxiliary strip slot. `AUX 0 OK` only confirms command acceptance. The green power indicator can stay green throughout the test.

### Startup and shutdown

| [Startup artwork](COPY/IMAGES/splash.png) | Holding SYS + MDL | Final firmware screen |
| :---: | :---: | :---: |
| ![Sunrise](COPY/IMAGES/splash.png) | ![Moon with countdown ring](Preview/PowerHold.png) | ![EdgeTX final power icon](Preview/PowerOff.png) |

Select **SYS → Themes → Solis → Set Active** for the colors shown here. During the [shutdown countdown](Preview/PowerMid.png), EdgeTX draws the power icon and progress ring over `/IMAGES/shutdown.png`. [EdgeTX 2.12.6](https://github.com/EdgeTX/edgetx/blob/v2.12.6/radio/src/gui/colorlcd/startup_shutdown.cpp#L165-L215) then clears the image and draws the power icon alone. A widget cannot replace that final frame. These are captures of the V12 simulator’s rendering functions.

If you only see the icon, check the exact file path, eject USB and restart. If your firmware offers **Power off delay**, select a non-instant delay to see the countdown. Keep power-off warnings enabled.

## Upgrade from 2.3

Disconnect the aircraft battery. Back up the radio. If you downloaded the small update, merge the three folders inside `COPY/` into the radio root. With the full package, merge `COPY/WIDGETS` and `COPY/SCRIPTS` into the drive root and copy only `COPY/IMAGES/shutdown.png` to `IMAGES/`. This keeps your startup image and sounds. Move old matching Solis `.luac` caches to your backup, leave the new `.lua` files in place, safely eject and restart. Check the light sequence on your SIM model.

## Install

1. Download **Solis-V12-v2.4-Community.zip** using the link above or use **Code → Download ZIP**. Extract the archive. Disconnect the aircraft battery and back up the radio, especially existing startup images and sounds.
2. Connect the radio using USB Storage (SD). Merge the contents of `COPY/` into the root of the radio drive. Keep unrelated files. Never replace entire directories. No firmware flash, model files or rebinding required.
3. Eject and restart. On your chosen model, open **UI Setup → Screen 1**. Choose one full-screen zone, hide the top bar, flight mode, sliders and trims, then select **Setup widgets → Solis**. Use one instance per model.
4. Set **Cells** to the actual series count. With propellers removed, power the aircraft and use **MDL → Telemetry → Discover new** until the sensors appear. Stop discovery. Verify voltage, attitude and flight mode before use.

| Folder in COPY | What it changes |
| --- | --- |
| WIDGETS | Solis dashboard and artwork |
| SCRIPTS | LED driver, LED test and sound player |
| SOUNDS | Widget cues and English system startup and shutdown sounds |
| IMAGES | Optional startup and shutdown images without a personal signature |
| THEMES | Optional system colors under SYS → Themes |

To preserve the stock startup experience, skip IMAGES and SOUNDS/en. For another voice language, back up its SYSTEM folder before copying hello.wav and bye.wav there. Keep the English files for the preview tool.

## Check on the bench

- **Attitude** · Start with CamTilt 0. Nose up should move the horizon down. With the right side lowered, the horizon should rise on the right. If pitch alone is reversed, toggle RawPitch and retest.
- **Audio** · With aircraft power off, open SYS → Tools → SoliFX. Start at low volume. SoundSet 1 uses Ceramic ARM. LinkSnd enables link cues. BatAlarm plays three beeps once after average cell voltage stays below 3.40 V for over two seconds. Visual thresholds are separate.
- **Lights** · Run SoliLED with the aircraft off. Check all six switches visually. If supported, enable Lua Override for both colors on each intended switch. Keep switch functions intact. Avoid running a second RGB driver. Set NoLED on to opt out.
- **SIM** · Duplicate a working model with Solis, name the copy SIM and turn off both RF modules on the copy only. Select it, then use USB Joystick (HID). USB alone does not trigger the view. Return to the original model for flight.

**Safety** · Keep flight controller and radio warnings enabled. Telemetry can lag or freeze. The night scene has no attitude information. ARM and failsafe indications depend on flight mode telemetry and cannot confirm GPS rescue. Do not use this display as your only flight reference.

**Rollback** · Disable custom LED functions, restore previous switch colors and theme, remove the widget from the screen and restore your backup. OPTIONAL contains previous audio only.

## Development

The Lua files under COPY are the runnable source. Edit them directly. To check SIM light mapping with Lua 5.3, run `lua tests/sim-led.lua` at the repository root. Run `python3 release.py` with Python 3.10+ to validate files and build both archives in dist. For changes, include radio model, firmware version and a simulator or bench test. Leave personal models, binding phrases, coordinates and radio backups out of reports.

## Credits and licensing

Solis derives from **V12FlightTest 1.1 by Lucas Weakley**. The [original MIT notice](COPY/WIDGETS/Solis/LICENSE.txt) is included in every installation. Solis code and original bundled art and audio use the [MIT license](LICENSE). Font notices for Inter and Space Grotesk are in [Licenses](Licenses). EdgeTX, Betaflight and ExpressLRS are separate projects.
