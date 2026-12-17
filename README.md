# Solis for V12 Max

**A 320 × 240 FPV dashboard for EdgeTX** · v2.4.4 · [繁體中文安裝指南](START-HERE.txt)

| Choose your download | Package | Instructions |
| --- | --- | --- |
| First install or v2.3 and earlier · 完整版 | [**Solis v2.4.4 Community**](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/Solis-V12-v2.4.4-Community.zip) | [Install](#install) |
| v2.4 through v2.4.3 · 增量更新 | [**Update to v2.4.4**](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/Solis-V12-v2.4-to-v2.4.4.zip) | [Upgrade](#upgrade) |

[SHA-256 checksums](https://github.com/ViVtor666/Solis-V12/blob/main/downloads/SHA256SUMS) · [Earlier downloads](https://github.com/ViVtor666/Solis-V12/tree/main/downloads) · [Watch the 7-second preview](Preview/FirstLight.mp4) · [Hear both entry sounds](Preview/ModelTones.wav)

Solis brings a sunset attitude display, an animated stick monitor and a set of original sounds to the HelloRadioSky V12 Max. It runs as an EdgeTX widget. Your existing model, mixes and receiver binding stay in place.

[Install](#install) · [Arming](#arming-and-failsafe) · [Flight](#flight-dashboard) · [Alerts](#alerts-and-signal-loss) · [Simulator](#afterglow-sim) · [Audio and LEDs](#audio-and-leds) · [Bench checks](#check-on-the-bench)

| Flight | Afterglow SIM | Offline |
| :---: | :---: | :---: |
| ![Seeker 3 banked right at sunset](Preview/flight.png) | ![Mode 2 sticks over the runway](Preview/sim.png) | ![Night landscape with TELEM LOST](Preview/bare.png) |

**Compatibility** · 320 × 240 color screen, Betaflight and ExpressLRS 3.x telemetry. Screenshots show simulated inputs in EdgeTX Companion 2.12.6 for V12. Physical LED mapping, speaker timing and firmware support can vary. Independent community project.

## Arming and failsafe

**New in v2.4.4** · The center tile shows whether Betaflight reports an arming block. The lower left tile adds context. These V12 simulator captures use injected flight modes and stick positions.

| Flight controller blocks arming | ARM requested with throttle raised | Flight controller reports failsafe |
| :---: | :---: | :---: |
| ![Amber ARM BLOCK with normal throttle](Preview/ArmBlock.png) | ![ARM BLOCK and THR HIGH](Preview/ThrHigh.png) | ![Red FAILSAFE and unknown arm state](Preview/Failsafe.png) |
| **Legacy disarm indication** | **GPS Rescue unavailable** | **Return mode** |
| ![Legacy STAB* and a local high throttle hint](Preview/Legacy.png) | ![Amber NO RESCUE](Preview/RescueOff.png) | ![RTH mode reported while armed](Preview/GPSRescue.png) |

| What the radio receives | What Solis shows |
| --- | --- |
| A recognized disarmed mode ending in `!`, such as `ANGL!` | **ARM BLOCK**. The flight controller can report this even before an ARM attempt. Check the goggles’ Betaflight OSD Warnings for the specific cause. |
| Disarmed mode, ARM channel high and throttle above roughly 5% of stick travel | **THR HIGH** is a local check. With `!` it can appear immediately. With legacy `*`, Solis first needs to see an ARM rising edge with raised throttle and at least 0.30 s still disarmed. |
| `!FS!`, `!FS!*`, `!FS!!` or `!FS!?` | **FAILSAFE** and **ARM --**. A configured failsafe switch can also send this message on the ground. The message alone does not identify the procedure or motor state. |
| `AIR?` or another supported mode with `?` | **NO RESCUE**. Betaflight reports GPS Rescue unavailable. |
| `RTH` | **RTH**. A manual return and automatic GPS Rescue can produce the same text. |
| Low link quality, missing telemetry or unrecognized FM | **LOW LINK**, **TELEM LOST** or **MODE --**, respectively. None confirms failsafe. |

**If ARM is refused on the ground**, turn ARM off first, then lower the throttle and check the OSD. A high throttle channel, a USB configuration session, an unmet prearm condition or another interlock can block arming. The radio cannot read Betaflight’s exact `min_check` or the flags from FM.

**ArmCH** defaults to **0** for CH5 / AUX1. Choose 1–16 for another active-high ARM channel or **−1** to disable the local hint. The hint assumes a conventional low-to-high throttle stick and checks the radio’s output against its midpoint. It cannot account for custom curves, interlocks or reversed inputs. It never changes a channel, arms the aircraft or triggers the ARM sound.

**Signal loss** can interrupt telemetry before any failsafe message arrives. Brief Stage 1 loss may leave the mode unchanged. Drop, Land and Kill can produce the same `!FS!` text if the return link survives. Solis holds the previous FM for up to 0.90 s after the last fresh read only while the sensor remains valid and the link stays up. Missing or invalid FM clears the indication. Keep radio and flight controller warnings enabled.

**Lights** · Amber near the speaker accompanies an arming block or widget throttle hint. Amber at the outer ends indicates unavailable rescue. Link and battery warnings take priority over amber advisories. A confirmed failsafe takes priority over both. The standalone RGB LED special function reads FM independently and does not check the sticks.

**Bench preview** · With the aircraft powered off, assign an unused source to `LampTest` and activate it. Look for **TEST** and red **FAILSAFE**. The widget also tests its own LED output if enabled. Clear the assignment afterwards. This tests the display only. Never trigger a real failsafe in flight to check the widget.

References · [Betaflight 2025.12.5 CRSF messages](https://github.com/betaflight/betaflight/blob/2025.12.5/src/main/telemetry/crsf.c#L450-L488) · [4.5.3 legacy messages](https://github.com/betaflight/betaflight/blob/4.5.3/src/main/telemetry/crsf.c#L378-L408) · [Failsafe procedures](https://github.com/betaflight/betaflight/blob/2025.12.5/src/main/flight/failsafe.c#L260-L338) · [Arming checks](https://betaflight.com/docs/wiki/guides/current/Arming-Sequence-And-Safety)

## First Light · v2.4.3

Choose a model and listen for two notes. Two rising notes identify SIM. Two falling notes identify a flight model, even when switching between flight models. The cue plays when the selected model’s Solis page first appears. Plugging in USB alone won’t replay it.

| SIM · 0.288 s | Flight · 0.326 s | Preview both |
| :---: | :---: | :---: |
| [![SIM with runway and stick positions](Preview/sim.png)](COPY/SOUNDS/SOLIS/ssim.wav) | [![Offline flight page at night](Preview/bare.png)](COPY/SOUNDS/SOLIS/smodel.wav) | [![SoliFX slot 08 SIM and Model](Preview/ModelTones.png)](Preview/ModelTones.wav) |

- **SIM lights** start at the speaker and sweep outward over about 1.15 seconds, blending into the live sticks. Equal pitch deflections up and down now give the same brightness at a fixed roll and animation phase. Idle updates are limited to 10 Hz after the sweep.
- **Flight lights** show a 2.75-second sunrise when the aircraft is offline. Live telemetry takes priority. The [video](Preview/FirstLight.mp4) visualizes the six LED outputs from the V12 simulator.
- **Audio** skips the entry cue while armed, during an arming block, high throttle advisory or failsafe, or when a battery, link or lamp-test warning is active. Set `NoChime` to silence the widget’s entry and event sounds. The separate battery alarm still follows `BatAlarm`. The Ceramic ARM sound and Light Echo startup melody are unchanged.

> [!IMPORTANT]
> **Known issue · startup LEDs** — The six keys may flash red or purple during the EdgeTX splash or a startup warning, before Solis controls them. This has been observed on a V12 Max with EdgeTX 2.12.6. Setting both colors to black did **not** reliably stop it. [How to adjust the colors](#startup-leds)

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

[Hear Light Echo, both entry tones and alerts · 12 seconds](Preview/Chimes.wav) · [Compare all five ARM and DISARM pairs](Preview/Pairs.wav)

| SoliFX · ARM pairs | SoliFX · alerts | SoliLED · diagnostics |
| :---: | :---: | :---: |
| ![Ceramic, Boost, Arcade, Ratchet and Orbit](Preview/FXcheck.png) | ![Low battery selected for preview](Preview/BatteryCheck.png) | ![Six switches and optional decorative LED channel](Preview/LEDcheck.png) |

With the aircraft powered off, open **SYS → Tools** on the radio.

- **SoliFX** — Turn the wheel to choose a cue and press to play. Slots 01–05 preview paired sounds. Slot [06](Preview/BatteryCheck.png) plays the battery warning. Slot 07 plays link events. Slot **08 SIM / Model** plays both entry cues in order. Slots 09 and 10 play startup and shutdown. Previewing leaves your saved `SoundSet` unchanged.
- **Flight sounds** — Set `SoundSet` to 1 Ceramic, 2 Boost, 3 Arcade, 4 Ratchet or 5 Orbit. ARM and DISARM follow recognized transitions in fresh flight-mode telemetry. Flipping a switch alone does not trigger them. `LinkSnd` enables connection cues. `NoChime` silences widget cues while leaving `BatAlarm` independent.
- **SoliLED** — The first six steps test SW1–SW6. Step seven checks the optional decorative channel. The pulse tests all available channels. RAW + CFS should total six if the firmware accepts every switch command.

### Check the SIM lights

Face the radio and hold the throttle steady. Sweep yaw slowly across the left stick. The coral highlight should slide **SW1 → SW2 → SW3** from left to right, with equal brightness at opposite ends. With yaw centered, SW2 is brightest and SW1 matches SW3. Raising throttle lifts all three without losing the moving highlight. Move roll left to right and check that the blue highlight moves from SW4 through SW5 to SW6. Center roll and compare full forward and back pitch. Both ends should be equally bright. A slow pulse near neutral is intentional.

### Startup LEDs

With the aircraft off, check the active model under **MDL → Model Setup → Customizable Switches**. Record the original settings. Choose the ON and OFF colors you prefer for SW1–SW6. Enable both **Lua Override** options for keys you want Solis to control. Keep any safety-critical indicators visible. Leave switch type, groups, startup state and control assignments alone. Repeat for each model as needed.

These settings change the underlying switch colors. They cannot guarantee a dark boot. The exact cause of the early flashing is still open. Leave startup warnings enabled. If the lights settle when the dashboard appears, no further change is required. If flashing continues on the dashboard or during HID use, check for duplicate RGB scripts in Special Functions and Global Functions, then run SoliLED with the aircraft off. Use one LED driver at a time.

**Power light** · On the [V12 board](https://github.com/EdgeTX/edgetx/blob/v2.12.6/radio/src/targets/hrs/v12/hal.h#L347-L371) the power/status GPIOs are separate from the RGB strip. [Lua channel 0](https://github.com/EdgeTX/edgetx/blob/v2.12.6/radio/src/lua/api_general.cpp#L2985-L3017) addresses an auxiliary strip slot. `AUX 0 OK` only confirms command acceptance. The green power indicator can stay green throughout the test.

### Startup and shutdown

| [Startup artwork](COPY/IMAGES/splash.png) | Holding SYS + MDL | Final firmware screen |
| :---: | :---: | :---: |
| ![Sunrise](COPY/IMAGES/splash.png) | ![Moon with countdown ring](Preview/PowerHold.png) | ![EdgeTX final power icon](Preview/PowerOff.png) |

Select **SYS → Themes → Solis → Set Active** for the colors shown here. During the [shutdown countdown](Preview/PowerMid.png), the V12 simulator draws the power icon and progress ring over `/IMAGES/shutdown.png`. [EdgeTX 2.12.6](https://github.com/EdgeTX/edgetx/blob/v2.12.6/radio/src/gui/colorlcd/startup_shutdown.cpp#L165-L215) then clears the image and draws the power icon alone. A widget cannot replace that final frame.

Some radios may only show the power icon. Check the exact file path, eject USB and restart. If your firmware offers **Power off delay**, select a non-instant delay to see the countdown. Keep power-off warnings enabled.

## Upgrade

1. Disconnect the aircraft battery. Back up the radio files and any edits to `BRIGHT` or `CELLS` in the LED script. Use **USB Storage (SD)**. Leave the `EDGETX_UF2` drive alone.
2. From **v2.4 through v2.4.3**, extract the update ZIP. Merge the three folders inside `COPY/` into the radio’s root. The update includes the widget, LED driver, SoliFX and both entry tones. From v2.4.3 only `WIDGETS/Solis/main.lua` and `SCRIPTS/RGBLED/solis.lua` have changed on the radio. Your theme, splash, system sounds and ARM pairs stay in place.
3. Move any old `main.luac`, `solis.luac` and `SoliFX.luac` next to the updated scripts into your backup. Keep the new `.lua` files. Reapply personal LED settings if needed, safely eject and restart.
4. Test **SYS → Tools → SoliFX → 08 SIM / Model**, then exit the tool and switch models. Use one full-screen Solis widget per model. Check the [six lights](#check-the-sim-lights).

For **v2.3 or earlier**, follow the full install below. To roll back an update, restore your own backup and remove `SOUNDS/SOLIS/smodel.wav` if the previous version did not have it.

## Install

1. Download **Solis-V12-v2.4.4-Community.zip** using the link above or use **Code → Download ZIP**. Extract the archive. Disconnect the aircraft battery and back up the radio, especially existing startup images and sounds.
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

The Lua files under COPY are the runnable source. Edit them directly. Run these checks from the repository root with Lua 5.3 or 5.4 and Python 3.10+.

```sh
lua tests/sim-led.lua
lua tests/model-cues.lua
lua tests/failsafe.lua
python3 release.py
```

The Lua tests use mock inputs. The build checks the WAV files and previews, then writes the full package, update and checksums to `dist/`. See [test notes](CHECKS.txt) for simulator coverage and hardware limitations. For changes, include radio model, firmware version and a simulator or bench test. Leave personal models, binding phrases, coordinates and radio backups out of reports.

## Credits and licensing

Solis derives from **V12FlightTest 1.1 by Lucas Weakley**. The [original MIT notice](COPY/WIDGETS/Solis/LICENSE.txt) is included in every installation. Solis code and original bundled art and audio use the [MIT license](LICENSE). Font notices for Inter and Space Grotesk are in [Licenses](Licenses). EdgeTX, Betaflight and ExpressLRS are separate projects.
