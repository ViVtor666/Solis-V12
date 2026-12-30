# Solis 4.3.1 Alpha + AfterGlow Arcade 2.5 Alpha

**Signature · 含 Solis 開關機畫面**

Only copy `COPY/IMAGES` if you want to replace the two power screens. Back up `splash.png` and `shutdown.png` first. 請先備份原圖，需要 Solis 開關機畫面才複製 IMAGES。

## Install the dashboard · 安裝儀表

Disconnect the aircraft battery and back up the SD card. Move the old `WIDGETS/Solis3` folder to your backup. Install `COPY/WIDGETS/Solis3` and `COPY/SOUNDS/SOLIS` under the SD card root, keeping the WIDGETS and SOUNDS folders. THEMES is optional. Restart and add Solis3 full screen on the flight model. Use a separate SIM model with both RF modules off for PC simulation. Verify telemetry on the bench before flying.

飛機斷電，備份 SD 卡，移走舊版 Solis3。將 COPY 裡的 `WIDGETS/Solis3` 和 `SOUNDS/SOLIS` 放到卡片同一路徑，THEMES 可選裝。重開機後實飛模型選全螢幕 Solis3，請先在地面確認遙測。另設 SIM 模型用於電腦模擬，內外射頻均關閉。

[Flight guide](https://github.com/ViVtor666/Solis-V12/blob/main/SOLIS.md) · [飛行手冊](https://github.com/ViVtor666/Solis-V12/blob/main/SOLIS.zh-TW.md)

The steps below cover the bundled Arcade widget. 以下安裝步驟只適用於套件中的遊戲部分。

## AfterGlow Arcade 2.5 Alpha · V12 Max Personal

**EdgeTX 2.12 · 320 × 240 · 45 campaign stages and an FPV simulator**

| Game | Campaign | First run | Guide |
| --- | --- | --- | --- |
| Blade Circuit | Redline · 15 races | VECTOR + STOCK. Ride three boost pads and finish before time runs out. | [賽道與操作](BLADE.md) |
| Neon Drift | Night Shift · 15 jobs | SPORT + LINK. Take courier jobs through Flux City to rescue the last train. | [派工單與操作](DRIFT.md) |
| Sky Lance | Dead Air · 15 operations | Calibrate both wheels and SC first. Radio dialogue is captioned. | [校準與空戰](SKYLANCE.txt) |
| AfterGlow FPV | GlowFly 1.12 Personal | Start with ARM off and low throttle. Disarm and hold 5 to exit. | [安裝與存檔](START-HERE.txt) |

## Installation

1. Disconnect the aircraft battery and back up the SD card. Use a separate model named exactly `ARCADE`. Disable both internal and external RF and verify there is no receiver link. Keep real aircraft unpowered while playing.
2. Move any old `WIDGETS/GlowArc` off the card. Copy the complete `COPY/WIDGETS/GlowArc` folder into the SD card's `WIDGETS` folder. Check for `/WIDGETS/GlowArc/main.lua`, the 15 files in `ops`, and `fpv/main.lua`. Restore only your backed-up `.dat` files, including `skyctl.dat`. Leave old Lua bytecode and voices out.
3. Restart and select **GlowArc** as a full-screen widget on ARCADE. This Personal build uses V12 Max presets. Check ActionA, ActionB, ActionC, Pause, Back and Start against keys 1–6. The bundled FPV simulator uses preset switches. The separate GlowFly Community download offers configurable controls.
4. Choose a game with 1/2 and press 6. Press 5 to go back. Both racers open in campaign mode. For Sky Lance, center SC and release both wheels. Move SC down and roll both wheels outward until step 3. Release the wheels, press 6 while SC is still down, then return SC to center. SB tracks your target, SC deploys flares and the wheels control yaw.

The standalone Arcade package only adds GlowArc. It leaves the radio's startup and shutdown screens, Solis instruments and existing GlowFly installation untouched. Keep guides and tests on your computer.

## 快速安裝

飛機斷電、備份 SD 卡。請使用名稱為 `ARCADE` 的獨立模型，關閉內外射頻並確認無接收機連線。先把舊版 GlowArc 移到電腦，再將 `COPY/WIDGETS/GlowArc` 整個放到卡片的 `WIDGETS` 下，只搬回備份中的 `.dat` 存檔與校準檔。重開機後選全螢幕 **GlowArc**，按 1、2 選遊戲，6 確認，5 返回。這是 V12 Max 個人按鍵配置，僅安裝遊戲不會替換開關機畫面。詳見[安裝步驟](START-HERE.txt)。

## Desktop checks

Run from this directory with Lua 5.3 or 5.4. The test helper `TESTS/pilot.lua` is shared by the three flight replays. It is included here from the 2.4 test suite. All 74 SD files match the original 2.5 Alpha build.

```sh
for suite in blade camera career dog drift launcher lock newblade newdrift newhost scores world
do
    lua "TESTS/$suite.lua" || exit 1
done
```

Both Lua versions passed all 12 suites with simulated inputs, LCD and storage. Physical V12 Max frame rate and memory headroom remain unverified. The [manifest](SHA256.txt) covers the Arcade files under COPY.

[MIT license](LICENSE.txt) · [Solis project](https://github.com/ViVtor666/Solis-V12)
