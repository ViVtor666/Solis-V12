# AfterGlow Simulator 1.12 Alpha

**Community edition · HelloRadioSky V12 Max · EdgeTX · 320 × 240**

[System overview](../README.md) · [繁體中文](zh-TW.md) · [South Works](#south-works) · [Tuning](#tuning) · [Controls](#controls) · [First flight](#first-flight) · [Recovery](#recovery) · [Meridian](#meridian) · [Airframes](#airframes) · [Release notes](#release-notes)

Fly straight from the radio. **GlowFly** reads the gimbals, draws the city, synthesizes motor sounds and animates the six keys. Pick the five-inch Sport or a ducted Whoop, launch from one of nine practice pads and try a lap of Meridian. A hit can send the quad tumbling. You can recover where you landed and finish the lap.

Use a model named **ARCADE** to play. The separate **SIM** model runs the **Solis3** stick display for a computer simulator. AfterGlow works on its own.

| Bank into Twin A | Keep flying after an impact | Start the next lap |
| :---: | :---: | :---: |
| ![Sport turning toward Twin A at 29 km/h](Screens/AfterGlow-Twin.png) | ![HIT ARMED after impact](Screens/AfterGlow-Impact.png) | ![Sport on lap two after a 1:30.24 personal best](Screens/AfterGlow-Lap.png) |
| At 05/25 the target is 8 m away. | HIT ARMED means the motors are still running. | The PB line shows the best lap for this aircraft. |

The South Works and Tuning images show **1.12 Alpha**. Earlier setup and Meridian examples show **1.02 Community**. These are desktop renders of the widget at 320 × 240 with simulated inputs and poses. Fonts and line edges may differ on the radio.

## South Works

From **GATES**, press **Prev** once for ATRIUM, twice for LOFT, three times for TWINS or four times for POLES. You can also use full left roll at low throttle while disarmed on the pad. Center the stick between moves. The four new pads share the same city as the original five.

| ATRIUM · Matty practice | LOFT · Climbing exit |
| --- | --- |
| ![Banking toward the training building at ATRIUM](../Preview/v431/afterglow.png) | ![LOFT showing DOOR +1 after a clean entry](../Preview/v431/loft.png) |
| Line up with a 9 × 6.6 m door. Pop above the roof, cut throttle and dive through the 10 × 10 m skylight. | Enter low, pull up over the 7.8 m shelf and exit through the upper door. Try the skylight on the way back. |
| **TWINS · Two roof openings** | **POLES · Orbit practice** |
| ![Staggered roof openings at TWINS](../Preview/v431/twins.png) | ![Freestyle pylons at POLES](../Preview/v431/poles.png) |
| Two 8 × 8 m skylights are offset. Pick the second opening before diving into the first. | Start with a level orbit. Use the 28 m center pole as a reference for a trippy spin. |

In free flight, crossing a door or skylight in either direction earns **DOOR +1** or **ROOF +1**. Repeating the same opening has a short cooldown. The 25-checkpoint Meridian lap still starts at GATES.

## Tuning

![AfterGlow tuning panel with FALL 160 and CUT 100](../Preview/v431/tuning.png)

1. Assign **Pause**, **Tune**, **Prev**, **Next** and **Reset** in [Widget settings](#controls). On a launch pad, turn Arm and CrashFlip off, lower throttle below 5% and press **Pause**. In flight, Pause still freezes the action.
2. **Tune** selects the next row. **Prev** decreases the value and **Next** increases it. **Reset** restores just that row. **Pause** returns to the pad. Switching Arm or CrashFlip on exits the panel without arming.
3. Repeat the same line and change one value at a time. Both aircraft share these settings until the widget unloads. A retry or pad change keeps them. Outside the panel, **Tune** swaps aircraft and ends the current run.

| Row | Default | Range | What changes |
| --- | ---: | ---: | --- |
| POWER | 100 | 70–130 | Sustained thrust above hover |
| GRIP | 100 | 0–160 | Horizontal braking at low speed |
| BOOST | 10 | 0–20 | Extra thrust on a quick throttle increase |
| RATE | 680 | 400–1000 °/s | Maximum AIR roll and pitch rate |
| CAM | AUTO | 5–65° | Camera uptilt. Reset to AUTO for Sport 30° or Whoop 25° |
| FALL | 160 | 0–160 | Extra downward acceleration near the apex and during descent at low throttle |
| CUT | 100 | 0–160 | How quickly upward motion fades after cutting throttle |

**Try it at ATRIUM.** For less rise after a short pop, leave FALL at 160 and raise CUT. For a longer arc, lower CUT. In a level Sport hover test, a 150 ms pulse at 65% followed by zero throttle gave 0.73 m of additional rise over 0.29 s at CUT 100. At CUT 0 the quad rose another 1.91 m over 0.61 s. These are simulator measurements.

## Installation

**Target** · HelloRadioSky V12 Max, EdgeTX 2.12.6, full-screen color widget. Instructions assume Mode 2. You can fly without a computer, Solis or a receiver.

1. Power down your aircraft. Back up the radio SD card, including existing models. Connect using **USB Storage (SD)**. Keep the firmware drive untouched.
2. Extract the Community archive. Copy the **eight Lua files** from `COPY/WIDGETS/GlowFly/` to `/WIDGETS/GlowFly/` on the SD card. Create the GlowFly directory if needed. Check for `/WIDGETS/GlowFly/main.lua`. Keep the rest of `WIDGETS`, `SCRIPTS` and your model files intact. Leave docs and tests on your computer. Eject and reboot.
3. Make a **new blank model** called exactly `ARCADE`. Check **Internal RF OFF**, **External RF OFF**, no active link. The widget checks the model name, both module states and zero RSSI before running. It cannot turn off a transmitter module for you.
4. In **UI Setup**, choose one 1×1 zone. Hide the top bar, trims, sliders and flight mode. Select **Setup widgets → GlowFly**. Use the wheel to open **Widget settings**. [Choose your switches](#controls).
5. For the six optional keys, use **MDL → Model Setup → Customizable Switches** on ARCADE. For independent button presses, use **Group ---** and **Type Toggle**. Enable **Lua Override** for both ON and OFF colors to let GlowFly animate them. Check Special Functions and Global Functions for other LED scripts. Use one driver at a time, or select `NoLED`.

**Updating an existing installation.** Switch away from ARCADE before connecting. Back up the current GlowFly folder to your computer. Install all eight files together and keep the existing ARCADE model and widget. Move stale GlowFly `.luac` files out of that folder if present. Community keeps the same 15 option slots. If your previous build supplied default controls, explicitly bind them in Widget settings.

**First practice session.** Assign Arm and Reset. Add Angle to practice self-leveling, and Tune to try both aircraft. On the separate SIM model, choose a Solis theme in **Widget Settings → Theme**.

## Controls

| First run | Conflicting switches | No stick reset |
| --- | --- | --- |
| ![Choose your Arm switch](Screens/AfterGlow-Setup.png) | ![The Reset and Arm fields share a switch](Screens/AfterGlow-Conflict.png) | ![Assign Reset or turn NoSticks off](Screens/AfterGlow-Reset.png) |
| Bind **Arm** to start. | Move either named field, then return. | Assign **Reset** or turn **NoSticks** off. |

**Hold the wheel** until the widget is outlined. Release it, press once, and open **Widget settings**. Scroll to the desired field and press the wheel. Move the control to its active position or choose a position from the list. Confirm with the wheel, then press **RTN**. Use **Clear** to remove a binding. EdgeTX stores the selection with this widget on this model. Verify the active position on screen, since the printed arrows can feel reversed in the hand.

| Switch field | What happens | Suggested control |
| --- | --- | --- |
| `Arm` | Switch OFF → ON to start the simulated motors. Release to cut power. See the manual Reset exception below. | A dedicated maintained switch |
| `Angle` | Self-level while active. With neither mode selected, you fly AIR. | One position of a three-way lever |
| `CrashFlip` | Requests Turtle recovery after disarming and settling upside down. | Another position on the same lever |
| `Reset` | Return to the current pad and end the run. Arm may stay on during this action. | A momentary key within reach |
| `Prev` / `Next` | Change pads and start over. In Tuning, decrease or increase the selected value. | Two buttons, or opposite ends of another lever |
| `Tune` | Swap Sport and Whoop and return to the pad. In Tuning, select the next row. | A momentary key |
| `Pause` | Open Tuning at the pad. Pause or resume flight or recovery. | A momentary key |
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

## First flight

| 1 · AIR | 2 · ANGLE | 3 · Armed |
| --- | --- | --- |
| ![ARM AIR at the pad](Screens/AfterGlow-Ready.png) | ![ARM ANGLE after switching](Screens/AfterGlow-Angle.png) | ![Armed and waiting for throttle](Screens/AfterGlow-Armed.png) |
| Centering the right stick stops rotation and retains tilt. | Centering brings the quad back toward level. You control altitude. | Increase throttle to lift off. |

1. Leave **Arm off** and **CrashFlip off**. Lower throttle and center roll and pitch. Wait at least 0.15 s for **ARM AIR** or **ARM ANGLE**. Move Arm to the active position. If already active at startup, switch it off first.
2. **Mode 2** uses throttle and yaw on the left, pitch and roll on the right. Ease just above hover, then back off to level out. Try the GATES pad in ANGLE. The upward camera tilt puts a level horizon below center.
3. In flight, switch between AIR and ANGLE without resetting. Selecting CrashFlip in flight shows **FLIP LOCKED**. Switching Arm or CrashFlip during a pause can cut power on resume. A background interruption or a gap over 240 ms returns you to the pad.
4. At the end, lower throttle and disarm. Select the correct flight model and complete your normal preflight checks before powering any aircraft.

### Restart from the pad

Press your assigned **Reset** with Arm still on and CrashFlip off. Keep throttle below **5%** for at least **0.15 s** and center roll and pitch. Wait for **ARMED** before raising throttle. High throttle leaves you on the pad with **HOLD THR LOW**. An off-center right stick shows **STICKS**.

This shortcut applies to a manual simulator reset. On startup, after returning from the background, after an RF lockout or after changing pad or aircraft, start with Arm off and use a fresh OFF → ON transition.

## Recovery

A powered impact flashes **HIT ARMED**. The controls remain live. Counter the rotation and add throttle to arrest the drop. Cutting power lets the quad tumble or slide. If it rests upright, rearm at low throttle. If it rests upside down, use the sequence below or reset.

| 1 · Wait for rest | 2 · Select CrashFlip | 3 · Roll or pitch |
| --- | --- | --- |
| ![INVERTED and SELECT FLIP](Screens/AfterGlow-Inverted.png) | ![ARM FLIP](Screens/AfterGlow-Flip.png) | ![MOVE R STICK](Screens/AfterGlow-Turtle.png) |
| Throttle down, Arm off and AIR selected. | With the right stick centered, engage Arm when **ARM FLIP** appears. | Push past halfway and center the stick. |
| **4 · Wait for the pulse** | **5 · Return to AIR** | **6 · Resume** |
| ![FLIPPING](Screens/AfterGlow-Flipping.png) | ![SELECT AIR](Screens/AfterGlow-Upright.png) | ![UPRIGHT and ARM AIR](Screens/AfterGlow-Rest.png) |
| If still inverted, center and try another direction. | Release CrashFlip, then turn Arm off. | Check low throttle, rearm and lift off. |

If you skipped CrashFlip, use Reset or full left yaw for one second at minimum throttle while disarmed. Recovering in place keeps the lap running. Reset ends it.

## Meridian

| GATES | RUSH | HIGH |
| --- | --- | --- |
| ![Gates and ground guide](Screens/AfterGlow-Gate.png) | ![Turning onto the RUSH line](Screens/AfterGlow-Rush.png) | ![Approaching the top opening](Screens/AfterGlow-High.png) |
| Aim at the gold marker. | Roll level as you enter the straight. | Climb before the double gate. |


[![Meridian map with numbered gates, rooftop dive, orbit and Split-S](Meridian.png)](Meridian.png)

**Start** from GATES and cross 01 northbound. The upper left shows lap time and the next required checkpoint. The upper right gives the next cue and distance. A cyan line follows the ground. Use the gold marker for height and direction. The three bottom fields show altitude above ground level, throttle percentage and three-dimensional speed.

| Section | Line to fly |
| --- | --- |
| 01–04 | Cross the first pair. Climb over the hangar and dive through the 10 × 10 m opening in the 8.4 m roof at 03. Exit north, then turn west. |
| 05–07 | Pass TWIN A westbound, circle the orange pylon clockwise and cross the virtual 06 line eastbound on the north side, below 17 m. Exit west through TWIN B. |
| 08–16 | Weave south, turn back and run north through six RUSH gates under the bridge. |
| 17–22 | Take the long northern straight, turn south at SPIRE and fly through the lower passage. |
| 23–25 | Go north through HIGH at 11–18 m. Reverse through LOW heading south at 0–7 m. Pass 25 westbound and cross 01 northbound again to finish. |

The direction and sequence count. Choose your own maneuver between gates. Correct **WRONG WAY** by coming back through in the indicated direction. The five original launch pads are **GATES**, **HANGAR**, **ORBIT**, **RUSH** and **SPIRE**. The practice ORBIT pylon is separate from the race pylon. The SPIRE practice pad faces opposite the timed direction.

Best laps are tracked separately by craft for the current widget session. A negative split means faster than the same point on your best lap. Pauses stop the clock. Recovery time counts. Reset, changing pad or changing craft ends the run. Reloading the widget or powering down clears records.

## Airframes

| Whoop · First gate | Sport · Last RUSH gate |
| :---: | :---: |
| ![Whoop lining up for the first gate at 20 km/h](../Preview/v37/arcade-whoop.png) | ![Sport at checkpoint 16 at sunset](Screens/AfterGlow-Sunset.png) |
| 2.4 m altitude · 35% throttle | 3.1 m altitude · 27% throttle |

By default, Whoop uses a 25° camera and a higher hover point. Use **Tune** to switch aircraft at the current pad. This ends the active run.


| Level flight | Sport | Whoop |
| --- | ---: | ---: |
| Camera uptilt | 30° | 25° |
| Hover throttle | 24% | 32% |
| Height lost after 1 s at zero throttle, stationary start | 8.33 m | 8.49 m |
| Height lost after 1 s at zero throttle, starting at 54 km/h | 5.30 m | 5.83 m |
| Upward speed 50 ms after going from hover to full throttle | 2.84 m/s | 1.47 m/s |

Sport carries speed through a throttle cut. Whoop slows and drops sooner. For a drill, climb to 8 m in ANGLE, reduce to half hover for half a second and catch the drop. Repeat with Tune. Both profiles use AIR center rates of 140/140/120 °/s, default maximum 680/680/540 °/s and expo 0.30 for roll/pitch/yaw. ANGLE limits commanded tilt to 45°.

The flight model adds downward acceleration below hover for training. The figures above are simulator outputs with level attitude and steady initial motor speed. Wind, battery sag, individual propeller flow and permanent damage are omitted. Do not use these numbers to estimate real-world recovery margins or PID settings.

## Troubleshooting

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

## Release notes

**1.12 Alpha Community · 21 December 2026** · South Works adds four pads, three buildings, six doors, four skylights, 15 poles and 23 terrain features. The Tuning panel separates power, low-speed grip, throttle boost, rates, camera, descent and throttle-cut response. All nine switch fields still start empty.

**1.02 Community · 18 December 2026** · For both aircraft, the portion of thrust above hover increases by 5%. The hover points stay at 24% and 32%. Sport descends slightly faster after a throttle cut. Whoop returns to the original 1.00 descent and glide. This package also corrects the setup version label.

**1.01** · Raised the camera to 30° on Sport and 25° on Whoop. Added the manual Reset shortcut for a held Arm switch. Use `Mute` in Widget settings to silence the motor.

**1.00 Community** · Introduced the Meridian circuit, powered collisions, Turtle recovery, motor audio and six-key lighting. All nine switch assignments start clear. The setup screen identifies conflicting assignments and offers a reset path when Turtle is unassigned. [Source](../COPY/WIDGETS/GlowFly) · [MIT notice](../LICENSE)

### Desktop checks

Run the tests from the extracted kit or repository root with Lua 5.3 or Lua 5.4.

```sh
cd COPY
lua ../AfterGlow/TESTS/run.lua
```

All 24 scripts passed on desktop Lua 5.3 and 5.4. The Sport stick replay completed 25 Meridian checkpoints in **1:30.24**. Tests also cover the setup guards, all nine pads, seven South Works flight lines, tuning, collision recovery and the throttle-cut response. EdgeTX inputs are simulated. Frame rate, saved bindings, switch direction, speaker output and LED brightness still need a radio check.
