# Solis 4.3.1 Alpha · V12 Max 使用手冊

[下載專區](README.md#downloads) · [English](SOLIS.md) · [安裝](#安裝) · [六顆快捷鍵](#六顆快捷鍵) · [主題](#主題) · [飛行儀表板](#飛行儀表板) · [GPS 導航](#gps-導航) · [飛行摘要](#飛行摘要) · [Quad Finder](#quad-finder) · [Link Check](#link-check) · [電腦模擬器](#電腦模擬器)

**HelloRadioSky V12 Max · EdgeTX 2.12 · 320 × 240**  
Solis3 收到遙測後，會從待機風景自動切到飛行儀表板。降落後按 **3** 查看整顆電池的摘要，按 **4** 找飛機，按 **5** 回看鏈路品質。

| 等待連線 | 飛行中 | 解除 ARM 後 |
| :---: | :---: | :---: |
| ![全螢幕待機圖，頂端顯示模型、時間和遙控器電量](Preview/v413/standby.png) | ![飛行儀表板，顯示電壓、水平儀和鏈路資訊](Preview/v413/flight-01.png) | ![飛行摘要，顯示時間和各項極值](Preview/v431/summary.png) |

預覽畫面使用模擬桿量與遙測資料。Solis 適用於 Betaflight 與 ExpressLRS 3.x。遙測可能延遲或中斷，請保留遙控器與飛控原有的警報，飛行時勿只依賴此畫面。

## 安裝

1. 拔掉飛機電池，先把 SD 卡備份到電腦，尤其是自訂音效、主題和開關機圖。遙控器選 **USB Storage (SD)**，使用資料磁碟。請勿把檔案放進韌體磁碟。
2. 解壓縮[完整套件或 Solis 單獨版](README.md#installation)。升級時，先將舊的 `Solis3` 資料夾移到電腦備份，再把整個 `COPY/WIDGETS/Solis3` 複製到 SD 卡的 `/WIDGETS/`。其餘資料夾依下表合併，保留其他 Widget、系統語音和自訂檔案。
3. 確認 `/WIDGETS/Solis3/` 裡有 `main.lua`、`sim.lua`、`nav.lua`、`scope.lua`、`rgb.lua`、同層的 PNG 圖檔，以及完整的 `Art/` 和 `Sky/` 兩個資料夾。SD 卡上不需要多一層 `COPY`。安全退出後重開機。
4. 選擇飛行模型，進入 **UI Setup → Screen 1**。版面選全螢幕單一格，隱藏 Top bar、Flight mode、Sliders 和 Trims，再選 **Setup widgets → Solis3**。每個模型放一個即可。若可用區域不足 320 × 240，請開啟 Widget 全螢幕模式。
5. 將 `Cells` 設為實際電池串數。拆槳後接上飛機電源，進入 **MDL → Telemetry → Discover new**，確認感測器出現後停止搜尋。先在地面核對電壓、姿態與飛行模式。

| COPY 內的內容 | SD 卡目的地與用途 |
| --- | --- |
| `WIDGETS/Solis3/` | 完整複製到 `/WIDGETS/Solis3/`。包含儀表板、SIM、導航、RGB 控制和美術素材。 |
| `SOUNDS/SOLIS/` | 複製到 `/SOUNDS/SOLIS/`。內有 15 個專用音檔，可保留原系統語音包。 |
| `THEMES/` | 選用。將各個 S35、S36 主題資料夾加入 `/THEMES/`，讓 EdgeTX 選單和背景使用相同配色。 |
| `IMAGES/` | 選用。韌體支援時，可將 Solis Signature 共用的兩張開關機圖放入 `/IMAGES/`。 |

### Solis Signature

| 開機 | 關機倒數模擬 |
| :---: | :---: |
| ![金色山峰與晨光](COPY/IMAGES/splash.png) | ![山谷餘暉上的 EdgeTX 倒數](Preview/v37/signature-countdown.png) |

12 套 Widget 主題共用這組開關機圖。電源圖示、倒數環及關機最後一幕由 EdgeTX 繪製。

只更新圖片時，先將 SD 卡 `/IMAGES/` 裡的 `splash.png`、`shutdown.png` 備份到電腦。把 Signature 小更新包或完整套件 `COPY/IMAGES` 裡的兩張 PNG 複製到原本的 `/IMAGES/`，只覆蓋同名檔案。安全退出後重開機。想還原時再複製回原圖即可。

### 舊版升級與還原

- **從 Solis 2.x 升級** — 保留舊 `/WIDGETS/Solis/` 的備份。逐一在模型上選用新的 `Solis3`，重新核對設定。啟用內建 RGB 前，請先檢查 Special Functions 和 Global Functions，停用舊版 `solis` 或 `locate` 燈效，避免多個程式同時寫入。
- **從 Solis 3.x 或 4.x 升級** — 沿用原本的 Widget 設定，依上方步驟更換整個 `Solis3` 資料夾。逐一確認各模型的 `Theme`、`ArmCH`、`Cells` 和 `CamTilt`。啟用快捷鍵時，可在待機畫面按 **6** 確認版本顯示 **4.3.1**。
- **還原** — 將自己備份的檔案放回原位，恢復先前的頁面、主題和燈效設定。這次安裝無須更動 `MODELS`、`RADIO` 或 `SCRIPTS`，也不用刷韌體或重新對頻。請保留 ExpressLRS 工具與其他 Widget。

## 六顆快捷鍵

| 尋機頁按鍵說明 | 飛行中的精簡說明 |
| :---: | :---: |
| ![尋機訊號說明、快捷鍵及目前的主題](Preview/v431/guide.png) | ![飛行儀表板中央的精簡按鍵說明](Preview/v431/compact.png) |

面向遙控器，從左到右依序是 1 到 6。支援的 V12 韌體會讓 Solis 自動讀取已啟用的自訂按鍵。既有混控和特殊功能仍會收到這些操作，使用前請先確認沒有衝突。

| 按鍵 | 飛行模型 |
| --- | --- |
| 1 · HOME | 已連線回儀表板，離線回全螢幕待機 |
| 2 · GPS | 開啟 GPS 導航或回看已記錄航跡 |
| 3 · FLIGHT | 查看整顆電池的摘要，再按 2 回看合併航跡 |
| 4 · FINDER | 地面尋機，以訊號趨勢或最後飛行座標協助搜尋 |
| 5 · LINK | 查看最後 30 秒，重按切換 FLIGHT 和 LIVE |
| 6 · HELP | 顯示按鍵說明，六秒後自動關閉。再按一次也能關閉。 |

**4 和 5 僅供地面使用。** 先拆槳檢查按鍵是否與混控衝突。連線時，飛控必須已回報解除 ARM，本機也沒有 ARM 請求。ARM 或 failsafe 會關閉這兩頁。失聯後可在 ARM 開關關閉時回看，失聯本身無法確認解除 ARM。

在 SIM 模式下，Solis 不會為這六顆按鍵指派快捷功能。

若連線變化使畫面回到首頁，可按 **2** 或 **3** 重新開啟地圖或摘要。飛控回報 FAILSAFE 或啟用燈號測試時，警示優先。開啟 `NoKeys` 可停用六鍵捷徑。`KeyHint` 控制 GPS 和數據頁說明中的關閉提示。指派給 `LampTest` 的按鍵會保留給燈號測試。

**其他操作方式** — 可將六顆按鍵以外的空閒開關指派給 `MapKey` 來切換地圖。全螢幕模式若能接收 EdgeTX 的點按或 ENTER 事件，也能用它們切換。離線首頁已有完整紀錄時，第一次點按會先開啟摘要。

## 主題

在每個模型的 **Widget Settings → Theme** 選擇編號，`SIM` 可獨立設定。新安裝預設為 **01 Daybreak**。主題只能從選單切換。從 3.7 升級若要沿用 Orbit，請選 **04**。

| 編號 | 主題 | 待機原圖 | 飛行儀表板 | 模擬器 | 選用的 EdgeTX 主題 |
| --- | --- | --- | --- | --- | --- |
| 01 | Daybreak | [待機](COPY/WIDGETS/Solis3/rest3.png) | [飛行](Preview/v413/flight-01.png) | [SIM](Preview/v413/sim-01.png) | S35 Daybreak |
| 02 | Aurora | [待機](COPY/WIDGETS/Solis3/rest1.png) | [飛行](Preview/v413/flight-02.png) | [SIM](Preview/v413/sim-02.png) | S35 Aurora |
| 03 | Eclipse | [待機](COPY/WIDGETS/Solis3/rest2.png) | [飛行](Preview/v413/flight-03.png) | [SIM](Preview/v413/sim-03.png) | S35 Eclipse |
| 04 | Orbit | [待機](COPY/WIDGETS/Solis3/rest0.png) | [飛行](Preview/v413/flight-04.png) | [SIM](Preview/v413/sim-04.png) | S36 Orbit |
| 05 | Apex | [待機](COPY/WIDGETS/Solis3/rest5.png) | [飛行](Preview/v413/flight-05.png) | [SIM](Preview/v413/sim-05.png) | S36 Apex |
| 06 | Canopy | [待機](COPY/WIDGETS/Solis3/rest6.png) | [飛行](Preview/v413/flight-06.png) | [SIM](Preview/v413/sim-06.png) | S36 Canopy |
| 07 | Lantern | [待機](COPY/WIDGETS/Solis3/rest7.png) | [飛行](Preview/v413/flight-07.png) | [SIM](Preview/v413/sim-07.png) | — |
| 08 | Sakura | [待機](COPY/WIDGETS/Solis3/rest8.png) | [飛行](Preview/v413/flight-08.png) | [SIM](Preview/v413/sim-08.png) | — |
| 09 | Route 66 | [待機](COPY/WIDGETS/Solis3/rest9.png) | [飛行](Preview/v413/flight-09.png) | [SIM](Preview/v413/sim-09.png) | — |
| 10 | Cappadocia | [待機](COPY/WIDGETS/Solis3/rest13.png) | [飛行](Preview/v413/flight-10.png) | [SIM](Preview/v413/sim-10.png) | — |
| 11 | Cassini | [待機](COPY/WIDGETS/Solis3/rest11.png) | [飛行](Preview/v413/flight-11.png) | [SIM](Preview/v413/sim-11.png) | — |
| 12 | Powder | [待機](COPY/WIDGETS/Solis3/rest12.png) | [飛行](Preview/v413/flight-12.png) | [SIM](Preview/v413/sim-12.png) | — |

**Theme tip (s)** 控制切換主題後，待機畫面顯示主題名稱的時間。0 代表 1.4 秒，也可選 1 至 5 秒。EdgeTX 選單配色和 Signature 開關機畫面皆獨立設定。

## 飛行儀表板

- **左側電池** — 顯示整包電壓、平均單芯電壓、已用 mAh 和電流。以 4S 的 15.4 V 為例，平均每芯為 3.85 V。這個平均值看不出哪一芯特別低。頂端 **TX** 則依遙控器自身的雙芯電池電壓估算。
- **中央姿態** — 機翼基準固定，地平線隨姿態旋轉。搭配俯仰刻度、傾角、解鎖狀態和飛行模式判讀。若仍有其他遙測但缺少可用的俯仰或橫滾，中央會改顯示風景和 **ATT LOST**，此時風景沒有姿態意義。
- **右側鏈路** — LQ 是封包接收品質，SNR 是訊噪比，RSSI 是以 dBm 表示的接收強度。這些資料描述遙控鏈路，圖傳品質需另外查看。LQ 數字本身有獨立分色，**LOW LINK** 警示則依你設定的門檻觸發。
- **底列** — RF 封包頻率、偏航角速度及發射功率。沒有資料的欄位以橫線表示。

**校正鏡頭視角** — 先把 `CamTilt` 設為 0°。抬頭時地平線應下移，向右側傾斜時地平線右端應升高。若只有俯仰方向相反，切換 `RawPitch` 後再測。接著填入實際相機仰角，可設 0° 至 60°。例如鏡頭上仰 25°，機身低頭 25° 時地平線就會回到中央。**P** 和 **R** 仍顯示機身角度。開啟 `Still` 可暫停裝飾動畫，保留即時遙測。

### ARM 狀態與警示

| 儀表板警示 | 遙測中斷 |
| :---: | :---: |
| ![儀表板警示燈亮起](Preview/v413/alert.png) | ![離線全螢幕風景與黃色 TELEM LOST](Preview/v37/loss.png) |

| 畫面文字 | 判讀方式 |
| --- | --- |
| **ARM BLOCK** | 飛控送出 `ANGL!` 等帶有解鎖限制的已知模式。先關閉 ARM，再從 Betaflight OSD Warnings 查看原因。 |
| **THR HIGH** | 飛控仍未解鎖，同時偵測到 ARM 請求和偏高油門。若收到舊式 `*` 標記，Solis 會先確認 ARM 從低轉高，且持續 0.30 秒仍未解鎖。 |
| **FAILSAFE** | 收到 `!FS!` 等明確飛控回報。單看文字無法斷定採取哪種處置，或馬達是否還在轉。 |
| **NO RESCUE** / **RTH** | 支援的模式後綴 `?` 表示無法使用救援。手動返航與自動返航都可能顯示 RTH。 |
| **ARM --** / **MODE --** | 對應狀態不明。若只短暫缺少一筆模式資料，且連線與本地開關狀態一致，ARM 文字最長可保留 0.90 秒。 |
| **NO LINK** / **TELEM LOST** | 前者表示尚未收到首次連線，後者表示曾有接收機活動、目前已離線。待機頁均以黃色顯示。斷訊本身不能證明已解除 ARM 或觸發 FAILSAFE。 |

`ArmCH` 預設 0，對應 CH5 / AUX1。若使用其他高電位觸發的 ARM 輸出，填 1 至 16。填 −1 可停用本地判斷。油門提示以一般油門桿約 5% 為低位界線，自訂曲線與連鎖條件可能不同。Solis 只讀取輸入，不控制解鎖。

### 電池與鏈路門檻

| 設定 | 預設 | 作用 |
| --- | --- | --- |
| `Cells` | 0，自動判讀 | 首次電壓有多種可能或出現 **SET CELLS** 時，請手動填實際串數 1 至 8。 |
| `VWarn` / `VCrit` | 350 / 330 | 以 0.01 V 為單位。平均單芯電壓達到或低於 3.50 / 3.30 V 時顯示警示。 |
| `LQWarn` / `LQCrit` | 70 / 40 | LQ 達到或低於這兩個百分比時顯示警示。 |
| `BatAlarm` | 開啟 | 有持續更新的資料，且平均單芯電壓低於 3.40 V 超過兩秒，發出一次三連音。 |

瞬間壓降可能只改變顏色。電壓回升或資料過期，聲音警報會重新計時。警報響過後，換電池時讓 Widget 持續運作、至少五秒沒有有效電池電壓，或重新載入 Widget，才能重設這次警報。調整畫面分色門檻不會改變聲音門檻。

## GPS 導航

| 飛行中的 GPS NAV | 同一顆電池飛兩趟後的 FLIGHT MAP |
| :---: | :---: |
| ![北向上的航跡，即時顯示距離、高度、地速和方位](Preview/v431/gps.png) | ![整顆電池的航跡、最遠距離、最高相對高度和最高地速](Preview/v431/trail.png) |

**起飛前**保持解除 ARM，按 **1 → 2**，確認 **HOME READY** 和 **ALT + SPD OK**。右側四格依序顯示 RSSI、高度、地速和距離上次定位的秒數。ARM 前 1.5 秒內，至少六顆衛星的有效定位和飛控解除 ARM 回報可分開送達。每次起飛都會重新判斷能否建立 Solis 的 **H** 起點。飛控 Home 和 GPS Rescue 的狀態需另外確認。

| 畫面提示 | 在 MDL → Telemetry 檢查 |
| --- | --- |
| **NO GPS**、**NO SAT SRC** 或 **WAIT FIX** | 確認 `GPS` 和 `Sats` 持續更新，並等候有效定位。 |
| **GPS READY** 或 **CHECK FM** | 已有定位，請確認 `FM` 有新的解除 ARM 回報。 |
| **NO ALT**、**NO GSPD** 或 **NO ALT/SPD** | 高度看 `GAlt` 或 `Alt`，地速看 `GSpd`。找到感測器後請停止 Discover New。 |

**飛行中**的 **SPEED** 是目前地速，單位為 km/h。**REL ALT** 從頭到尾使用相同的起飛高度來源，優先採用 `GAlt`，其次是 `Alt`。起飛後才定位時可能顯示 **NO HOME**，仍可記錄航跡與地速。若起飛時已有 `Alt` 基準，也能計算相對高度。缺值會留白或顯示橫線。

**降落後**按 **3 → 2**，地圖和摘要共用整顆電池各趟飛行的最大值。**RANGE** 是飛離各趟起點最遠的水平距離，**MAX ALT** 是最高相對高度，**TOP** 是最高有效 GPS 地速。單筆感測器尖峰仍可能影響 TOP。整張地圖最多保留 48 個取樣點，各趟之間不連線。多趟回看時，**TO START** 指向第一個地圖原點。

地圖固定北方朝上，**TO HOME** 顯示從正北起算的方位角。距離不足 3 公尺時，改由 **NEAR H** 或 **LAST DIST** 顯示距離。**LAST FIX** 和 **LAST BRG** 代表先前的位置和方位。地圖沒有地形或障礙物資料。

## 飛行摘要

按 **3** 查看這顆電池的紀錄。**PACK** 從第一筆可用遙測計時到最後一筆，包含地面時間。每次飛控確認解除 ARM 都會跳出摘要，再次 ARM 會接著記錄。按 **1** 可離開，結束後也可將**俯仰桿先回中再往前推**關閉摘要。

- 範例中的 **2 ARMS 00:35** 表示兩次 ARM，觀測到的解鎖時間合計 35 秒。斷訊時 PACK 暫停，重連後會補計這段時間。解鎖時間只統計有觀測到的區段。
- **AVG LQ** 為有效樣本平均值，每 0.1 秒最多一筆，缺值不補零。平均值高仍可能短暫掉訊，可按 **5** 檢查。
- 最低整包電壓、最低平均單芯電壓、峰值電流、最低 RSSI 和 **USED** 都包含地面時間。USED 累加 `Capa` 的增量。GPS 三項最大值只計入 ARM 期間。沒有 GPS 時，下方可顯示電壓曲線。

**拔電後**按 **3** 回看。出現 **TELEM LOST** 時紀錄仍在。**PARTIAL** 表示尚未確認解除 ARM 就斷訊。記憶體只保留一顆電池的資料。請在換電、換模型、重新載入或關機前拍照保存，分享前記得遮住座標。

**已知限制** — Solis 透過地面斷訊時間、容量歸零與電壓變化推估換電。地面斷訊約八秒且沒有延續的容量讀數時，可能另開紀錄。快速換電可能被合併，長時間掉訊也可能把同一顆電池拆成兩份。重連後請核對 PACK 時間。

## Quad Finder

| 訊號逐漸增強 | 失聯後回看 |
| :---: | :---: |
| ![最近八秒回傳訊號、最佳讀數與搜尋時間](Preview/v431/finder.png) | ![斷訊前最後一筆飛行座標與定位時間差](Preview/v431/lost.png) |

飛機仍有供電且已確認解除 ARM 時，按 **4**。維持遙控器的高度與方向，每走幾步停下來看 **RISING**（增強）、**STEADY**（穩定）或 **FADING**（減弱）。曲線顯示最近八秒，缺值處留空。訊號越強，嗶聲越快。**BEST** 記下平滑後的最強訊號，功率變動時會重設比較基準。

- 使用持續更新的 `TRSS`，只有找不到此感測器時才改用 `1RSS`。另請確認 `RQly` 和 `FM`。TRSS 過期會停止嗶聲。反射、地形和天線角度都會影響讀數，無法據此推算方向或距離。
- 使用瞬時按鍵時，再按一下 **4** 切換靜音，按住約一秒手動標記 **RECOVERED**。若全螢幕能收到 EdgeTX 事件，也可短按或長按 ENTER。開啟 `NoChime` 時預設靜音。按 **1** 離開。
- 失聯後查看 **FIX AGE**，按 **2** 回看航跡。最後定位可能早於墜機地點。**NO GPS FIX** 表示這顆電池沒有可用的飛行座標。

搜尋操作的靈感來自 [SuprDlux 的 QWAD DOWN 示範](https://www.instagram.com/reel/DhOSPz6uKho/)。

## Link Check

| 確認解除 ARM 後的 FLIGHT | LIVE 顯示掉訊和取樣中斷 |
| :---: | :---: |
| ![最後三十秒的最低 LQ、最低 RSSI 與最高功率](Preview/v431/flight.png) | ![依時間對齊的 LQ、RSSI 與功率即時曲線](Preview/v431/link.png) |

主儀表讀到有效 `RQly` 就會開始記錄，ARM 時重新計算。收到飛控解除 ARM 回報時，會保留最後約 30 秒。落地按 **5** 看 **FLIGHT**，再按 **5** 切到 **LIVE**。按 **6** 查看圖例。若先拔電，未收到解除 ARM 回報，就沒有這趟的快照。

- 最右側是最新一格。每格 0.5 秒，記錄最低 LQ、每次取樣較強天線的最低 RSSI，以及最高 `TPWR`。同一格內的極值可能出現在不同時刻。FLIGHT 左側列出這段時間的極值，LIVE 顯示目前讀數。
- 紅色 **LOSS** 表示觀測到遙測中斷，或有效的 RQly 歸零。**DROPS** 是中斷次數。琥珀色 **GAP** 表示缺值或暫停取樣。**LOW LQ** 累計 LQ 處於警戒或危險範圍的時間。時長均為估算，無法單憑掉訊確認飛控進入 failsafe。
- 比較天線時，請固定機型、距離、方向、高度、封包率及功率設定。Solis 無法辨識目前使用的天線，也不會寫入 SD 卡。請在下一次 ARM、切換模型、進入 SIM、啟用 LampTest 或重開機前保存讀數。

## 電腦模擬器

| Sakura | Route 66 | Powder |
| :---: | :---: | :---: |
| ![Sakura 湖面上的雙搖桿顯示](Preview/v413/sim-08.png) | ![Route 66 沙漠公路](Preview/v413/sim-09.png) | ![Powder 滑雪道](Preview/v413/sim-12.png) |

複製一個合適的模型，將副本命名為 `SIM`。**只在副本上**關閉 Internal RF 和 External RF，確認沒有接收機連線，並保持 `LampTest` 關閉。選用 Solis3，接電腦時選 USB Joystick (HID)。單獨插入 USB 不會觸發這個頁面。

左側顯示偏航和油門，右側顯示橫滾與俯仰，拖尾保留最近的桿量變化。中央顯示油門百分比與長條，頂端計時器記錄這次練習時間。

橫滾會讓畫面傾斜，偏航會帶動視角左右移動，俯仰和油門則改變視角與速度。開啟 `Still` 會凍結風景，搖桿讀值仍會即時更新。畫面依遙控器輸入變化，實際飛行反應則由電腦模擬器的 Rates、死區和物理模型決定。

若要直接在遙控器上玩 **AfterGlow** 模擬器，請建立獨立的 **ARCADE** 模型，關閉內外 RF，使用 **GlowFly** Widget。

## 音效與 RGB

- **聲音** — `SoundSet` 可選 1 Ceramic、2 Boost、3 Arcade、4 Ratchet 或 5 Orbit。ARM 和 DISARM 音效依飛行模式遙測的確認變化播放。進入 SIM 和飛行模型各有提示音。開啟 `LinkSnd` 可加入連線和斷線聲。`NoChime` 可關閉進入與事件音效，低電壓三連音由 `BatAlarm` 獨立控制。
- **燈效** — Widget 會自行載入 RGB 驅動。可在 **MDL → Model Setup → Customizable Switches** 檢查各按鍵的 ON、OFF 兩種 **Lua Override** 設定。請保留必要的安全指示。要停用內建燈效可開啟 `NoLED`。電源指示燈可能仍維持綠色。內建燈效沿用 Widget 的 `Cells` 設定。若單獨執行 `rgb.lua`，新版 `CELLS` 表預設為空，請自行填入模型對應的串數以啟用獨立電壓燈號。
- **斷線後** — 近期已確認解除 ARM 且未再次提出 ARM 請求時，紅色斷線燈會保留約三秒，再用一秒淡回主題色。若飛行中斷訊且狀態仍不明，即使螢幕已回待機，燈效仍可能持續示警。
- **地面檢查** — 飛機斷電時，暫時將 `LampTest` 指派給空閒來源並啟用，確認 **TEST** 與警示燈後清除指派。SIM 模式下，偏航亮點會在按鍵 1 至 3 間移動，橫滾亮點則在 4 至 6 間移動。油門與俯仰會改變亮度。韌體開機時，Solis 接管前可能短暫閃燈。

## 常見問題

| 狀況 | 建議檢查 |
| --- | --- |
| 接收機已供電，畫面仍在待機 | 確認接收機有連線，`RQly` 或 `LQ` 大於零。重新搜尋遙測，保留標準 CRSF 感測器名稱。 |
| 沒有水平儀、電壓或模式 | 檢查 `Ptch`、`Roll`、`RxBt`、`FM`。電流與耗電量使用 `Curr`、`Capa`。 |
| **NAV ERR**、**SCOPE ERR**、**CHECK SCOPE / NAV** 或 **SD ART** | 補齊同版本 Solis3 資料夾內的 `nav.lua`、`scope.lua` 與所有圖檔。安全退出後重開機。 |
| **SIM LOAD ERROR** | `CHECK SKY` 請檢查 `Sky/`，`CHECK ART` 請檢查 `Art/` 與同層 PNG，`CHECK SIM.LUA` 請檢查 `sim.lua`。重新複製同版本的完整 `Solis3` 資料夾，再安全退出並重開機。 |
| SIM 風景不動 | 確認已關閉 `Still`。若搖桿有反應但背景仍卡住，請核對 `Sky/` 與 `sim.lua` 是否為同一版本。 |
| 按鍵無反應或燈色互相覆蓋 | 檢查 SW1–SW6、`NoKeys`、`NoLED`、燈號測試指派和重複的 RGB 特殊功能。 |
| **NO FLIGHT** | 記憶體中沒有電池或飛行紀錄。請確認目前模型有收到可用遙測。 |

Solis 源自 Lucas Weakley 的 **V12FlightTest 1.1**，詳見 [MIT 授權](COPY/WIDGETS/Solis3/LICENSE.txt)。EdgeTX、Betaflight、ExpressLRS 均為獨立專案。
