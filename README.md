# Solis for V12 Max

**A 320 × 240 FPV dashboard for EdgeTX** · v2.3 Light Echo · [繁體中文安裝指南](START-HERE.txt)

[**Download Solis v2.3 for V12 Max · 下載安裝包**](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/Solis-V12-v2.3-Community.zip) · [SHA-256](https://github.com/ViVtor666/Solis-V12/blob/main/downloads/SHA256SUMS)

| Flight | Afterglow SIM | No telemetry |
| :---: | :---: | :---: |
| ![Flight attitude, cell voltage and link](Preview/flight.png) | ![Stick monitor and city](Preview/sim.png) | ![Disconnected night view](Preview/bare.png) |

Solis puts attitude, pack voltage, link quality and flight mode on one screen. The simulator view shows both sticks over an animated runway. [Listen to the 12-second sound set](Preview/Chimes.wav) or [compare five ARM and DISARM pairs](Preview/Pairs.wav).

**Target** · HelloRadioSky V12 Max, EdgeTX color LCD, Betaflight and ExpressLRS 3.x telemetry. Tested in the EdgeTX Companion 2.12.6 V12 simulator. Physical LED mapping, speaker timing and manufacturer firmware support need verification on your radio. Independent community project.

## Install

1. Download **Solis-V12-v2.3-Community.zip** using the link above or use **Code → Download ZIP**. Extract the archive. Disconnect the aircraft battery and back up the radio, especially existing startup images and sounds.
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
- **Lights** · Run SoliLED with the aircraft off. Check all six switches and the logo visually. If supported, enable Lua Override for both colors on each intended switch. Keep switch functions intact. Avoid running a second RGB driver. Set NoLED on to opt out.
- **SIM** · Duplicate a working model with Solis, name the copy SIM and turn off both RF modules on the copy only. Select it, then use USB Joystick (HID). USB alone does not trigger the view. Return to the original model for flight.

**Safety** · Keep flight controller and radio warnings enabled. Telemetry can lag or freeze. The night scene has no attitude information. ARM and failsafe indications depend on flight mode telemetry and cannot confirm GPS rescue. Do not use this display as your only flight reference.

**Rollback** · Disable custom LED functions, restore previous switch colors and theme, remove the widget from the screen and restore your backup. OPTIONAL contains previous audio only.

## Development

The Lua files under COPY are the runnable source. Edit them directly. Run `python3 release.py` with Python 3.10+ to validate files and create a distribution in dist. For changes, include radio model, firmware version and a simulator or bench test. Leave personal models, binding phrases, coordinates and radio backups out of reports.

## Credits and licensing

Solis derives from **V12FlightTest 1.1 by Lucas Weakley**. The [original MIT notice](COPY/WIDGETS/Solis/LICENSE.txt) is included in every installation. Solis code and original bundled art and audio use the [MIT license](LICENSE). Font notices for Inter and Space Grotesk are in [Licenses](Licenses). EdgeTX, Betaflight and ExpressLRS are separate projects.
