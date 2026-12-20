# Solis 4.1.3 Alpha + AfterGlow Simulator

**HelloRadioSky V12 Max · EdgeTX 2.12 · 320 × 240**

Check live telemetry, watch your stick inputs while flying on a PC, or race through Meridian on the radio itself.

| Flight dashboard | PC stick monitor | On-radio FPV simulator |
| :---: | :---: | :---: |
| ![Daybreak flight instruments](Preview/v413/flight-01.png) | ![Sakura responding to stick inputs](Preview/v413/sakura.gif) | ![Banking into a Meridian gate](Preview/v37/arcade.png) |
| Flight model · **Solis3** | `SIM` · **Solis3** | `ARCADE` · **GlowFly** |

[Installation](#installation) · [快速安裝](#快速安裝) · [Illustrated guide 中英圖解](Solis-AfterGlow-Quickstart.pdf) · [12 themes](#themes)

## Downloads

| Package | Includes |
| --- | --- |
| **[Complete system · 完整套件](https://github.com/ViVtor666/Solis-V12/releases/download/v4.1.3-alpha/Solis-AfterGlow-V12-4.1.3-Alpha-1.02.zip)** | Solis 4.1.3 Alpha + AfterGlow 1.02 Community |
| [Solis only · 儀表與 SIM](https://github.com/ViVtor666/Solis-V12/releases/download/v4.1.3-alpha/Solis-V12-v4.1.3-Alpha.zip) | Flight, GPS, summaries, SIM, sounds and artwork |
| [AfterGlow only · 機上模擬器](https://github.com/ViVtor666/Solis-V12/releases/download/v4.1.3-alpha/AfterGlow-Simulator-V12-v1.02-Community-Guide-4.1.3-Alpha.zip) | AfterGlow 1.02 Community with the updated guide |

[Release notes](https://github.com/ViVtor666/Solis-V12/releases/tag/v4.1.3-alpha) · [SHA-256](https://github.com/ViVtor666/Solis-V12/releases/download/v4.1.3-alpha/SHA256SUMS) · [Verify downloads](https://github.com/ViVtor666/Solis-V12/tree/main/downloads#verify-downloads) · [Desktop checks](CHECKS.txt)

## Solis

**New in 4.1.3 Alpha** · Six new themes bring the total to twelve. SIM now banks with roll, pans with yaw and changes speed with throttle. The flight dashboard keeps its full instrument layout. Each model saves its theme in **Widget Settings → Theme**. Keys **4** and **5** are free in Solis.

| Standby | GPS track · 2 | Flight summary · 3 |
| :---: | :---: | :---: |
| ![Lantern standby](Preview/v413/standby.png) | ![GPS track and home marker](Preview/v413/gps.png) | ![Cassini post-flight data](Preview/v413/summary.png) |
| **Flight warnings** | **Key guide · 6** | **In-flight help · 6** |
| ![Eclipse warning display](Preview/v413/alert.png) | ![Standby key guide](Preview/v413/guide.png) | ![Compact help over instruments](Preview/v413/compact.png) |

[Flight and SIM guide](SOLIS.md) · [飛行與 SIM 手冊](SOLIS.zh-TW.md) · [Sound pairs](Preview/Pairs.wav) · [Model tones](Preview/ModelTones.wav)

## Themes

These are the **SIM** views in menu order. [Compare all 12 standby, flight and SIM screens](SOLIS.md#themes). New widgets start on **01 Daybreak**. For Orbit after a 3.7 upgrade, choose **04**.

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

<details>
<summary>Solis Signature · Startup and shutdown screens</summary>

| Startup | Shutdown countdown |
| :---: | :---: |
| ![Signature sunrise](COPY/IMAGES/splash.png) | ![Simulated power countdown](Preview/v37/signature-countdown.png) |

Back up the two originals in `/IMAGES/` first. All themes share this [optional image pair](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/Solis-Signature-V12-IMAGES-HF1.zip).

</details>

## AfterGlow Simulator

Fly Sport or Whoop from five practice pads and race through 25 checkpoints. **1.02 Community** starts with all nine switch assignments empty. Set Arm and Reset on the ARCADE model.

| Turn into Twin A | Recover after impact | Start the next lap |
| :---: | :---: | :---: |
| ![Twin A](AfterGlow/Screens/AfterGlow-Twin.png) | ![Impact recovery](AfterGlow/Screens/AfterGlow-Impact.png) | ![Lap time](AfterGlow/Screens/AfterGlow-Lap.png) |

[Controls and flight guide](AfterGlow/README.md) · [自訂按鍵與飛行手冊](AfterGlow/zh-TW.md)

## Installation

1. Disconnect the aircraft battery and back up the SD card. Extract one ZIP and open `COPY`.
2. If upgrading Solis, move the old `/WIDGETS/Solis3/` to your backup first. Copy the selected folders into the SD root. Solis needs all of `WIDGETS/Solis3` (including `Art` and `Sky`) and `SOUNDS/SOLIS`. AfterGlow uses `WIDGETS/GlowFly`. The six EdgeTX menu themes and Signature images are optional.
3. Restart and add one full-screen widget per model. Keep **both RF modules off** and confirm no receiver link on the separate `SIM` and `ARCADE` models. Check flight telemetry on the bench before flying.

### 快速安裝

先讓飛機斷電並備份 SD 卡。升級 Solis 時先移走舊的 `WIDGETS/Solis3`，再將壓縮檔內 `COPY` 的對應資料夾合併到卡片根目錄。Solis 需完整複製 `WIDGETS/Solis3`（含 `Art` 和 `Sky`）及 `SOUNDS/SOLIS`，AfterGlow 需複製 `WIDGETS/GlowFly`。重開機後，實飛與 `SIM` 模型使用 **Solis3**，`ARCADE` 使用 **GlowFly**。兩個模擬模型都要關閉內外射頻，確認沒有接收機連線。各 Solis3 模型請到 **Widget Settings → Theme** 選主題。

---

Screenshots use simulated inputs. This Alpha has been tested on desktop Lua. V12 Max hardware testing is still pending.

Solis was developed with Astra 6.3 and builds on [V12FlightTest 1.1 by Lucas Weakley](COPY/WIDGETS/Solis3/LICENSE.txt). [MIT license](LICENSE) · [Font licenses](Licenses)

☕ If you enjoy Solis or AfterGlow, you can [buy me a coffee](https://buymeacoffee.com/vvic1327o) to support development.
