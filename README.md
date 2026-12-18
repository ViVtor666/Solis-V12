# Solis + AfterGlow Simulator

**HelloRadioSky V12 Max · EdgeTX · 320 × 240**  
Fly with the Solis dashboard, check sticks in a PC simulator, or race the Meridian circuit directly on the radio. Switch between the three using your model list.

[繁體中文快速安裝](#快速安裝) · [Illustrated quick start / 中英圖解](Solis-AfterGlow-Quickstart.pdf) · [Solis manual](SOLIS.md) · [AfterGlow manual](AfterGlow/README.md) · [賽道圖](AfterGlow/Meridian.png)

| Flight · Solis | USB stick monitor · Solis | On-radio FPV · AfterGlow |
| :---: | :---: | :---: |
| ![Solis showing bank angle, battery and link quality](Preview/flight.png) | ![Solis tracing the pilot's two sticks](Preview/sim-turn.png) | ![AfterGlow banking toward Twin A on Meridian](AfterGlow/Screens/AfterGlow-Twin.png) |
| Your existing flight model | Model named `SIM` | Model named `ARCADE` |
| Widget **Solis** | Widget **Solis** | Widget **GlowFly** |

## Downloads

| Choose one ZIP | What you get |
| --- | --- |
| [**Complete system · 完整套件**](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/Solis-AfterGlow-V12-2.4.4-1.00.zip) | Solis 2.4.4 + AfterGlow Simulator 1.00, one merged `COPY/` folder, both manuals and the quick start |
| [**Solis 2.4.4 · 儀表板單獨下載**](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/Solis-V12-v2.4.4-Community.zip) | Flight telemetry, SIM stick monitor, sounds, theme and lighting tools |
| [**AfterGlow Simulator 1.00 · 模擬器單獨下載**](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/AfterGlow-Simulator-V12-v1.00-Community.zip) | Offline simulator, custom controls, onboard sounds and LEDs, course map and optional blank ARCADE template |

[SHA-256](https://github.com/ViVtor666/Solis-V12/blob/main/downloads/SHA256SUMS) · [Earlier builds](https://github.com/ViVtor666/Solis-V12/tree/main/downloads) · [Solis 2.4–2.4.3 update](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/Solis-V12-v2.4-to-v2.4.4.zip)

Already running Solis 2.4.4? Add **AfterGlow alone** to keep your startup files and customized scripts intact. Both components work independently. The Solis page called *Afterglow SIM* in older guides is the USB stick monitor. Choose **ARCADE → GlowFly** to fly on the radio.

## Install

1. Power off the aircraft and back up the SD card. Unzip one package. Choose **USB Storage (SD)** on the radio. Merge the **contents** of `COPY/` into the drive root, preserving unrelated files. Skip `IMAGES/` and `SOUNDS/en/` to keep your startup artwork and English system sounds. Leave `EDGETX_UF2` alone. Eject and restart.
2. **Solis** · On your existing flight model, set up one full-screen **Solis** widget, set `Cells` and check the [telemetry and alerts](SOLIS.md#install). For the USB stick monitor, use a separate **SIM** model with internal and external RF off. [SIM setup](SOLIS.md#afterglow-sim)
3. **AfterGlow** · Create a blank model named **ARCADE**. Turn both RF modules **OFF** and verify there is no receiver link. Choose a 1×1 layout, hide the top bar, trims, sliders and flight mode, then select **Setup widgets → GlowFly**. A PC and a receiver are unnecessary. Use only one LED driver on ARCADE.
4. Set **Arm** via **Widget settings**. Lower throttle, center the right stick and wait for **ARM AIR** or **ARM ANGLE** before engaging your chosen switch. [Bind all nine controls](AfterGlow/README.md#controls) · [Troubleshooting](AfterGlow/README.md#troubleshooting)

> **Keep your existing ARCADE layout.** Back up the old `WIDGETS/GlowFly` directory and replace just that directory with the eight Lua files from this release. Keep your model and widget in place. Do not import the blank template over an existing model. Cleared bindings now stay clear.

## AfterGlow Simulator 1.00

| 1 · Choose a switch | 2 · Take off | 3 · Follow the route |
| :---: | :---: | :---: |
| ![First-run setup with the Arm instruction](AfterGlow/Screens/AfterGlow-Setup.png) | ![ARM ANGLE with centered sticks at GATES](AfterGlow/Screens/AfterGlow-Angle.png) | ![Gate 2 at eight metres with the timer running](AfterGlow/Screens/AfterGlow-Gate.png) |
| New layouts start blank. Hold the wheel, release at the outline and press again. | ANGLE self-levels. Hold about 24% for Sport or 32% for Whoop in level flight. | The gold marker points to the next cue. The cyan line follows the ground. |

| Impact · keep flying | Inverted · recover | Finish · beat your time |
| :---: | :---: | :---: |
| ![HIT ARMED after a crossbar strike](AfterGlow/Screens/AfterGlow-Impact.png) | ![Inverted quad ready for a Turtle stick pulse](AfterGlow/Screens/AfterGlow-Turtle.png) | ![Personal best and a fresh lap underway](AfterGlow/Screens/AfterGlow-Lap.png) |
| A hit leaves the controls live. Level out and catch the drop. | Disarm and settle before [Turtle recovery](AfterGlow/README.md#recovery). | Cross all 25 checkpoints and return through gate 01. The example is a scripted lap. |

[Meridian circuit map](AfterGlow/Meridian.png) · [Airframes, rates and Gravity physics](AfterGlow/README.md#airframes) · [Turtle walkthrough](AfterGlow/README.md#recovery) · [Release notes](AfterGlow/README.md#release-notes)

## 快速安裝

1. 飛機先斷電，備份 SD 卡。上方三包選一包即可。解壓縮後選 **USB Storage (SD)**，把 `COPY/` **裡面**的資料夾合併到磁碟根目錄，保留原有檔案。想沿用開關機圖片及英文系統音效，可略過 `IMAGES/` 與 `SOUNDS/en/`。安全退出後重新開機。
2. **實飛**用原本的模型加上 **Solis**。**電腦模擬器**用獨立的 **SIM** 模型加上 **Solis**，內外 RF 都關閉。[Solis 繁中手冊](START-HERE.txt)
3. **直接在遙控器玩**請建立空白 **ARCADE** 模型，確認內外 RF 都關閉、接收機未連線。首頁選 1×1 全螢幕，隱藏頂列、微調、滑桿和飛行模式，加入 **GlowFly**。這個模型只留一套燈效。
4. 長按滾輪到出現外框，放開再短按，進入 **Widget settings**。選 `Arm`，撥到想用的位置，確認後按 RTN。收油到底、右桿回中，等 **ARM AIR** 或 **ARM ANGLE** 出現再解鎖。新安裝的九個開關皆為空白。[所有綁定、起飛和翻機圖解](AfterGlow/zh-TW.md)
5. 已裝 Solis 2.4.4 的人只需下載 AfterGlow。已有個人版 ARCADE 的人只換 `WIDGETS/GlowFly/`，保留模型和 Widget。切回實飛前，先確認目前模型及開關狀態。

## Verification and credits

Target hardware is the V12 Max with EdgeTX 2.12.6. Solis images use Companion inputs. AfterGlow images show the Lua widget running with scripted inputs on a simulated LCD. Font rendering, switch directions, sound, lights and frame rate can differ on hardware. The community bindings have been tested on desktop Lua. Hardware validation is still pending.

[Get the repository source](https://github.com/ViVtor666/Solis-V12). Run the following from the repository root with Lua 5.3 or 5.4 and Python 3.10+. The radio receives only the files inside `COPY/`.

```sh
lua tests/sim-led.lua
lua tests/model-cues.lua
lua tests/failsafe.lua
(cd COPY && lua ../AfterGlow/TESTS/run.lua)
python3 release.py
```

[Source for Solis](COPY/WIDGETS/Solis) · [Source for AfterGlow](COPY/WIDGETS/GlowFly) · [Solis test notes](CHECKS.txt) · [License](LICENSE) · [Font notices](Licenses)

Solis derives from V12FlightTest 1.1 by Lucas Weakley. AfterGlow uses the Solis lighting sequence and its own synthesized motor sound. This independent community project is unaffiliated with the radio and firmware vendors. When reporting problems, include the radio, firmware, visible prompt and steps to reproduce. Keep personal models and receiver binding data private.
