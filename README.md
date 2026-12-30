# Solis 4.3.1 Alpha + AfterGlow Arcade 2.5 Alpha

**HelloRadioSky V12 Max · EdgeTX 2.12 · 320 × 240 · V12 Max Personal**

## Downloads

| Choose one · 擇一下載 | Contents · 內容 |
| --- | --- |
| **[Keep my screens · 保留原開關機畫面](https://github.com/ViVtor666/Solis-V12/archive/refs/heads/dist-v431-arcade25-no-screens.zip)** | Solis + Arcade + sounds + optional themes. No `COPY/IMAGES` folder. |
| [Solis Signature · 含開關機畫面](https://github.com/ViVtor666/Solis-V12/archive/refs/heads/dist-v431-arcade25-signature.zip) | Same system with `splash.png` and `shutdown.png`. Back up both originals before copying. |
| [Arcade only · 僅安裝遊戲](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/AfterGlow-Arcade-2.5-Alpha-V12-Max.zip) | GlowArc with all 45 stages and the FPV simulator. No change to your dashboard or screens. |

**Blade Circuit · Redline** has 15 races. **Neon Drift · Night Shift** adds 15 courier jobs. **Sky Lance · Dead Air** has 15 air operations with captioned radio calls. The launcher also includes AfterGlow FPV 1.12 Personal. [Controls and campaign guides · 操作與關卡](https://github.com/ViVtor666/Solis-V12/tree/main/Arcade)

1. Disconnect the aircraft battery. Back up the SD card, including GlowArc saves. Open the extracted folder and locate `COPY`. For either system pack install `WIDGETS/Solis3` and `SOUNDS/SOLIS`. Menu themes are optional. Only Signature provides replacement power screens.
2. Move any old `WIDGETS/GlowArc` to the backup. Install the entire new `WIDGETS/GlowArc` and restore only your `.dat` saves and calibration. Use **GlowArc** on a separate model named **ARCADE** with both RF modules off and no receiver link. Use **Solis3** on flight and SIM models. Verify telemetry on the bench before flying.
3. These are Personal switch presets. Press **1/2** to choose a title, **6** to start and **5** to return. Select the separate GlowFly Community download below if you want the standalone FPV simulator with unassigned switches.

先將飛機斷電並備份 SD 卡。解壓後打開 `COPY`，完整包安裝 `WIDGETS/Solis3`、`SOUNDS/SOLIS` 與 `WIDGETS/GlowArc`。遊戲單獨包只需安裝 GlowArc。升級前先移走舊版資料夾，遊戲只搬回 `.dat` 存檔與校準檔。請使用獨立的 **ARCADE** 模型，關閉內外射頻並確認沒有接收機連線，重開機後加入全螢幕 **GlowArc**。這版使用 V12 Max 個人按鍵配置。保留原畫面版會沿用 SD 卡現有圖片，若先前裝過 Signature，恢復出廠畫面需自行還原原圖。

All 12 desktop suites passed under Lua 5.3 and 5.4. Physical V12 Max performance remains unverified. The two system ZIPs are distribution snapshots. The older Release below still contains GlowFly 1.12 Community.

## Solis and GlowFly Community 1.12 · Previous release

Review an entire battery, search for a downed quad, or fly through a rooftop opening on the radio.

| Flight dashboard | PC stick monitor | On-radio FPV simulator |
| :---: | :---: | :---: |
| ![Daybreak flight instruments](Preview/v413/flight-01.png) | ![Sakura responding to stick inputs](Preview/v413/sakura.gif) | ![Banking toward the Atrium](Preview/v431/afterglow.png) |
| Flight model · **Solis3** | `SIM` · **Solis3** | `ARCADE` · **GlowFly** |

[Installation](#installation) · [快速安裝](#快速安裝) · [Illustrated guide 中英圖解](Solis-AfterGlow-Quickstart.pdf) · [12 themes](#themes)

### Previous release downloads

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

These steps cover the older Community packages. For Arcade 2.5, use the [new installation steps](#downloads).

1. Disconnect the aircraft battery and back up the SD card. Extract one ZIP and open `COPY`.
2. If upgrading Solis, back up and replace the entire `/WIDGETS/Solis3/` folder, including the new `scope.lua`. Copy the selected folders into the SD root. Solis needs all of `WIDGETS/Solis3` (including `Art` and `Sky`) and `SOUNDS/SOLIS`. Replace all eight files in `WIDGETS/GlowFly` for AfterGlow. The six EdgeTX menu themes and Signature images are optional.
3. Restart and add one full-screen widget per model. Keep **both RF modules off** and confirm no receiver link on the separate `SIM` and `ARCADE` models. Check flight telemetry on the bench before flying.

### 快速安裝

以下步驟適用於舊版 Community。Arcade 2.5 請見[新版安裝](#downloads)。

先讓飛機斷電並備份 SD 卡。升級 Solis 時先移走舊的 `WIDGETS/Solis3`，再將壓縮檔內 `COPY` 的對應資料夾合併到卡片根目錄。Solis 需完整複製 `WIDGETS/Solis3`（含 `Art` 和 `Sky`）及 `SOUNDS/SOLIS`，AfterGlow 需複製 `WIDGETS/GlowFly`。重開機後，實飛與 `SIM` 模型使用 **Solis3**，`ARCADE` 使用 **GlowFly**。兩個模擬模型都要關閉內外射頻，確認沒有接收機連線。各 Solis3 模型請到 **Widget Settings → Theme** 選主題。

**Solis** 升級請確認含有 `scope.lua`，並檢查 4、5 鍵原有的混控與特殊功能。按 **3** 回看整顆電池，再按 **2** 看多次起降的航跡。落地且確認 ARM 已關閉後，按 **4** 用訊號趨勢找機，按 **5** 看最近 30 秒的訊號紀錄，按 **6** 查看說明。

**GlowFly 1.12 Community**的九個按鍵預設留空。先綁定 Arm 和 Reset，再設定 Pause、Tune、Prev 和 Next。於起飛點關閉 ARM 和 CrashFlip、油門收到底，按 Pause 進入調校。CUT 控制收油後剩餘的上衝，FALL 控制下墜。

---

Screenshots use simulated inputs and telemetry. This Alpha has been tested on desktop Lua. V12 Max hardware testing is still pending.

Solis was developed with Astra 6.3 and builds on [V12FlightTest 1.1 by Lucas Weakley](COPY/WIDGETS/Solis3/LICENSE.txt). [MIT license](LICENSE) · [Font licenses](Licenses)

☕ If you enjoy Solis or AfterGlow, you can [buy me a coffee](https://buymeacoffee.com/vvic1327o) to support development.
