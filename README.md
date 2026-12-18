# Solis + AfterGlow Simulator

**HelloRadioSky V12 Max · EdgeTX · 320 × 240**  
Fly with the Solis dashboard, check sticks in a PC simulator, or race the Meridian circuit directly on the radio. Switch between the three using your model list.

[Downloads](#downloads) · [Solis 2.4.4](#solis) · [AfterGlow Simulator 1.00](#afterglow-simulator) · [繁體中文快速安裝](#快速安裝) · [Quick start PDF / 中英圖解](Solis-AfterGlow-Quickstart.pdf)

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

Already running Solis 2.4.4? Add **AfterGlow alone** to keep your startup files and customized scripts intact. Both components work independently. Use **SIM → Solis** to check sticks while flying on a PC. Choose **ARCADE → GlowFly** to fly on the radio.

| Explore the interface | Jump to a section |
| --- | --- |
| **[Solis](#solis)** | [Flight dashboard](#flight-dashboard) · [Camera tilt](#match-the-camera-angle) · [Arming and failsafe](#arming-and-failsafe) · [Alerts](#alerts-and-signal-loss) · [USB stick monitor](#afterglow-sim) · [Audio and LEDs](#audio-and-leds) · [Startup](#startup-and-shutdown) |
| **[AfterGlow Simulator](#afterglow-simulator)** | [Flight display](#flight-display) · [Control bindings](#controls) · [First flight](#first-flight) · [Turtle recovery](#recovery) · [Meridian map](#meridian) · [Sport and Whoop](#airframes) |
| **Setup** | [Install Solis](#install) · [Upgrade Solis](#upgrade) · [Bench checks](#check-on-the-bench) · [Install AfterGlow](#installation) · [Troubleshooting](#troubleshooting) |

## Solis

**Flight dashboard · v2.4.4** · [Watch the 7-second preview](Preview/FirstLight.mp4) · [Hear both entry sounds](Preview/ModelTones.wav) · [繁體中文手冊](START-HERE.txt)

Solis brings a sunset attitude display, an animated stick monitor and a set of original sounds to the HelloRadioSky V12 Max. It runs as an EdgeTX widget. Your existing model, mixes and receiver binding stay in place.

| Flight | USB stick monitor · SIM | Offline |
| :---: | :---: | :---: |
| ![Seeker 3 banked right at sunset](Preview/flight.png) | ![Mode 2 sticks over the runway](Preview/sim.png) | ![Night landscape with TELEM LOST](Preview/bare.png) |

**Compatibility** · 320 × 240 color screen, Betaflight and ExpressLRS 3.x telemetry. Screenshots show simulated inputs in EdgeTX Companion 2.12.6 for V12. Physical LED mapping, speaker timing and firmware support can vary. Independent community project.

### Flight dashboard

| Air65 · 1S | Seeker 3 · 4S | Titan X5 · 6S |
| :---: | :---: | :---: |
| ![3.7 V, disarmed in Angle mode](Preview/air.png) | ![15.4 V, armed and level in Air mode](Preview/level.png) | ![20.8 V with low battery and low link warnings](Preview/warn.png) |

- **Left** — Pack voltage, average volts per cell, consumed mAh and current when available. Set `Cells` to the pack you fly. For the Seeker 3 above, 15.4 V ÷ 4 gives 3.85 V per cell. The **TX** percentage at the top estimates the radio’s own battery.
- **Center** — The gold wings stay fixed while the horizon moves. The pitch ladder and bank scale show orientation. The status strip below shows arming state and flight mode when the flight controller reports them.
- **Right** — LQ shows packet reception, SNR shows signal relative to noise, and RSSI shows received power in dBm. These describe the control link. DJI video quality is separate.
- **Footer** — RF packet rate, yaw rate and transmitter power. Missing values appear as dashes.

#### Match the camera angle

| Level · camera 0° | Level · camera +25° | Nose down 25° · camera +25° |
| :---: | :---: | :---: |
| ![Horizon centered on gold wings](Preview/level.png) | ![Horizon below the center with camera tilt applied](Preview/tilt.png) | ![Horizon centered while body pitch reads minus 25 degrees](Preview/tilteq.png) |

Set `CamTilt` to the upward angle of your camera mount, from 0° to 60°. In the middle image the quad is level, but the camera looks up. Pitch down by the same amount and the horizon returns to center. **P** and **R** keep showing airframe pitch and roll. Solis does not read the mount angle from the camera.

| Left bank · 30° | Nose up · 20° | Right bank · 30° |
| :---: | :---: | :---: |
| ![Left bank raises the left edge of the horizon](Preview/left.png) | ![Nose-up attitude moves the horizon down](Preview/up.png) | ![Right bank raises the right edge of the horizon](Preview/right.png) |

Turn on `Still` to freeze decorative motion while keeping attitude, values and alerts live.

### Arming and failsafe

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

### Alerts and signal loss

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

### Afterglow SIM

**Solis USB stick monitor** · For the playable on-radio simulator, jump to [AfterGlow Simulator](#afterglow-simulator).

| Low throttle · 8% | Stick movement · 92% |
| :---: | :---: |
| ![Centered steering with low throttle at the runway](Preview/sim.png) | ![Both stick trails, throttle arc and numeric axis inputs](Preview/sim-turn.png) |

The left pad tracks yaw and throttle. The right tracks roll and pitch. Trails show recent stick movement, the center dial shows throttle, and the clock tracks the session. The skyline responds to local inputs, so game rates and dead zones can make the aircraft behave differently.

**To enter SIM**, select a model named exactly `SIM` with both RF modules off, no active link and LampTest off. Solis stays on the flight page if it cannot verify the RF state. Selecting USB Joystick (HID) alone will not switch views. [Set up a separate SIM model](#check-on-the-bench).

### First Light · v2.4.3

Choose a model and listen for two notes. Two rising notes identify SIM. Two falling notes identify a flight model, even when switching between flight models. The cue plays when the selected model’s Solis page first appears. Plugging in USB alone won’t replay it.

| SIM · 0.288 s | Flight · 0.326 s | Preview both |
| :---: | :---: | :---: |
| [![SIM with runway and stick positions](Preview/sim.png)](COPY/SOUNDS/SOLIS/ssim.wav) | [![Offline flight page at night](Preview/bare.png)](COPY/SOUNDS/SOLIS/smodel.wav) | [![SoliFX slot 08 SIM and Model](Preview/ModelTones.png)](Preview/ModelTones.wav) |

- **SIM lights** start at the speaker and sweep outward over about 1.15 seconds, blending into the live sticks. Equal pitch deflections up and down now give the same brightness at a fixed roll and animation phase. Idle updates are limited to 10 Hz after the sweep.
- **Flight lights** show a 2.75-second sunrise when the aircraft is offline. Live telemetry takes priority. The [video](Preview/FirstLight.mp4) visualizes the six LED outputs from the V12 simulator.
- **Audio** skips the entry cue while armed, during an arming block, high throttle advisory or failsafe, or when a battery, link or lamp-test warning is active. Set `NoChime` to silence the widget’s entry and event sounds. The separate battery alarm still follows `BatAlarm`. The Ceramic ARM sound and Light Echo startup melody are unchanged.

> [!IMPORTANT]
> **Known issue · startup LEDs** — The six keys may flash red or purple during the EdgeTX splash or a startup warning, before Solis controls them. This has been observed on a V12 Max with EdgeTX 2.12.6. Setting both colors to black did **not** reliably stop it. [How to adjust the colors](#startup-leds)

### Audio and LEDs

[Hear Light Echo, both entry tones and alerts · 12 seconds](Preview/Chimes.wav) · [Compare all five ARM and DISARM pairs](Preview/Pairs.wav)

| SoliFX · ARM pairs | SoliFX · alerts | SoliLED · diagnostics |
| :---: | :---: | :---: |
| ![Ceramic, Boost, Arcade, Ratchet and Orbit](Preview/FXcheck.png) | ![Low battery selected for preview](Preview/BatteryCheck.png) | ![Six switches and optional decorative LED channel](Preview/LEDcheck.png) |

With the aircraft powered off, open **SYS → Tools** on the radio.

- **SoliFX** — Turn the wheel to choose a cue and press to play. Slots 01–05 preview paired sounds. Slot [06](Preview/BatteryCheck.png) plays the battery warning. Slot 07 plays link events. Slot **08 SIM / Model** plays both entry cues in order. Slots 09 and 10 play startup and shutdown. Previewing leaves your saved `SoundSet` unchanged.
- **Flight sounds** — Set `SoundSet` to 1 Ceramic, 2 Boost, 3 Arcade, 4 Ratchet or 5 Orbit. ARM and DISARM follow recognized transitions in fresh flight-mode telemetry. Flipping a switch alone does not trigger them. `LinkSnd` enables connection cues. `NoChime` silences widget cues while leaving `BatAlarm` independent.
- **SoliLED** — The first six steps test SW1–SW6. Step seven checks the optional decorative channel. The pulse tests all available channels. RAW + CFS should total six if the firmware accepts every switch command.

#### Check the SIM lights

Face the radio and hold the throttle steady. Sweep yaw slowly across the left stick. The coral highlight should slide **SW1 → SW2 → SW3** from left to right, with equal brightness at opposite ends. With yaw centered, SW2 is brightest and SW1 matches SW3. Raising throttle lifts all three without losing the moving highlight. Move roll left to right and check that the blue highlight moves from SW4 through SW5 to SW6. Center roll and compare full forward and back pitch. Both ends should be equally bright. A slow pulse near neutral is intentional.

#### Startup LEDs

With the aircraft off, check the active model under **MDL → Model Setup → Customizable Switches**. Record the original settings. Choose the ON and OFF colors you prefer for SW1–SW6. Enable both **Lua Override** options for keys you want Solis to control. Keep any safety-critical indicators visible. Leave switch type, groups, startup state and control assignments alone. Repeat for each model as needed.

These settings change the underlying switch colors. They cannot guarantee a dark boot. The exact cause of the early flashing is still open. Leave startup warnings enabled. If the lights settle when the dashboard appears, no further change is required. If flashing continues on the dashboard or during HID use, check for duplicate RGB scripts in Special Functions and Global Functions, then run SoliLED with the aircraft off. Use one LED driver at a time.

**Power light** · On the [V12 board](https://github.com/EdgeTX/edgetx/blob/v2.12.6/radio/src/targets/hrs/v12/hal.h#L347-L371) the power/status GPIOs are separate from the RGB strip. [Lua channel 0](https://github.com/EdgeTX/edgetx/blob/v2.12.6/radio/src/lua/api_general.cpp#L2985-L3017) addresses an auxiliary strip slot. `AUX 0 OK` only confirms command acceptance. The green power indicator can stay green throughout the test.

#### Startup and shutdown

| [Startup artwork](COPY/IMAGES/splash.png) | Holding SYS + MDL | Final firmware screen |
| :---: | :---: | :---: |
| ![Sunrise](COPY/IMAGES/splash.png) | ![Moon with countdown ring](Preview/PowerHold.png) | ![EdgeTX final power icon](Preview/PowerOff.png) |

Select **SYS → Themes → Solis → Set Active** for the colors shown here. During the [shutdown countdown](Preview/PowerMid.png), the V12 simulator draws the power icon and progress ring over `/IMAGES/shutdown.png`. [EdgeTX 2.12.6](https://github.com/EdgeTX/edgetx/blob/v2.12.6/radio/src/gui/colorlcd/startup_shutdown.cpp#L165-L215) then clears the image and draws the power icon alone. A widget cannot replace that final frame.

Some radios may only show the power icon. Check the exact file path, eject USB and restart. If your firmware offers **Power off delay**, select a non-instant delay to see the countdown. Keep power-off warnings enabled.

[Back to downloads](#downloads) · [Install Solis](#install) · [Check on the bench](#check-on-the-bench)

## AfterGlow Simulator

**Meridian · v1.00 Community** · [Install GlowFly](#installation) · [Circuit map](#meridian) · [Release notes](#release-notes) · [繁體中文手冊](AfterGlow/zh-TW.md)

AfterGlow runs on the radio itself. The **GlowFly** widget reads the gimbals, draws a city, synthesizes motor sound and drives the six keys. Fly a five-inch freestyle quad or a ducted Whoop. You can practice from five pads, race a complete lap, or keep flying after a collision.

| Gates | Rush | High gate |
| --- | --- | --- |
| ![Gates and ground guide](AfterGlow/Screens/AfterGlow-Gate.png) | ![Low run at sunset](AfterGlow/Screens/AfterGlow-Sunset.png) | ![Approaching the top opening](AfterGlow/Screens/AfterGlow-High.png) |
| Aim at the gold marker. | Keep the six gates lined up. | Climb before the double gate. |

These screenshots come from the released Lua widget with scripted inputs and an emulated 320 × 240 display. Radio text and edges may look slightly different.

### Flight display

| Free flight · contact | Timed lap · checkpoint 11 | Finish · next lap |
| :---: | :---: | :---: |
| ![Sport at 5.9 m with HIT ARMED after a strike](AfterGlow/Screens/AfterGlow-Impact.png) | ![Entering RUSH at 41 km/h with 11 metres to the next cue](AfterGlow/Screens/AfterGlow-Rush.png) | ![A 1:30.17 personal best with the new lap underway](AfterGlow/Screens/AfterGlow-Lap.png) |
| **HIT ARMED** means you can still recover with the sticks. The top right shows the craft and gate count. | **11/25** identifies the next checkpoint. **RUSH 11 m** gives the next cue and its distance. | **PB 1:30.17** is the completed lap in this replay. The timer above it is already counting the new lap. |

- **Center** · The small fixed sight marks where the camera points. AIR, ANGLE or TURTLE at the top shows the active mode.
- **Bottom** · ALT is height above the city's ground plane. THR shows the throttle input. SPD combines horizontal and vertical motion.
- **Route** · The cyan line traces the ground. Use the gold marker to aim for the next cue, including climbs and dives. When the target leaves the screen, an arrow tracks it along the edge.

### Controls

| First run | Conflicting switches | No stick reset |
| --- | --- | --- |
| ![Choose your Arm switch](AfterGlow/Screens/AfterGlow-Setup.png) | ![The Reset and Arm fields share a switch](AfterGlow/Screens/AfterGlow-Conflict.png) | ![Assign Reset or turn NoSticks off](AfterGlow/Screens/AfterGlow-Reset.png) |
| Bind **Arm** to start. | Move either named field, then return. | Assign **Reset** or turn **NoSticks** off. |

**Hold the wheel** until the widget is outlined. Release it, press once, and open **Widget settings**. Scroll to the desired field and press the wheel. Move the control to its active position or choose a position from the list. Confirm with the wheel, then press **RTN**. Use **Clear** to remove a binding. EdgeTX stores the selection with this widget on this model. Verify the active position on screen, since the printed arrows can feel reversed in the hand.

| Switch field | What happens | Suggested control |
| --- | --- | --- |
| `Arm` | Enables simulated motors on a fresh OFF → ON transition. Release to cut power. | A dedicated maintained switch |
| `Angle` | Self-level while active. With neither mode selected, you fly AIR. | One position of a three-way lever |
| `CrashFlip` | Requests Turtle recovery after disarming and settling upside down. | Another position on the same lever |
| `Reset` | Return to the current pad and clear the run. | A momentary key within reach |
| `Prev` / `Next` | Move between the five launch pads and start over. | Two buttons, or opposite ends of another lever |
| `Tune` | Swap Sport and Whoop for this session, returning to the pad. | A momentary key |
| `Pause` | Pause or resume flight or recovery. | A momentary key |
| `FPS` | Show the refresh rate and worst frame interval while active. | A maintained switch |

All nine fields start empty. **Only Arm is needed** with stick shortcuts enabled. Assign Arm to a physical control of its own. Two ordinary positions on one three-way lever can select Angle and CrashFlip. Leave the third for AIR. Keep action keys separate from both mode and arm controls. The widget catches duplicate positions and conflicting inversions. It cannot detect every relationship between logical switches. Test their behavior before a lap.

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

1. Leave **Arm off** and **CrashFlip off**. Lower throttle and center roll and pitch. Wait at least 0.15 s for **ARM AIR** or **ARM ANGLE**. Move Arm to the active position. If already active at startup or reset, turn it off before trying again.
2. **Mode 2** uses throttle and yaw on the left, pitch and roll on the right. Ease just above hover, then back off to level out. Try the GATES pad in ANGLE. The upward camera tilt puts a level horizon below center.
3. In flight, switch between AIR and ANGLE without resetting. Selecting CrashFlip in flight shows **FLIP LOCKED**. Switching Arm or CrashFlip during a pause can cut power on resume. A background interruption or a gap over 240 ms returns you to the pad.
4. At the end, lower throttle and disarm. Select the correct flight model and complete your normal preflight checks before powering any aircraft.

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

[![Meridian map with numbered gates, rooftop dive, orbit and Split-S](AfterGlow/Meridian.png)](AfterGlow/Meridian.png)

**Start** from GATES and cross 01 northbound. Follow checkpoints 02 through 25, then cross 01 northbound again. Select the map to see the rooftop dive, pylon orbit and Split-S up close.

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

| Level flight | Sport | Whoop |
| --- | ---: | ---: |
| Camera uptilt | 22° | 15° |
| Hover throttle | 24% | 32% |
| Height lost after 1 s at zero throttle, stationary start | 5.29 m | 6.31 m |
| Height lost after 1 s at zero throttle, starting at 54 km/h | 4.04 m | 5.97 m |

Sport carries speed through a throttle cut. Whoop slows and drops sooner. For a drill, climb to 8 m in ANGLE, reduce to half hover for half a second and catch the drop. Repeat with Tune. Both profiles use AIR center rates of 140/140/120 °/s, maximum 680/680/540 °/s and expo 0.30 for roll/pitch/yaw. ANGLE limits commanded tilt to 45°.

Gravity adds descent acceleration below hover for training. The figures above are simulator outputs with level attitude and steady initial motor speed. Wind, battery sag, individual propeller flow and permanent damage are omitted. Do not use these numbers to estimate real-world recovery margins or PID settings.

[Back to downloads](#downloads) · [Solis dashboard](#solis) · [Install AfterGlow](#installation)

## Setup

Choose the [complete package or either standalone ZIP](#downloads). For the complete system, merge the contents of `COPY/` once. Set up **Solis** on your flight or USB model and **GlowFly** on a separate **ARCADE** model. Each widget needs one full-screen zone.

### Upgrade

1. Disconnect the aircraft battery. Back up the radio files and any edits to `BRIGHT` or `CELLS` in the LED script. Use **USB Storage (SD)**. Leave the `EDGETX_UF2` drive alone.
2. From **v2.4 through v2.4.3**, extract the update ZIP. Merge the three folders inside `COPY/` into the radio’s root. The update includes the widget, LED driver, SoliFX and both entry tones. From v2.4.3 only `WIDGETS/Solis/main.lua` and `SCRIPTS/RGBLED/solis.lua` have changed on the radio. Your theme, splash, system sounds and ARM pairs stay in place.
3. Move any old `main.luac`, `solis.luac` and `SoliFX.luac` next to the updated scripts into your backup. Keep the new `.lua` files. Reapply personal LED settings if needed, safely eject and restart.
4. Test **SYS → Tools → SoliFX → 08 SIM / Model**, then exit the tool and switch models. Use one full-screen Solis widget per model. Check the [six lights](#check-the-sim-lights).

For **v2.3 or earlier**, follow the full install below. To roll back an update, restore your own backup and remove `SOUNDS/SOLIS/smodel.wav` if the previous version did not have it.

### Install

**Solis dashboard** · Use your existing flight model. For the [PC stick monitor](#afterglow-sim), follow the SIM step in [Check on the bench](#check-on-the-bench).

1. Download the [Solis or complete ZIP](#downloads). Extract the archive. Disconnect the aircraft battery and back up the radio, especially existing startup images and sounds.
2. Connect the radio using USB Storage (SD). Merge the contents of `COPY/` into the root of the radio drive. Keep unrelated files. Never replace entire directories. No firmware flash, model files or rebinding required.
3. Eject and restart. On your chosen model, open **UI Setup → Screen 1**. Choose one full-screen zone, hide the top bar, flight mode, sliders and trims, then select **Setup widgets → Solis**. Use one instance per model.
4. Set **Cells** to the actual series count. With propellers removed, power the aircraft and use **MDL → Telemetry → Discover new** until the sensors appear. Stop discovery. Verify voltage, attitude and flight mode before use.

| Folder in COPY | What it changes |
| --- | --- |
| WIDGETS | Solis dashboard and artwork, plus GlowFly in the complete kit |
| SCRIPTS | LED driver, LED test and sound player |
| SOUNDS | Widget cues and English system startup and shutdown sounds |
| IMAGES | Optional startup and shutdown images without a personal signature |
| THEMES | Optional system colors under SYS → Themes |

To preserve the stock startup experience, skip IMAGES and SOUNDS/en. For another voice language, back up its SYSTEM folder before copying hello.wav and bye.wav there. Keep the English files for the preview tool.

### Check on the bench

- **Attitude** · Start with CamTilt 0. Nose up should move the horizon down. With the right side lowered, the horizon should rise on the right. If pitch alone is reversed, toggle RawPitch and retest.
- **Audio** · With aircraft power off, open SYS → Tools → SoliFX. Start at low volume. SoundSet 1 uses Ceramic ARM. LinkSnd enables link cues. BatAlarm plays three beeps once after average cell voltage stays below 3.40 V for over two seconds. Visual thresholds are separate.
- **Lights** · Run SoliLED with the aircraft off. Check all six switches visually. If supported, enable Lua Override for both colors on each intended switch. Keep switch functions intact. Avoid running a second RGB driver. Set NoLED on to opt out.
- **SIM** · Duplicate a working model with Solis, name the copy SIM and turn off both RF modules on the copy only. Select it, then use USB Joystick (HID). USB alone does not trigger the view. Return to the original model for flight.

**Safety** · Keep flight controller and radio warnings enabled. Telemetry can lag or freeze. The night scene has no attitude information. ARM and failsafe indications depend on flight mode telemetry and cannot confirm GPS rescue. Do not use this display as your only flight reference.

**Rollback** · Disable custom LED functions, restore previous switch colors and theme, remove the widget from the screen and restore your backup. OPTIONAL contains previous audio only.

### Installation

**AfterGlow Simulator** · If you already copied the complete package, start at step 3.

**Target** · HelloRadioSky V12 Max, EdgeTX 2.12.6, full-screen color widget. Instructions assume Mode 2. No computer simulator, Solis installation, receiver or telemetry subscription is needed.

1. Power down your aircraft. Back up the radio SD card, including existing models. Connect using **USB Storage (SD)**. Keep the firmware drive untouched.
2. Extract the archive. Merge the contents of `COPY/` onto the SD root. For the simulator alone, copy just `COPY/WIDGETS/GlowFly/`. The result must be `/WIDGETS/GlowFly/main.lua` beside seven other Lua files. Leave documentation, tests and the template off the card. Eject and reboot.
3. Make a **new blank model** called exactly `ARCADE`. Check **Internal RF OFF**, **External RF OFF**, no active link. The widget checks the model name, both module states and zero RSSI before running. It cannot turn off a transmitter module for you.
4. In **UI Setup**, choose one 1×1 zone. Hide the top bar, trims, sliders and flight mode. Select **Setup widgets → GlowFly**. Use the wheel to open **Widget settings**. [Choose your switches](#controls).
5. For the six optional keys, use **MDL → Model Setup → Customizable Switches** on ARCADE. For independent momentary actions use **Group ---** and **Type Toggle**. Enable **Lua Override** for both ON and OFF colors to let GlowFly animate them. Check Special Functions and Global Functions for other LED scripts. Use one driver at a time, or select `NoLED`.

**Optional template for a new V12 2.12.6 setup.** [Template/model912.yml](AfterGlow/Template/model912.yml) contains the full-screen layout, six independent keys and empty action bindings. Instead of steps 3–5 you can copy it to `/MODELS/` with an **unused** model number, restart, find ARCADE in All Models, then verify both RF settings before binding. Never overwrite a model or create a second ARCADE. If it does not appear, use the manual steps. The template has been structurally checked only.

**Upgrading a personal build.** Switch away from ARCADE first. Back up and move the old GlowFly folder off the radio, then install all eight Lua files together. This avoids stale compiled files. Keep your existing ARCADE model, widget and saved bindings. The same 15 option slots are used. If an older build relied on fallback switch positions, explicitly assign them now. For a clean layout, clear the individual fields in Widget settings.

### Troubleshooting

| Symptom | Check |
| --- | --- |
| **Both RF OFF / No link** | Exact ARCADE spelling, both RF modules off, zero RSSI. The game stops if any check fails. |
| **Switch conflict** or **Switch unavailable** | Clear the indicated fields and choose available, independent positions. Check the physical direction. |
| **ARM OFF**, **WAIT**, **THR HIGH**, **STICKS** | Release Arm. Lower throttle, center roll/pitch, wait for the ready prompt, then try again. |
| **MOVING**, **MODE**, **UPRIGHT**, **INVERTED** | Disarm, settle, return to AIR and choose the correct recovery path. Change one switch at a time. |
| **Switch API required** or **Check stick inputs** | Confirm a compatible V12 firmware and calibrated gimbals. Check the ARCADE model. |
| **Check install** or cropped view | Check the named Lua file, folder depth, stale compiled files and full 320 × 240 zone. |
| Buttons fire every other press | Use independent Toggle keys on ARCADE. FPS follows its assigned position instead of toggling on a press. |
| LED flicker or silence | Use one RGB driver. Check both Lua Override colors, NoLED, Mute and radio volume. |
| Uneven motion | FPS is the widget refresh rate. The adjacent number is the slowest frame in the last second. 20 FPS is a target. Test your own hardware. |

To uninstall, disarm, switch away from ARCADE and remove GlowFly from the screen and SD card. Restore your backup as needed. Solis and the USB SIM model can remain in place.

## 快速安裝

1. 飛機先斷電，備份 SD 卡。上方三包選一包即可。解壓縮後選 **USB Storage (SD)**，把 `COPY/` **裡面**的資料夾合併到磁碟根目錄，保留原有檔案。想沿用開關機圖片及英文系統音效，可略過 `IMAGES/` 與 `SOUNDS/en/`。安全退出後重新開機。
2. **實飛**用原本的模型加上 **Solis**。**電腦模擬器**用獨立的 **SIM** 模型加上 **Solis**，內外 RF 都關閉。[Solis 繁中手冊](START-HERE.txt)
3. **直接在遙控器玩**請建立空白 **ARCADE** 模型，確認內外 RF 都關閉、接收機未連線。首頁選 1×1 全螢幕，隱藏頂列、微調、滑桿和飛行模式，加入 **GlowFly**。這個模型只留一套燈效。
4. 長按滾輪到出現外框，放開再短按，進入 **Widget settings**。選 `Arm`，撥到想用的位置，確認後按 RTN。收油到底、右桿回中，等 **ARM AIR** 或 **ARM ANGLE** 出現再解鎖。新安裝的九個開關皆為空白。[所有綁定、起飛和翻機圖解](AfterGlow/zh-TW.md)
5. 已裝 Solis 2.4.4 的人只需下載 AfterGlow。已有個人版 ARCADE 的人只換 `WIDGETS/GlowFly/`，保留模型和 Widget。切回實飛前，先確認目前模型及開關狀態。

## Release notes

**1.00 Community · 18 December 2026** · The Gravity physics, Meridian circuit, powered collisions, Turtle recovery, motor audio and Solis LED response carry over from the personal build. This release adds a clean first launch, nine assignments that can be cleared, named conflict prompts and a reset path when Turtle is unassigned. No personal model is installed. [Source](COPY/WIDGETS/GlowFly) · [MIT notice](LICENSE)

**Desktop checks** · From `COPY/`, run `lua ../AfterGlow/TESTS/run.lua` with Lua 5.3 or 5.4. All 17 scripts passed in both runtimes, including a 25-checkpoint Sport replay in 1:30.17. The tests use simulated EdgeTX inputs. They cannot verify actual hardware frame rate, radio settings persistence, switch direction, speaker behavior or LED brightness.

## Development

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

The build checks the WAV files, previews, switch defaults and ARCADE template, then writes both standalone packages, the complete kit, the Solis update and checksums to `dist/`. When reporting problems, include the radio model, firmware, visible prompt and steps to reproduce. Keep personal models, receiver binding data, coordinates and radio backups private.

## Credits and licensing

Solis derives from **V12FlightTest 1.1 by Lucas Weakley**. The [original MIT notice](COPY/WIDGETS/Solis/LICENSE.txt) is included in both packages containing the dashboard. Solis code and original bundled art and audio use the [MIT license](LICENSE). Font notices for Inter and Space Grotesk are in [Licenses](Licenses). EdgeTX, Betaflight and ExpressLRS are separate projects.

AfterGlow uses the Solis lighting sequence and its own synthesized motor sound. This independent community project is unaffiliated with the radio and firmware vendors.

[Downloads](#downloads) · [Solis](#solis) · [AfterGlow Simulator](#afterglow-simulator) · [繁體中文快速安裝](#快速安裝)
