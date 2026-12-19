# Solis + AfterGlow Simulator

**HelloRadioSky V12 Max · EdgeTX · 320 × 240**  
Follow a flight, check a USB stick input or race through Meridian using the same radio. Pick the model that matches what you want to do.

| Flight telemetry | PC stick monitor | On-radio FPV simulator |
| :---: | :---: | :---: |
| ![Daybreak flight instruments on a 4S quad](Preview/v37/flight.png) | ![Apex runway and two stick traces](Preview/v37/sim.png) | ![Sport turning through Meridian](Preview/v37/arcade.png) |
| Your flight model · **Solis3** | `SIM` · **Solis3** | `ARCADE` · **GlowFly** |

[Downloads](#downloads) · [Solis Signature](#solis-signature) · [Solis interface](#solis) · [Six themes](#six-themes) · [AfterGlow](#afterglow-simulator) · [Installation](#installation) · [繁體中文](#快速安裝) · [Illustrated PDF](Solis-AfterGlow-Quickstart.pdf)

## Downloads

| Choose one | Inside the ZIP |
| --- | --- |
| **[Complete system · 完整套件](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/Solis-AfterGlow-V12-3.7.0-HF5-1.02-Signature-HF1.zip)** | Solis 3.7.0 HF5, AfterGlow 1.02 Community, both manuals, six themes and Solis Signature |
| [Solis 3.7.0 HF5 · 儀表板單獨下載](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/Solis-V12-v3.7.0-HF5-Community-Signature-HF1.zip) | Flight dashboard, GPS, summaries, PC stick monitor, sounds, optional EdgeTX themes and Solis Signature |
| [AfterGlow 1.02 Community · 模擬器單獨下載](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/AfterGlow-Simulator-V12-v1.02-Community-Guide-3.7.0-HF5.zip) | The playable FPV simulator, nine assignable switches, Meridian map and replay tests |

**Already running Solis?** [Solis Signature HF1 · 開關機暗部修正](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/Solis-Signature-V12-IMAGES-HF1.zip) contains just two PNGs. [See the screens and installation steps](#solis-signature).

**Update to Solis 3.7.0 HF5** · [From HF3 or HF4 · 只更新 main.lua](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/Solis3-v3.7.0-HF5-ModelTheme.zip) or [from HF2 · 含 SIM 修正](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/Solis3-v3.7.0-HF5-From-HF2.zip). Back up the matching files and copy the contents into `/WIDGETS/Solis3/`. Eject safely and restart. Earlier versions should use the full Solis download.

[SHA-256 checksums](https://github.com/ViVtor666/Solis-V12/blob/main/downloads/SHA256SUMS) · [Previous packages](https://github.com/ViVtor666/Solis-V12/tree/main/downloads) · [Release notes](#release-notes) · [Test coverage](CHECKS.txt)

Widget screenshots below come from the shipped Lua widgets running with simulated inputs at the radio’s native resolution. The AfterGlow desktop renderer approximates the firmware font. The short motion preview enlarges the sky for visibility.

## Solis Signature

| Power on · 開機 | Hold to power off · 關機倒數 |
| :---: | :---: |
| ![Gold Solis emblem above the first light in the mountains](COPY/IMAGES/splash.png) | ![Simulated EdgeTX countdown over the same valley at dusk](Preview/v37/signature-countdown.png) |

**Signature HF1** fixes speckling in the dark sky and mountain shadows on the V12 Max. If you already use Signature, update both PNGs.

All six themes share one fixed pair of images. The sun rises over the mountains at startup and the last light fades in the same valley at shutdown. Keys **4 / 5** still switch the widget theme. EdgeTX draws the power symbol and timer over the [shutdown background](COPY/IMAGES/shutdown.png). The preview on the right simulates the countdown. The firmware controls the final power screen.

**Install just the artwork.** Back up `/IMAGES/splash.png` and `/IMAGES/shutdown.png` on your SD card. Open the [two-file ZIP](https://github.com/ViVtor666/Solis-V12/raw/refs/heads/main/downloads/Solis-Signature-V12-IMAGES-HF1.zip) or `COPY/IMAGES` in either Solis package. Copy both PNGs into the existing `/IMAGES/` folder, replacing only the two matching files. Eject safely and restart. To undo the change, restore both originals.

**Signature HF1** 修正 V12 Max 開關機時天空和山腳的暗色雜點。已安裝前一版的使用者只需要更新兩張 PNG。

**六個主題共用一組開關機畫面。** 開機是晨光，關機是同一片山谷的餘暉。按 **4 / 5** 仍可切換 Widget 主題。右圖是關機倒數模擬，電源符號、倒數環和最後一幕由 EdgeTX 繪製。

只更新圖片時，先備份 SD 卡 `/IMAGES/` 裡的兩張原圖。將小更新包或完整套件 `COPY/IMAGES` 內的 `splash.png` 和 `shutdown.png` 複製到原資料夾，只覆蓋同名檔。安全退出後重開機。還原時拷回備份即可。

## Solis

[English field guide](SOLIS.md) · [繁體中文使用手冊](SOLIS.zh-TW.md) · [Flight dashboard](#flight-dashboard) · [GPS](#gps-navigation) · [Summary](#flight-summary) · [PC SIM](#pc-simulator) · [Controls](#six-keys)

### From power-up to landing

| Before the first link | Flight controller connected | After disarming |
| :---: | :---: | :---: |
| ![Orbit standby before a link](Preview/v37/standby.png) | ![Apex telemetry with a low link warning](Preview/v37/Apex-flight.png) | ![Eclipse flight summary](Preview/v37/summary.png) |
| Model, clock and TX battery float over the landscape. | The dashboard appears once telemetry is available. | Review the flight or push the centered pitch stick forward to dismiss. |

The home page follows telemetry. **NO LINK** means the radio is waiting for the first connection. A previously connected aircraft going offline shows **TELEM LOST** in yellow. Losing telemetry cannot prove a disarm or failsafe. The last available record can still be checked on the radio.

### Six keys

| 1 · Home | 2 · GPS | 3 · Flight |
| :---: | :---: | :---: |
| ![Keys numbered on the home screen](Preview/v37/keys.png) | ![North-up GPS position and trail](Preview/v37/gps.png) | ![Live flight data without GPS](Preview/v37/live.png) |
| Return to the dashboard or standby. | Open the map or inspect the stored track. | Read live figures or reopen the latest record. |

**4 / 5** cycle backward and forward through six themes. **6** shows the key guide for six seconds. Count from left to right across the speaker. On the `SIM` model only **4 / 5** change the theme. GlowFly uses its own assignments.

The shortcuts read the V12 switch sources. Existing mixes and special functions can still respond to those buttons. Review those assignments first. Use `NoKeys` to turn off the automatic shortcuts or choose an unused `MapKey` for GPS. See [all key behaviors](SOLIS.md#six-keys).

### Flight dashboard

| Power and mode | Camera compensation | Link warning |
| :---: | :---: | :---: |
| ![14.7 V pack, armed in AIR mode](Preview/v37/flight.png) | ![Camera tilt set to thirty degrees](Preview/v37/camera.png) | ![LQ 64 with the amber low-link lamp](Preview/v37/warning.png) |

- **Left** shows pack voltage, average voltage per cell, consumed mAh and current if reported. Set `Cells` manually when the inferred count is ambiguous. Average cell voltage cannot identify the weakest cell.
- **Center** shows a fixed aircraft reference, bank scale and moving pitch ladder. Below it are battery, arm state, mode and warning lamps.
- **Right** shows LQ, SNR and RSSI in dBm for the control link. The RF packet rate, yaw rate and transmit power sit along the footer.
- **Missing data** appears as dashes. A temporary gap in flight-mode telemetry can hold the prior arm label briefly while the other inputs remain consistent.

#### Match the camera angle

| Pitch up · +72° | Pitch down · −72° | Inverted · 180° roll |
| :---: | :---: | :---: |
| ![Apex extreme nose-up view](Preview/v37/pitch.png) | ![Aurora nose-down view](Preview/v37/dive.png) | ![Orbit inverted view](Preview/v37/inverted.png) |

Start with `CamTilt` at zero. With the props removed, raise the nose and check that the horizon moves down. Roll right and check that its right edge moves up. Set `RawPitch` only if the pitch sign is reversed. Then enter the aircraft camera’s upward tilt in degrees. The flight widget and the playable simulator have separate camera settings.

### Arming and failsafe

| Readout | What to check |
| --- | --- |
| **ARM BLOCK** | The controller reported an arming block. Check Betaflight OSD Warnings for the cause. |
| **THR HIGH** | A local ARM request coincided with raised throttle while disarmed. Verify the configured `ArmCH` and throttle position. |
| **FAILSAFE** | The flight controller reported a failsafe. The widget does not select the failsafe procedure. |
| **NO RESCUE** / **RTH** | A supported mode marker reports unavailable rescue or an active return. |
| **ATT LOST** | Attitude telemetry is missing or stale. Other instruments can remain available. |

`ArmCH` at 0 uses CH5. Select 1–16 for another active-high ARM output, or −1 to disable the local advisory. The [field guide](SOLIS.md#arming-and-warnings) explains legacy mode strings and what can be inferred about arming.

### Alerts and signal loss

| Offline | Last flight available | Reopened summary |
| :---: | :---: | :---: |
| ![Yellow TELEM LOST over the forest](Preview/v37/loss.png) | ![Last record duration on the offline page](Preview/v37/last.png) | ![Recalled Orbit summary](Preview/v37/recall.png) |

The default visual thresholds are **3.50 / 3.30 V per cell** and **70 / 40% LQ**. With `BatAlarm` enabled, a sustained average below 3.40 V per cell for more than two seconds triggers three beeps once. Check your own battery and telemetry settings before using the readouts.

### GPS navigation

| In flight | At the end of a flight | No GPS sensor |
| :---: | :---: | :---: |
| ![Live position, home and track](Preview/v37/gps.png) | ![Final map with the flight minima](Preview/v37/map-final.png) | ![Air65 reporting no GPS](Preview/v37/no-gps.png) |

Press **2**. For a home point, wait for **GPS READY** while disarmed. Solis needs valid coordinates and at least six satellites before the detected arm transition. A late fix can start a track without a home point. The map scales to the route and keeps north at the top.

**HOME** is distance in meters. **TO HOME** is a bearing from north. Relative altitude uses the same height source across the flight. A stale position can show **LAST FIX**. This local plot provides no obstacle, terrain or aircraft-control information.

### Flight summary

Press **3** while flying to check the current record. After a confirmed disarm the summary opens automatically. Read the minimum pack voltage, minimum average cell voltage, peak current, minimum LQ and RSSI, reported mAh and available GPS extrema. Center pitch and push forward to close.

You can unplug the aircraft, then use **2** for the map and **3** for flight data while keeping the same widget session. An interrupted record is marked **PARTIAL**. The most recent record lives in memory and can be replaced by a new flight, model change or restart.

### Six themes

Choose **Widget Settings → Default Theme** on each model, including `SIM`. The choice appears immediately and returns whenever you reload the model or restart the radio. A firmware that omits display labels may show `Theme` in the same slot. Keys **4 / 5** change the current view temporarily. They leave the saved number alone.

The EdgeTX menu palette and Signature power screens are independent of Solis. The **Theme tip (s)** field sets how long the theme name appears when using 4 / 5 on the ground. Leave it at 0 for the original 1.4 seconds, or choose 1–5 seconds. The existing KeyHint and NoKeys settings keep their positions.

| Standby | Flight | PC SIM |
| :---: | :---: | :---: |
| **01 · Orbit** | Earth at night | Theme 1 |
| ![Orbit standby](Preview/v37/Orbit.png) | ![Orbit flight instruments](Preview/v37/Orbit-flight.png) | ![Orbit PC stick display](Preview/v37/Orbit-sim.png) |
| **02 · Aurora** | Northern lights | Theme 2 |
| ![Aurora standby](Preview/v37/Aurora.png) | ![Aurora flight instruments](Preview/v37/Aurora-flight.png) | ![Aurora PC stick display](Preview/v37/Aurora-sim.png) |
| **03 · Eclipse** | Sunlit fjord | Theme 3 |
| ![Eclipse standby](Preview/v37/Eclipse.png) | ![Eclipse flight instruments](Preview/v37/Eclipse-flight.png) | ![Eclipse PC stick display](Preview/v37/Eclipse-sim.png) |
| **04 · Daybreak** | Blue lake at sunrise | Theme 4 |
| ![Daybreak standby](Preview/v37/Daybreak.png) | ![Daybreak flight instruments](Preview/v37/Daybreak-flight.png) | ![Daybreak PC stick display](Preview/v37/Daybreak-sim.png) |
| **05 · Apex** | Coral summit | Theme 5 |
| ![Apex standby](Preview/v37/Apex.png) | ![Apex flight instruments](Preview/v37/Apex-flight.png) | ![Apex PC stick display](Preview/v37/Apex-sim.png) |
| **06 · Canopy** | Forest clearing | Theme 6 |
| ![Canopy standby](Preview/v37/Canopy.png) | ![Canopy flight instruments](Preview/v37/Canopy-flight.png) | ![Canopy PC stick display](Preview/v37/Canopy-sim.png) |

### PC simulator

Create a separate model named **`SIM`**, switch off both RF modules and check that there is no live receiver link. Select **Solis3** and use USB Joystick for the computer. The left indicator shows yaw and throttle, the right shows roll and pitch, and the dial reads throttle. Watch the recent stick trails as you return to center.

![Daybreak birds in motion over the lake, followed below by Aurora's passing meteor](Preview/v37/sky.gif)

**HF3 motion detail** · The three birds above Daybreak now move as a flock with staggered wingbeats. A single meteor crosses Aurora and disappears. Both effects are hidden when `Still` is on. The Eclipse sky stays quiet. [Run the frame checks](tests/solis/sky.py).

### Audio and LEDs

Choose a paired ARM and DISARM cue with `SoundSet`. The choices are **Ceramic**, **Boost**, **Arcade**, **Ratchet** and **Orbit**. `NoChime` silences the effects independently of the battery alarm. `LinkSnd` is optional if EdgeTX already announces link events. [Listen to the pairs](Preview/Pairs.wav) · [Model and SIM cues](Preview/ModelTones.wav)

Solis3 loads its own RGB driver. Disable legacy or competing LED scripts. On supported firmware check the ON and OFF Lua Override settings for the six customizable switches. After a recent confirmed disarm with no new ARM request, the loss effect can fade back to the theme. An unresolved airborne link loss keeps its separate warning. [RGB setup and checks](SOLIS.md#audio-and-rgb)

## AfterGlow Simulator

[English pilot guide](AfterGlow/README.md) · [繁體中文飛行手冊](AfterGlow/zh-TW.md) · [Course map](AfterGlow/Meridian.png)

**AfterGlow runs on the V12 Max itself.** Create a separate model named **`ARCADE`**, keep both RF modules off and confirm there is no receiver link. Select the **GlowFly** widget in one full-screen zone. No computer is needed to fly a lap.

### Flight display

| On the pad | Through Twin A | Lap two |
| :---: | :---: | :---: |
| ![Gates pad with AIR selected](Preview/v37/arcade-ready.png) | ![Turn toward checkpoint five](Preview/v37/arcade.png) | ![Second lap and a best of 1 minute 30.24 seconds](Preview/v37/arcade-lap.png) |

At the top, follow elapsed time, checkpoint progress, mode, next target and distance. At the bottom, watch height, throttle and speed. The gold target points to the next gate. The cyan guide helps place the approach.

### Controls

| First launch | Conflicting switches | Stick shortcuts disabled |
| :---: | :---: | :---: |
| ![Community setup screen](Preview/v37/arcade-setup.png) | ![Conflicting button assignment](AfterGlow/Screens/AfterGlow-Conflict.png) | ![Reset assignment required](AfterGlow/Screens/AfterGlow-Reset.png) |

A new Community widget starts with **all nine switch assignments empty**. Hold the wheel, select the outlined widget and open **Widget settings**. Pick a field and move the control to its active position. Give Arm a dedicated switch.

| Switch field | What happens | Suggested control |
| --- | --- | --- |
| `Arm` | Switch OFF → ON to start the simulated motors. Release to cut power. See the manual Reset exception below. | A dedicated maintained switch |
| `Angle` | Self-level while active. With neither mode selected, you fly AIR. | One position of a three-way lever |
| `CrashFlip` | Requests Turtle recovery after disarming and settling upside down. | Another position on the same lever |
| `Reset` | Return to the current pad and end the run. Arm may stay on during this action. | A momentary key within reach |
| `Prev` / `Next` | Move between the five launch pads and start over. | Two buttons, or opposite ends of another lever |
| `Tune` | Swap Sport and Whoop for this session, returning to the pad. | A momentary key |
| `Pause` | Pause or resume flight or recovery. | A momentary key |
| `FPS` | Show the refresh rate and worst frame interval while active. | A maintained switch |

| Preference | Effect |
| --- | --- |
| `Whoop` | Start in Whoop. Turn it off to start in Sport. |
| `NoSticks` | Disable shortcuts while keeping flight axes. Assign Reset first. |
| `FreeOnly` | Keep gate scoring in either direction with timing and route guidance off. |
| `Mute` / `LiteSnd` | Silence motor sound or narrow its pitch range. Start at low volume. |
| `NoLED` | Disable the simulator’s lighting output. |

**Stick shortcuts** · Disarm and lower throttle fully. On a launch pad, move roll fully left or right and return to center to change pads. With FPS unassigned, hold full right yaw for 0.8 s on the pad to toggle it. To reset after a crash, hold full left yaw for 1 s while disarmed and throttle down. Center yaw afterwards.

### First flight

| 1 · AIR | 2 · ANGLE | 3 · Armed |
| --- | --- | --- |
| ![ARM AIR at the pad](AfterGlow/Screens/AfterGlow-Ready.png) | ![ARM ANGLE after switching](AfterGlow/Screens/AfterGlow-Angle.png) | ![Armed and waiting for throttle](AfterGlow/Screens/AfterGlow-Armed.png) |
| Centering the right stick stops rotation and retains tilt. | Centering brings the quad back toward level. You control altitude. | Increase throttle to lift off. |

1. Leave **Arm off** and **CrashFlip off**. Lower throttle and center roll and pitch. Wait at least 0.15 s for **ARM AIR** or **ARM ANGLE**. Move Arm to the active position. If already active at startup, switch it off first.
2. **Mode 2** uses throttle and yaw on the left, pitch and roll on the right. Ease just above hover, then back off to level out. Try the GATES pad in ANGLE. The upward camera tilt puts a level horizon below center.
3. In flight, switch between AIR and ANGLE without resetting. Selecting CrashFlip in flight shows **FLIP LOCKED**. Switching Arm or CrashFlip during a pause can cut power on resume. A background interruption or a gap over 240 ms returns you to the pad.
4. At the end, lower throttle and disarm. Select the correct flight model and complete your normal preflight checks before powering any aircraft.

#### Restart from the pad

Press your assigned **Reset** with Arm still on and CrashFlip off. Keep throttle below **5%** for at least **0.15 s** and center roll and pitch. Wait for **ARMED** before raising throttle. High throttle leaves you on the pad with **HOLD THR LOW**. An off-center right stick shows **STICKS**.

This shortcut applies to a manual simulator reset. On startup, after returning from the background, after an RF lockout or after changing pad or aircraft, start with Arm off and use a fresh OFF → ON transition.

### Recovery

A powered impact flashes **HIT ARMED**. The controls remain live. Counter the rotation and add throttle to arrest the drop. Cutting power lets the quad tumble or slide. If it rests upright, rearm at low throttle. If it rests upside down, use the sequence below or reset.

| 1 · Wait for rest | 2 · Select CrashFlip | 3 · Roll or pitch |
| --- | --- | --- |
| ![INVERTED and SELECT FLIP](AfterGlow/Screens/AfterGlow-Inverted.png) | ![ARM FLIP](AfterGlow/Screens/AfterGlow-Flip.png) | ![MOVE R STICK](AfterGlow/Screens/AfterGlow-Turtle.png) |
| Throttle down, Arm off and AIR selected. | With the right stick centered, engage Arm when **ARM FLIP** appears. | Push past halfway and center the stick. |
| **4 · Wait for the pulse** | **5 · Return to AIR** | **6 · Resume** |
| ![FLIPPING](AfterGlow/Screens/AfterGlow-Flipping.png) | ![SELECT AIR](AfterGlow/Screens/AfterGlow-Upright.png) | ![UPRIGHT and ARM AIR](AfterGlow/Screens/AfterGlow-Rest.png) |
| If still inverted, center and try another direction. | Release CrashFlip, then turn Arm off. | Check low throttle, rearm and lift off. |

If you skipped CrashFlip, use Reset or full left yaw for one second at minimum throttle while disarmed. Recovering in place keeps the lap running. Reset ends it.

### Meridian

| GATES | RUSH | HIGH |
| --- | --- | --- |
| ![Gates and ground guide](AfterGlow/Screens/AfterGlow-Gate.png) | ![Turning onto the RUSH line](AfterGlow/Screens/AfterGlow-Rush.png) | ![Approaching the top opening](AfterGlow/Screens/AfterGlow-High.png) |
| Aim at the gold marker. | Roll level as you enter the straight. | Climb before the double gate. |


[![Meridian map with numbered gates, rooftop dive, orbit and Split-S](AfterGlow/Meridian.png)](AfterGlow/Meridian.png)

**Start** from GATES and cross 01 northbound. The upper left shows lap time and the next required checkpoint. The upper right gives the next cue and distance. A cyan line follows the ground. Use the gold marker for height and direction. The three bottom fields show altitude above ground level, throttle percentage and three-dimensional speed.

| Section | Line to fly |
| --- | --- |
| 01–04 | Cross the first pair. Climb over the hangar and dive through the 10 × 10 m opening in the 8.4 m roof at 03. Exit north, then turn west. |
| 05–07 | Pass TWIN A westbound, circle the orange pylon clockwise and cross the virtual 06 line eastbound on the north side, below 17 m. Exit west through TWIN B. |
| 08–16 | Weave south, turn back and run north through six RUSH gates under the bridge. |
| 17–22 | Take the long northern straight, turn south at SPIRE and fly through the lower passage. |
| 23–25 | Go north through HIGH at 11–18 m. Reverse through LOW heading south at 0–7 m. Pass 25 westbound and cross 01 northbound again to finish. |

The direction and sequence count. Choose your own maneuver between gates. Correct **WRONG WAY** by coming back through in the indicated direction. Launch pads are **GATES**, **HANGAR**, **ORBIT**, **RUSH** and **SPIRE**. The practice ORBIT pylon is separate from the race pylon. The SPIRE practice pad faces opposite the timed direction.

Best laps are tracked separately by craft for the current widget session. A negative split means faster than the same point on your best lap. Pauses stop the clock. Recovery time counts. Reset, changing pad or changing craft ends the run. Reloading the widget or powering down clears records.

### Airframes

| Whoop · First gate | Sport · Last RUSH gate |
| :---: | :---: |
| ![Whoop lining up for the first gate at 20 km/h](Preview/v37/arcade-whoop.png) | ![Sport at checkpoint 16 at sunset](AfterGlow/Screens/AfterGlow-Sunset.png) |
| 2.4 m altitude · 35% throttle | 3.1 m altitude · 27% throttle |

The Whoop uses a 25° camera and a higher hover point. Use **Tune** to switch aircraft at the current pad. This ends the active run.


| Level flight | Sport | Whoop |
| --- | ---: | ---: |
| Camera uptilt | 30° | 25° |
| Hover throttle | 24% | 32% |
| Height lost after 1 s at zero throttle, stationary start | 5.53 m | 6.31 m |
| Height lost after 1 s at zero throttle, starting at 54 km/h | 4.23 m | 5.97 m |
| Upward speed 50 ms after going from hover to full throttle | 2.26 m/s | 1.16 m/s |

Sport carries speed through a throttle cut. Whoop slows and drops sooner. For a drill, climb to 8 m in ANGLE, reduce to half hover for half a second and catch the drop. Repeat with Tune. Both profiles use AIR center rates of 140/140/120 °/s, maximum 680/680/540 °/s and expo 0.30 for roll/pitch/yaw. ANGLE limits commanded tilt to 45°.

The flight model adds downward acceleration below hover for training. The figures above are simulator outputs with level attitude and steady initial motor speed. Wind, battery sag, individual propeller flow and permanent damage are omitted. Do not use these numbers to estimate real-world recovery margins or PID settings.

## Installation

1. Back up the SD card, power off the aircraft and extract one [download](#downloads). Open its **COPY** folder.
2. Merge `WIDGETS/Solis3` and/or `WIDGETS/GlowFly` into the matching directory on the card. Install `SOUNDS/SOLIS` for Solis cues. The card should contain `/WIDGETS/Solis3/main.lua` or `/WIDGETS/GlowFly/main.lua` directly.
3. Optionally install the individual folders from `THEMES`. For [Solis Signature](#solis-signature), back up both originals and copy the two PNGs from `COPY/IMAGES` to `/IMAGES/`. Keep all other files in place.
4. Eject safely and reboot. Choose one full-screen layout on each model, hide the top bar, trims, sliders and flight mode, and add the intended widget. Use App mode if required.

**On macOS**, if Finder offers only Replace, open each product folder and copy its contents to the corresponding folder. Keep other widgets, scripts, models and radio settings intact. Nothing in these kits requires replacing `SCRIPTS` or reinstalling ExpressLRS.

### Upgrade

- **Solis 2.x** uses the old widget name. Install **Solis3** alongside it, select the new widget and review the model’s cell count, ARM channel, horizon and alarm settings. Disable any old Solis LED driver to prevent two scripts controlling the same lights.
- **Solis 3.x** users should update the whole Solis3 file set unless already on 3.7.0 HF2, HF3 or HF4. Recheck the six theme numbers after upgrading a build that included Midnight.
- **GlowFly** users can update the eight Lua files in place. Review switch assignments before using the simulator. The ZIP does not supply a model file.

### Check on the bench

Remove propellers for bench checks. Confirm the aircraft model, switches, cell count, attitude directions and received values. Verify separate RF-off models for the USB display and the on-radio simulator. Check your flight model again before connecting an aircraft.

## 快速安裝

[完整套件和單獨下載](#downloads) · [Solis 儀表板詳解](SOLIS.zh-TW.md) · [AfterGlow 操作與賽道](AfterGlow/zh-TW.md) · [中英圖解 PDF](Solis-AfterGlow-Quickstart.pdf)

先備份 SD 卡。解壓後打開 **COPY**，將 `Solis3`、`GlowFly` 分別合併至 SD 卡的 `WIDGETS`。音效放在 `SOUNDS/SOLIS`，系統主題可選裝。六套主題共用[同一組開關機圖](#solis-signature)。若 Finder 只有「取代」，請打開各產品資料夾，只覆蓋裡面的同名檔案。保留整個 `SCRIPTS`、模型設定和其他 Widget。

| 使用方式 | 模型和 Widget | 主要操作 |
| --- | --- | --- |
| 實機飛行 | 既有飛行模型搭配 Solis3 | 1 首頁、2 GPS、3 飛行數據、4 / 5 換主題、6 說明 |
| 電腦模擬器 | SIM 搭配 Solis3 | 關閉內外射頻，使用 USB Joystick。4 / 5 換主題 |
| 機上模擬器 | ARCADE 搭配 GlowFly | 關閉內外射頻，確認無接收機連線。在 Widget settings 自訂 Arm 和 Reset |

飛控回報解除武裝後會跳出摘要。右桿回中再向前推即可關閉。拔掉飛機電池後，留在同一個 Widget 工作階段仍能按 2 或 3 回看。紀錄保存在記憶體，切模型、重新開機或下一趟飛行都可能取代這筆資料。

已安裝 **3.7.0 HF3 或 HF4** 時，只需複製單檔更新包的 `main.lua` 到 `/WIDGETS/Solis3/`。從 HF2 升級請使用另含 `c1.png` 和 `c3.png` 的三檔更新包。先備份原檔，僅覆蓋同名檔案，安全退出後重開機。

在每個模型的 **Widget Settings → Default Theme** 設定預設主題，電腦搖桿模型 `SIM` 也能獨立設定。改完立即套用，切到別的模型再回來或重開機，都會回到儲存的主題。部分韌體會沿用舊欄位名 `Theme`。**4 / 5** 鍵只暫時切換，保留原設定。

EdgeTX 選單配色和 Signature 開關機畫面都與模型主題獨立。**Theme tip (s)** 只調整待機時按 4 / 5 顯示主題名稱的時間。0 沿用原來的 1.4 秒，也可選 1 至 5 秒。原有的 KeyHint 與 NoKeys 設定位置不變。

## Release notes

| Version | Highlights |
| --- | --- |
| **Solis 3.7.0 HF5** | The widget theme is independent of EdgeTX menu colors. Existing shortcut settings keep their positions. |
| **Solis 3.7.0 HF4** | Each model opens with its own Default Theme. Keys 4 and 5 preview a theme for the session. |
| **Signature HF1** | Corrected RGB565 shadow colors in both PNGs. Dashboard and simulator code unchanged. |
| **Solis Signature** | One startup and shutdown pair for every theme. Only the two images change on the SD card. |
| **Solis 3.7.0 HF3** | Animated Daybreak flock, clean Aurora sky, a single moving meteor and a clean Still mode. |
| **HF2** | Pixel-art PC SIM landscapes, sparse Eclipse sky and a new coral Apex summit. |
| **HF1** | Clean black disc on Eclipse standby. |
| **3.7 series** | Six coordinated themes, full-screen standby, flight recap, offline GPS review, six-key navigation, horizon and RGB updates. Midnight retired. |
| **AfterGlow 1.02** | Original Whoop descent, faster Sport descent and 5% more excess thrust above hover on both profiles. |
| **AfterGlow 1.01** | Sport 30° and Whoop 25° cameras, manual reset re-arm shortcut and mute controls. |

## Development

The SD payload lives in [COPY](COPY). The [test notes](CHECKS.txt) list the coverage and hardware limits. Run from the repository root using Python 3.10+ with NumPy, Pillow and Lupa for Solis. AfterGlow needs Lua 5.3 or 5.4.

```sh
python -B tests/solis/run.py COPY --no-images
python -B tests/solis/sky.py COPY
(cd COPY && lua ../AfterGlow/TESTS/run.lua)
python release.py
```

The last command builds the three Community archives, the HF2 through HF4 upgrades to HF5, the two-file Signature ZIP and a checksum file in `dist/`. Verify a download against the matching entry in [SHA256SUMS](https://github.com/ViVtor666/Solis-V12/blob/main/downloads/SHA256SUMS).

## Credits and licensing

Solis derives from **V12FlightTest 1.1 by Lucas Weakley**. The [original notice](COPY/WIDGETS/Solis3/LICENSE.txt) and [MIT license](LICENSE) are included. [Font licenses](Licenses) cover Inter and Space Grotesk. This independent community project is unaffiliated with the manufacturers or firmware projects.

[Back to downloads](#downloads) · [Solis](#solis) · [AfterGlow](#afterglow-simulator)
