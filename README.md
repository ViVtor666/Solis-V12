# Solis 4.3.1 Alpha + AfterGlow 1.12 Alpha

**HelloRadioSky V12 Max · EdgeTX 2.12 · 320 × 240**

Review an entire battery, search for a downed quad, or fly through a rooftop opening on the radio.

| Flight dashboard | PC stick monitor | On-radio FPV simulator |
| :---: | :---: | :---: |
| ![Daybreak flight instruments](Preview/v413/flight-01.png) | ![Sakura responding to stick inputs](Preview/v413/sakura.gif) | ![Banking toward the Atrium](Preview/v431/afterglow.png) |
| Flight model · **Solis3** | `SIM` · **Solis3** | `ARCADE` · **GlowFly** |

[Installation](#installation) · [快速安裝](#快速安裝) · [Illustrated guide 中英圖解](Solis-AfterGlow-Quickstart.pdf) · [12 themes](#themes)

## Downloads

| Package | Includes |
| --- | --- |
| **[Complete system · 完整套件](https://github.com/ViVtor666/Solis-V12/releases/download/v4.3.1-alpha/Solis-AfterGlow-V12-4.3.1-Alpha-1.12.zip)** | Both widgets, artwork, sounds and the illustrated guide |
| [Solis only · 儀表與 SIM](https://github.com/ViVtor666/Solis-V12/releases/download/v4.3.1-alpha/Solis-V12-v4.3.1-Alpha.zip) | Solis 4.3.1 Alpha · flight instruments, ground tools and 12 themes |
| [AfterGlow only · 遙控器模擬器](https://github.com/ViVtor666/Solis-V12/releases/download/v4.3.1-alpha/AfterGlow-Simulator-V12-v1.12-Community.zip) | AfterGlow 1.12 Alpha · Community controls, Meridian and South Works |

[Release notes](https://github.com/ViVtor666/Solis-V12/releases/tag/v4.3.1-alpha) · [SHA-256](https://github.com/ViVtor666/Solis-V12/releases/download/v4.3.1-alpha/SHA256SUMS) · [Verify downloads](https://github.com/ViVtor666/Solis-V12/tree/main/downloads#verify-downloads) · [Desktop checks](CHECKS.txt)

## Solis · after landing

| 3 · Flight Summary | 4 · Quad Finder | 5 · Link Check |
| :---: | :---: | :---: |
| ![Two arms on one pack, average link quality and GPS peaks](Preview/v431/summary.png) | ![Rising signal on the eight-second trace](Preview/v431/finder.png) | ![Live link quality, RSSI and transmit power](Preview/v431/link.png) |
| **3 → 2 · Pack trail** | **Last GPS fix** | **Flight history** |
| ![Separate paths from two flights](Preview/v431/trail.png) | ![Last recorded coordinates after loss](Preview/v431/lost.png) | ![Final 30 seconds of link data](Preview/v431/flight.png) |

- **3 · Flight Summary** tracks a pack from first usable telemetry to the last sample, including re-arms. Compare pack time with armed time, average LQ and GPS peaks. Press **2** from the summary to see each flight on one map. Review before swapping packs or restarting. Pack changes are inferred and the record lives in memory.
- **4 · Quad Finder** shows eight seconds of signal history. Walk a few steps with the radio held steady, compare the trend and press **4** again to toggle the search tone. After signal loss, check the last recorded flight position and its age. Signal strength alone gives no bearing or distance.
- **5 · Link Check** aligns LQ, RSSI and transmit power over 30 seconds. After a confirmed disarm, press **5** again to switch between **FLIGHT** and **LIVE**. Red **LOSS** marks an observed interruption or zero LQ. Amber **GAP** marks missing samples. Neither proves a failsafe.

Use Finder and Link Check on the ground with the aircraft disarmed. Check existing mixes and special functions on keys **4** and **5** first. Solis reads these switches without blocking their other actions.

| 2 · Live GPS | 6 · Page guide | 6 · In-flight help |
| :---: | :---: | :---: |
| ![Current ground speed, relative altitude and Home](Preview/v431/gps.png) | ![Quick keys and Finder tips](Preview/v431/guide.png) | ![Compact in-flight key guide](Preview/v431/compact.png) |

**1** returns home. **2** during flight shows current ground speed and the current flight’s Home. **3 → 2** after landing shows pack peaks. Missing sensor values appear as dashes.

[Flight and SIM guide](SOLIS.md) · [飛行與 SIM 手冊](SOLIS.zh-TW.md) · [Sound pairs](Preview/Pairs.wav) · [Model tones](Preview/ModelTones.wav)

## AfterGlow · South Works

Fly between the **POLES**, dive through the roof at **TWINS**, then line up a doorway inside **LOFT**. **ATRIUM** completes the four new starts. Choose from nine practice pads or race Meridian’s 25 checkpoints.

| POLES | TWINS | LOFT |
| :---: | :---: | :---: |
| ![Banked slalom through the poles](Preview/v431/poles.png) | ![Rooftop entries at Twins](Preview/v431/twins.png) | ![A scored doorway in Loft](Preview/v431/loft.png) |

| Tuning | SPORT · 5-inch freestyle |
| :---: | --- |
| ![Tuning with FALL 160 and CUT 100](Preview/v431/tuning.png) | A quick throttle punch gives lift. **CUT 100** shortens the climb after you chop throttle. **FALL 160** controls the descent. Stronger low-speed braking helps line up a gap while fast passes carry more momentum. |

**Community controls** start with nine unassigned switches. Set **Arm** and **Reset** first. At a pad, disarm, exit CrashFlip and lower throttle fully. Press **Pause** to open Tuning, **Tune** to select a row, **Prev / Next** to adjust and **Reset** to restore that row. **Pause** closes the menu. Trims last for the session.

[Controls and flight guide](AfterGlow/README.md) · [自訂按鍵與飛行手冊](AfterGlow/zh-TW.md)

## Themes

<details>
<summary>All 12 SIM scenes in menu order</summary>

[Compare all 12 standby, flight and SIM screens](SOLIS.md#themes). New widgets start on **01 Daybreak**. Select **Widget Settings → Theme** separately on each model.

| 01 · Daybreak | 02 · Aurora | 03 · Eclipse |
| :---: | :---: | :---: |
| ![Daybreak SIM](Preview/v413/sim-01.png) | ![Aurora SIM](Preview/v413/sim-02.png) | ![Eclipse SIM](Preview/v413/sim-03.png) |

| 04 · Orbit | 05 · Apex | 06 · Canopy |
| :---: | :---: | :---: |
| ![Orbit SIM](Preview/v413/sim-04.png) | ![Apex SIM](Preview/v413/sim-05.png) | ![Canopy SIM](Preview/v413/sim-06.png) |

| 07 · Lantern | 08 · Sakura | 09 · Route 66 |
| :---: | :---: | :---: |
| ![Lantern SIM](Preview/v413/sim-07.png) | ![Sakura SIM](Preview/v413/sim-08.png) | ![Route 66 SIM](Preview/v413/sim-09.png) |

| 10 · Cappadocia | 11 · Cassini | 12 · Powder |
| :---: | :---: | :---: |
| ![Cappadocia SIM](Preview/v413/sim-10.png) | ![Cassini SIM](Preview/v413/sim-11.png) | ![Powder SIM](Preview/v413/sim-12.png) |

</details>

<details>
<summary>Solis Signature · Startup and shutdown screens</summary>

| Startup | Shutdown countdown |
| :---: | :---: |
| ![Signature sunrise](COPY/IMAGES/splash.png) | ![Simulated power countdown](Preview/v37/signature-countdown.png) |

Back up the two originals in `/IMAGES/` first. All themes share this [optional image pair](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/Solis-Signature-V12-IMAGES-HF1.zip).

</details>

## Installation

1. Disconnect the aircraft battery and back up the SD card. Extract one ZIP and open `COPY`.
2. If upgrading Solis, back up and replace the entire `/WIDGETS/Solis3/` folder, including the new `scope.lua`. Copy the selected folders into the SD root. Solis needs all of `WIDGETS/Solis3` (including `Art` and `Sky`) and `SOUNDS/SOLIS`. Replace all eight files in `WIDGETS/GlowFly` for AfterGlow. The six EdgeTX menu themes and Signature images are optional.
3. Restart and add one full-screen widget per model. Keep **both RF modules off** and confirm no receiver link on the separate `SIM` and `ARCADE` models. Check flight telemetry on the bench before flying.

### 快速安裝

先讓飛機斷電並備份 SD 卡。升級 Solis 時先移走舊的 `WIDGETS/Solis3`，再將壓縮檔內 `COPY` 的對應資料夾合併到卡片根目錄。Solis 需完整複製 `WIDGETS/Solis3`（含 `Art` 和 `Sky`）及 `SOUNDS/SOLIS`，AfterGlow 需複製 `WIDGETS/GlowFly`。重開機後，實飛與 `SIM` 模型使用 **Solis3**，`ARCADE` 使用 **GlowFly**。兩個模擬模型都要關閉內外射頻，確認沒有接收機連線。各 Solis3 模型請到 **Widget Settings → Theme** 選主題。

**Solis** 升級請確認含有 `scope.lua`，並檢查 4、5 鍵原有的混控與特殊功能。按 **3** 回看整顆電池，再按 **2** 看多次起降的航跡。落地且確認 ARM 已關閉後，按 **4** 用訊號趨勢找機，按 **5** 看最近 30 秒的訊號紀錄，按 **6** 查看說明。

**AfterGlow** 公開版的九個按鍵預設留空。先綁定 Arm 和 Reset，再設定 Pause、Tune、Prev 和 Next。於起飛點關閉 ARM 和 CrashFlip、油門收到底，按 Pause 進入調校。CUT 控制收油後剩餘的上衝，FALL 控制下墜。

---

Screenshots use simulated inputs and telemetry. This Alpha has been tested on desktop Lua. V12 Max hardware testing is still pending.

Solis was developed with Astra 6.3 and builds on [V12FlightTest 1.1 by Lucas Weakley](COPY/WIDGETS/Solis3/LICENSE.txt). [MIT license](LICENSE) · [Font licenses](Licenses)

☕ If you enjoy Solis or AfterGlow, you can [buy me a coffee](https://buymeacoffee.com/vvic1327o) to support development.
