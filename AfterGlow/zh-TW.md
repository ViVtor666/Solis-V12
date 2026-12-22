# AfterGlow Simulator 1.12 Alpha 繁體中文手冊

**公開版 · HelloRadioSky V12 Max · EdgeTX · 320 × 240**

[系統介紹](../README.md) · [English](README.md) · [South Works](#south-works) · [調校](#調校) · [自訂按鍵](#自訂按鍵) · [起飛與飛行](#起飛與飛行) · [撞擊與翻機](#撞擊與翻機) · [Meridian 計時賽](#meridian-計時賽) · [機型與油門](#機型與油門) · [版本紀錄](#版本紀錄)

選 **ARCADE**，開啟 **GlowFly**，就能直接在遙控器上飛。遊戲內建 Sport 五吋機與 Whoop 涵道機，能從九個起點練習，或挑戰 Meridian 的 25 個檢查點。撞上門框後可以原地救機，繼續完成這一圈。

AfterGlow 可以獨立安裝。若要在電腦模擬器飛行時查看搖桿輸入，請改用 **SIM** 模型與 **Solis3** Widget。請在 SIM 模型的 **Widget Settings → Theme** 選擇 Solis 主題。

| 傾轉對準 Twin A | 碰撞後繼續飛行 | 進入下一圈 |
| :---: | :---: | :---: |
| ![Sport 以 29 km/h 接近 Twin A](Screens/AfterGlow-Twin.png) | ![碰撞後顯示 HIT ARMED](Screens/AfterGlow-Impact.png) | ![Sport 最佳圈速 1:30.24，進入第二圈](Screens/AfterGlow-Lap.png) |
| 05/25 表示目標為第五個檢查點，距離還有 8 m。 | HIT ARMED 表示馬達仍有動力，可以立即救機。 | PB 顯示目前機型在本次遊戲的最佳圈速。 |

South Works 與調校頁是 **1.12 Alpha** 的畫面。原有的設定與 Meridian 範例沿用 **1.02 公開版**。這些畫面是在桌面環境以模擬輸入或指定姿態執行 Widget，解析度為 320 × 240。實機字型和線條可能略有不同。

## South Works

從 **GATES** 按一下 **Prev** 到 ATRIUM，按兩下到 LOFT，三下到 TWINS，四下到 POLES。也可以在起點關閉 Arm、收油到底，將 Roll 向左打滿。每次換點後要先回中。四個新起點和原本五個起點共用同一座城市。

| ATRIUM · 練習 Matty | LOFT · 低進高出 |
| --- | --- |
| ![傾轉對準 ATRIUM 訓練館](../Preview/v431/afterglow.png) | ![穿過 LOFT 入口後顯示 DOOR +1](../Preview/v431/loft.png) |
| 對準寬 9 m、高 6.6 m 的門口。短補油拋上屋頂，收油後從 10 × 10 m 天窗俯衝進去。 | 從低門進場，拉升越過 7.8 m 高的樓板，再從高門穿出。回程可以試著從天窗進場。 |
| **TWINS · 雙天窗** | **POLES · 繞桿** |
| ![TWINS 左右錯開的天窗](../Preview/v431/twins.png) | ![POLES 高低不同的練習桿](../Preview/v431/poles.png) |
| 兩個 8 × 8 m 的天窗左右錯開。俯衝前先找好下一個出口。 | 先練等高繞桿，再以中央 28 m 高的桿子為參照，練習 Trippy Spin。 |

自由飛行時，從任一方向穿過門或天窗都會顯示 **DOOR +1** 或 **ROOF +1**。短時間內反覆穿過同一個開口會暫停計分。Meridian 的 25 關計時賽仍從 GATES 開始。

## 調校

![調校頁的 FALL 預設為 160，CUT 預設為 100](../Preview/v431/tuning.png)

1. 先在 [Widget settings](#自訂按鍵) 指定 **Pause、Tune、Prev、Next、Reset**。在起點關閉 Arm 和 CrashFlip，將油門降至 5% 以下，按 **Pause** 開啟 **TUNING**。飛行中按 Pause 仍是暫停。
2. 按 **Tune** 選下一列，**Prev** 調低、**Next** 調高。**Reset** 只還原選中的一列。按 **Pause** 回到起點。若在選單裡打開 Arm 或 CrashFlip，畫面會回到起點，模擬馬達不會啟動。
3. 一次只改一個值，在同一扇門重飛比較。兩種機型共用這組數值，重飛和換起點都會保留，卸載 Widget 後才恢復預設。在調校頁外按 **Tune** 會切換機型並結束當圈。

| 項目 | 預設 | 範圍 | 用途 |
| --- | ---: | ---: | --- |
| POWER | 100 | 70–130 | 懸停以上的持續推力 |
| GRIP | 100 | 0–160 | 低速時的水平煞停力道 |
| BOOST | 10 | 0–20 | 快速補油時的瞬間推力 |
| RATE | 680 | 400–1000 °/s | AIR 模式的 Roll 和 Pitch 最大角速度 |
| CAM | AUTO | 5–65° | 鏡頭仰角。按 Reset 恢復 AUTO，Sport 為 30°，Whoop 為 25° |
| FALL | 160 | 0–160 | 低油門時，在拋升頂點附近和下墜過程中增加向下加速度 |
| CUT | 100 | 0–160 | 收油後消減上升速度的力道，數字越大越早轉為下墜 |

**在 ATRIUM 試手感。** 如果收油後還往上衝太久，保留 FALL 160，調高 CUT。想讓拋物線更長就降低 CUT。桌面測試中，Sport 從水平懸停補到 65% 油門，維持 150 ms 後收到底。CUT 100 時再上升 0.73 m，經過 0.29 秒開始下墜。CUT 0 時會再上升 1.91 m，經過 0.61 秒才開始下墜。

## 安裝與更新

適用目標為 HelloRadioSky V12 Max、EdgeTX 2.12.6、320 × 240 彩色螢幕。以下操作以 Mode 2 為例。

1. 飛機斷電，備份 SD 卡和模型。接上 USB，選 **USB Storage (SD)**。請勿操作 `EDGETX_UF2`。
2. 解壓縮，將 `COPY/WIDGETS/GlowFly/` 裡的**八個 Lua 檔**複製到 SD 卡的 `/WIDGETS/GlowFly/`。若沒有 GlowFly 就建立該資料夾。確認 `/WIDGETS/GlowFly/main.lua` 存在。保留其他 Widget、`SCRIPTS` 與模型設定，文件與測試留在電腦。安全退出後重開機。
3. 新建空白模型，名稱必須是 **ARCADE**。確認 **Internal RF 與 External RF 都是 OFF**，接收機未連線。遊戲會檢查模型名稱、兩個模組狀態及 RSSI 是否為零，無法替你關閉 RF。
4. 在 **UI Setup** 選 1×1 全螢幕，隱藏頂列、微調、滑桿與飛行模式，從 **Setup widgets** 加入 **GlowFly**。
5. 若要使用六顆燈鍵，進入 ARCADE 的 **MDL → Model Setup → Customizable Switches**。獨立按鍵可設為 **Group ---、Type Toggle**，開啟 ON 和 OFF 兩個顏色的 **Lua Override**。檢查 Special Functions 和 Global Functions，避免同時執行其他 RGB 腳本。想保留其他燈效就開啟 `NoLED`。

**從舊版更新。** 先切離 ARCADE，把原本的 GlowFly 資料夾備份到電腦，再一起更新八個 Lua 檔。若 GlowFly 裡留有舊的 `.luac` 編譯檔，移至電腦備份。保留原本模型與 Widget，15 個選項的順序不變。若舊版依靠預設按鍵，更新後請在 Widget settings 明確指定。

**第一次練習。** 建議先綁 Arm 和 Reset，再加上 Angle 練習自穩。想比較兩種機型的手感，可以多綁一顆 Tune。

## 自訂按鍵

| 首次開啟 | 兩個動作衝突 | 關閉搖桿快捷鍵 |
| --- | --- | --- |
| ![請先選擇 Arm](Screens/AfterGlow-Setup.png) | ![Reset 和 Arm 使用同一開關](Screens/AfterGlow-Conflict.png) | ![指定 Reset 或關掉 NoSticks](Screens/AfterGlow-Reset.png) |
| 先綁 Arm 就能開始。 | 畫面列出衝突的兩個欄位。 | 綁定 Reset，或關閉 NoSticks。 |

在 ARCADE 首頁**長按滾輪，等外框出現後放開，再短按一次**。選 **Widget settings**，移到要改的欄位，按滾輪並撥動想使用的位置，或從選單選取。再次按滾輪確認，按 **RTN** 返回。用 **Clear** 解除綁定。EdgeTX 會把設定存在這個模型的 Widget 裡。畫面上的箭頭和手持時的方向可能不同，請看實際觸發結果。

| 欄位 | 用途 | 建議配置 |
| --- | --- | --- |
| `Arm` | 從 OFF 切到 ON 啟動模擬馬達，解除後停槳。手動 Reset 有例外，見下方說明。 | 單獨一顆可保持位置的開關 |
| `Angle` | 啟用自穩。兩個模式都沒選時就是 AIR。 | 另一顆三段開關的其中一段 |
| `CrashFlip` | 解除 Arm、倒扣停穩後啟動翻機。 | 與 Angle 同桿的另一段，留一段給 AIR |
| `Reset` | 回到目前起點，結束當圈。操作時可保持 Arm 開啟。 | 容易按到的瞬時鍵 |
| `Prev`、`Next` | 切換練習起點並重新計分。在調校頁可調低或調高數值。 | 兩顆獨立鍵或第三顆三段開關的兩端 |
| `Tune` | 切換 Sport 和 Whoop 並回起點。在調校頁可選下一列。 | 瞬時鍵 |
| `Pause` | 在起點開啟調校頁。飛行或救機時暫停，再按一次繼續。 | 瞬時鍵 |
| `FPS` | 開關有效時顯示刷新率與該秒最慢幀時間。 | 可保持位置的開關 |

新安裝九個位置都留空。保留搖桿快捷操作時，**只有 Arm 必填**。Arm 獨占一個實體開關。Angle 和 CrashFlip 可以共用一顆三段開關的兩個不同正向位置。其他動作不要和 Arm 或模式共用。程式會檢查重複位置與反相衝突。若使用邏輯開關，請自行確認條件不會同時觸發。

| 選項 | 效果 |
| --- | --- |
| `Whoop` | 每次進入預選 Whoop。關閉時為 Sport。Tune 只改變當次選擇。 |
| `NoSticks` | 關閉搖桿快捷操作，保留四軸飛行控制。請先綁 Reset。 |
| `FreeOnly` | 關閉計時與引導，保留雙向穿門計分。 |
| `Mute`、`LiteSnd` | 關閉馬達聲或縮小音高範圍。第一次請先調低音量。 |
| `NoLED` | 關閉遊戲燈效。 |

**預設搖桿快捷操作**都要先解除 Arm、收油到底。

- 在起點把 Roll 向左或右打滿，切換起點。每次操作後回中。
- FPS 沒有指定開關時，在起點把 Yaw 向右打滿 0.8 秒，重複一次即可關閉。
- 重置時把 Yaw 向左打滿 1 秒，回起點後放開。倒扣且未綁 CrashFlip 時也能用。

## 起飛與飛行

| AIR | ANGLE | 已解鎖 |
| --- | --- | --- |
| ![AIR 模式待命](Screens/AfterGlow-Ready.png) | ![ANGLE 模式待命](Screens/AfterGlow-Angle.png) | ![解鎖後等待推油](Screens/AfterGlow-Armed.png) |
| 右桿回中停止旋轉，保留傾角。 | 右桿回中逐漸回正，高度仍由油門控制。 | 看到 ARMED 後再補油。 |

1. 解除 Arm，關閉 CrashFlip，收油到底，右桿回中。等至少 0.15 秒，看到 **ARM AIR** 或 **ARM ANGLE** 才解鎖。若載入時已在解鎖位置，請先切回 OFF。
2. Mode 2 左桿上下是油門、左右是 Yaw，右桿上下是 Pitch、左右是 Roll。先在 GATES 用 ANGLE 起飛，補到略高於懸停點，再慢慢退回懸停油門。相機有仰角，機身水平時地平線會在畫面中心下方。
3. 空中可切 AIR 和 ANGLE。誤觸 CrashFlip 會顯示 **FLIP LOCKED**，保留原本飛行模式。暫停時變更 Arm 或 CrashFlip 可能讓恢復後的模擬馬達停轉。切到背景或刷新中斷超過 240 ms 會回起點。
4. 結束時先收油、解除 Arm。下次實飛前，切回正確的飛行模型，完成平常的飛前檢查再接飛機電池。

### Reset 後重新起飛

保持 Arm 開啟、CrashFlip 關閉，按下已綁定的 **Reset**。油門降到 **5% 以下**並維持至少 **0.15 秒**，右桿回中。看到 **ARMED** 就能推油，無須重撥 Arm。若仍顯示 **HOLD THR LOW**，把油門收到底。看到 **STICKS** 就讓 Roll 與 Pitch 回中。

這項操作只適用於手動重置。剛啟動、從背景返回、解除 RF 阻擋、切換起點或機型後，都要先把 Arm 撥到 OFF，再重新解鎖。

## 撞擊與翻機

撞到門框或牆壁時，**HIT ARMED** 表示馬達還有動力。可以反打拉平、補油救回來。手動解除 Arm 後，機體會沿原本動量翻滾或滑行。正放停穩可以直接低油門重新解鎖。倒扣時照以下順序操作。

| 1 · 等待停穩 | 2 · 選 CrashFlip | 3 · 撥右桿 |
| --- | --- | --- |
| ![INVERTED 和 SELECT FLIP](Screens/AfterGlow-Inverted.png) | ![ARM FLIP](Screens/AfterGlow-Flip.png) | ![MOVE R STICK](Screens/AfterGlow-Turtle.png) |
| 收油、解除 Arm，先留在 AIR。 | 看到 ARM FLIP，右桿回中，再解鎖。 | 右桿推過半程後回中。 |
| **4 · 等待翻正** | **5 · 切回 AIR** | **6 · 原地續飛** |
| ![FLIPPING](Screens/AfterGlow-Flipping.png) | ![SELECT AIR](Screens/AfterGlow-Upright.png) | ![UPRIGHT 和 ARM AIR](Screens/AfterGlow-Rest.png) |
| 若仍倒扣，右桿回中後換方向。 | 先退出 CrashFlip，再關 Arm。 | 收油到底，重新解鎖後起飛。 |

原地救機可繼續當圈，救機時間會計入圈速。若不想救機，按 Reset，或在解除 Arm 並收油後，將 Yaw 向左打滿 1 秒。

## Meridian 計時賽

| GATES 起點 | RUSH 六連門 | HIGH 上層門 |
| --- | --- | --- |
| ![第一組門和地面路線](Screens/AfterGlow-Gate.png) | ![轉向 RUSH 直線段](Screens/AfterGlow-Rush.png) | ![進入上層門](Screens/AfterGlow-High.png) |
| 金色箭頭指向下一個引導點。 | 進直線段時把機身拉平。 | 進雙層門前先爬高。 |


[![Meridian 賽道、屋頂俯衝、雙門繞柱和 Split-S](Meridian.png)](Meridian.png)

從 **GATES** 朝北穿過 01 開始計時。左上是圈速和下一個必經檢查點，右上是引導點與距離。青綠線沿地面繪製，高度請看金色標記。下方依序是 ALT 高度、THR 油門百分比和 SPD 三維速度。

| 檢查點 | 路線 |
| --- | --- |
| 01–04 | 連過兩門後拉高，從 8.4 m 高的機庫屋頂向下穿過 10 × 10 m 開口，再從北側飛出左轉。 |
| 05–07 | 向西穿 TWIN A，順時針繞橘柱，從柱北側往東飛過 06 虛擬線，高度保持在 17 m 以內，再往西穿 TWIN B。 |
| 08–16 | 南下穿交錯門，在西南方迴轉，向北低飛穿過 RUSH 六道門和橋下。 |
| 17–22 | 沿北側長直線向東，再轉往南，穿越 SPIRE 下層通道。 |
| 23–25 | 向北穿上門 11–18 m，反向往南穿下門 0–7 m。向西穿 25，再朝北通過 01 完成整圈。 |

判定看順序與方向，特技手法可自行選擇。**WRONG WAY** 表示反向穿門，繞回正向補過即可。原本的五個起點是 **GATES、HANGAR、ORBIT、RUSH、SPIRE**。ORBIT 練習柱和計時圈的繞柱位置不同。SPIRE 練習起點朝向與計時圈相反。

PB 是當次遊戲的最佳圈，兩種機型分開保存。分段負數表示比最佳圈同一段更快。暫停不計時。重置、換起點或換機會中止當圈。重新載入 Widget 或關機後紀錄清除。

## 機型與油門

| Whoop · 第一個門 | Sport · RUSH 最後一道門 |
| :---: | :---: |
| ![Whoop 以 20 km/h 接近第一道門](../Preview/v37/arcade-whoop.png) | ![Sport 接近第 16 個檢查點](Screens/AfterGlow-Sunset.png) |
| 高度 2.4 m · 油門 35% | 高度 3.1 m · 油門 27% |

Whoop 鏡頭仰角預設為 25°，懸停油門比 Sport 高。按下 **Tune** 可切換機型，結束當圈並返回目前起點。


| 水平飛行 | Sport 五吋 | Whoop 涵道機 |
| --- | ---: | ---: |
| 相機仰角 | 30° | 25° |
| 懸停油門 | 24% | 32% |
| 靜止開始，收油至零 1 秒後掉高 | 8.33 m | 8.49 m |
| 前速 54 km/h，收油至零 1 秒後掉高 | 5.30 m | 5.83 m |
| 懸停後推到滿油門，經過 50 ms 的上升速度 | 2.84 m/s | 1.47 m/s |

Sport 有前速時可以多滑一段，Whoop 減速和下墜較快。練習時用 ANGLE 升到 8 m，收至一半懸停油門約半秒，再補油煞住下降。用 Tune 換機重試。兩架的 AIR 中心角速度 Roll / Pitch / Yaw 為 140 / 140 / 120 °/s，預設最大 680 / 680 / 540 °/s，Expo 0.30。ANGLE 最大指令傾角 45°。

馬達轉速低於懸停需求時，模擬器會增加向下的加速度。數字來自機身水平、馬達穩定在懸停轉速時的模擬。遊戲忽略風場、電池壓降、逐槳氣流和永久損傷，不能拿來估算真機救機高度或 PID。

## 常見問題

| 畫面或現象 | 處理方式 |
| --- | --- |
| Both RF OFF / No link | 檢查 ARCADE 拼字、兩個 RF 模組及接收機連線。 |
| Switch conflict / Switch unavailable | 清除列出的欄位，改用可用、彼此獨立的開關。 |
| ARM OFF、WAIT、THR HIGH、STICKS | 先解除 Arm、收油到底、右桿回中，等提示後再解鎖。 |
| MOVING、MODE、UPRIGHT、INVERTED | 停槳等穩，先選 AIR，再依機身方向選擇翻機或重新起飛。一次只切一顆開關。 |
| Switch API required / Check stick inputs | 核對 V12 韌體、ARCADE 設定及搖桿校正。 |
| Check install 或畫面截斷 | 檢查提示的 Lua 檔、資料夾層級、舊編譯檔和全螢幕設定。 |
| 按兩次才觸發一次 | 確認 ARCADE 的燈鍵設為獨立 Toggle。FPS 會跟著開關狀態。 |
| 燈光異常、沒有聲音 | 確認只有一套 RGB 腳本，檢查 Lua Override、NoLED、Mute 和音量。 |
| 畫面不順 | FPS 為刷新率，旁邊的 ms 是該秒最長刷新間隔。20 FPS 是目標，實際表現以遙控器為準。 |

移除前先解除 Arm，切離 ARCADE，移除畫面上的 GlowFly 和對應資料夾。需要時還原備份。可保留 Solis 和電腦用 SIM 模型。

## 版本紀錄

**1.12 Alpha 公開版 · 2026 年 12 月 21 日**  
South Works 新增四個起點、三棟建築、六道門、四個天窗、15 根桿與 23 處地形。新增七項調校，可分別設定推力、低速煞停、補油、角速度、鏡頭、下墜與收油後的上升慣性。九個開關欄位預設仍為空白。

**1.02 公開版 · 2026 年 12 月 18 日**  
兩機超出懸停所需的額外推力增加 5%，懸停點維持 24% 與 32%。Sport 收油後下墜稍快，Whoop 恢復 1.00 的下墜與滑行手感。本套件也已更正首次設定頁的版本號。

**1.01**  
Sport 鏡頭仰角調高至 30°，Whoop 調高至 25°。手動 Reset 後可保持 Arm 開啟，收油回中即能重新起飛。要關閉馬達聲，請開啟 Widget settings 裡的 `Mute`。

**1.00 公開版**  
沿用 Gravity 飛行物理、Meridian 賽道、碰撞續飛、翻機、合成馬達聲與 Solis 六鍵燈效。新增首次設定畫面、九個可清空的動作欄位、具名衝突提示，以及未綁翻機時的重置提示。[原始碼](../COPY/WIDGETS/GlowFly) · [MIT 授權](../LICENSE)

### 桌面測試

在解壓縮後的套件根目錄或原始碼根目錄，用 Lua 5.3 或 5.4 執行以下指令。

```sh
cd COPY
lua ../AfterGlow/TESTS/run.lua
```

桌面 Lua 5.3 與 5.4 各通過 24 組測試。Sport 用模擬搖桿輸入完成 Meridian 全部 25 個檢查點，圈速 **1:30.24**。測試也涵蓋啟動保護、九個起點、七條 South Works 飛行路線、調校、碰撞救機與收油反應。實機幀率、按鍵保存、開關方向、喇叭與燈光亮度仍待確認。
