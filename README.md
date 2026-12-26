# Solara Block Courier (Godot 4.3 Android Prototype)

An original, offline-only, MIT-licensed mobile open-world city delivery prototype built in **Godot `4.3.stable`** (`GL Compatibility` / OpenGL ES 3.0). Designed as a clean, readable starter foundation for a small team to learn from and extend.

## Features
1. **Original City District (`scripts/city_builder.gd`):** 3×3 avenue grid (`~156 m × 156 m` playable bounds), raised sidewalks, crosswalks, dashed centerlines, 12 stylized multi-story buildings with window bands & awnings, central plaza park with fountain/sculpture, streetlamps, trees, and perimeter seawalls with full collision.
2. **Third-Person Character on Foot (`scripts/player_controller.gd`):** Articulated procedural courier with walk/run limb swing, smooth turning, virtual touch joystick (plus WASD/Shift fallback).
3. **Smooth Orbit / Chase Camera (`scripts/camera_rig.gd`):** Touch-drag orbit camera on foot that seamlessly transitions into a speed-responsive chase camera when entering a car.
4. **Playable Vehicles (`scripts/vehicle_controller.gd`):** Two parked drivable vehicles (`Solara Coupe` and `Courier Van`) with headlights, taillights, rotating wheels, arcade driving physics (steer, gas, brake/reverse), wall-slide damping, and safe Enter/Exit clearance checks.
5. **Live Minimap (`scripts/minimap_ui.gd`):** Custom `_draw()` minimap showing roads, buildings, parked cars, player/vehicle heading arrow, and pulsing mission marker (`A` / `B`).
6. **Complete Delivery Mission (`scripts/mission_manager.gd`):** *Harbor Espresso Run* — pick up the floating parcel at **Marker A** (on foot or driving), start the `90s` countdown timer, deliver to **Marker B**, win/fail banner, and full Restart reset.
7. **Ambient Life (`scripts/npc_pedestrian.gd`, `scripts/traffic_car.gd`):** 8 sidewalk pedestrians and 4 street-lane traffic cars following closed waypoint loops with forward obstacle slowing so they do not clip through buildings or ram blindly.
8. **Mobile HUD & Pause Menu (`scripts/hud_controller.gd`):** Objective text, `MM:SS` timer, state/speed readout (`ON FOOT` / `DRIVING · km/h`), Restart button, Run toggle, contextual Enter/Exit Car button, touch driving buttons (`<`, `>`, `BRAKE`, `GAS`), and Pause overlay (`Resume`, `Restart Mission`, `Unstuck Reset`).
9. **100% Offline:** Zero network calls, zero accounts/ads/analytics, and Android `INTERNET` permission explicitly disabled (`permissions/internet=false`).

## Controls
- **On Foot (Touch):** Left-side virtual joystick to move · `RUN` toggle to sprint · Drag right half of screen to rotate camera · `ENTER CAR` when near a vehicle.
- **Driving (Touch):** `<` / `>` steer · `GAS` accelerate · `BRAKE` brake/reverse · `EXIT CAR` return to foot.
- **Desktop / Editor Fallback:** `WASD` / Arrow keys + `Shift` to sprint.
- **HUD:** `RESTART` resets mission & actors · `II` opens Pause Menu (`Resume`, `Restart Mission`, `Unstuck Reset`).

## Architecture & How to Extend
- `scripts/city_builder.gd` — Procedural city geometry, collision, shared material palette.
- `scripts/player_controller.gd` — Foot movement, animation, enable/disable on car entry.
- `scripts/vehicle_controller.gd` — Reusable car class with enter/exit & physics.
- `scripts/camera_rig.gd` — Third-person orbit + driving chase camera.
- `scripts/mission_manager.gd` — Data-driven mission array & beacon rendering.
- `scripts/npc_pedestrian.gd` & `scripts/traffic_car.gd` — Ambient sidewalk & street loops.
- `scripts/minimap_ui.gd` — 2D CanvasItem minimap.
- `scripts/hud_controller.gd` — Touch controls, banners, Pause overlay.
- `scripts/demo_director.gd` — Activated **only** by `--demo-tour` CLI flag for reproducible showcase recording (normal APK play is 100% manual).

### Adding a 2nd Mission
Append a new dictionary to `MISSIONS` inside `scripts/mission_manager.gd` with `id`, `title`, `marker_a`, `marker_b`, and `time_limit`, then call `mission_manager.start_mission(1)` after completion (or from a mission-picker UI).

### Adding a 3rd Vehicle
In `scripts/main.gd` inside `_setup_player_and_vehicles()`, instantiate `VehicleController.new()`, call `setup_vehicle("Name", color, max_speed, is_van)`, set `position` and `rotation.y`, `add_child(...)`, and `vehicles.append(...)`. Proximity entry, minimap dot, and chase cam pick it up automatically.

## Engine & Build Steps
- **Engine:** Godot `4.3.stable` (`GL Compatibility` renderer, `arm64-v8a` Android export).
- **Android Build:**
  1. Open `project.godot` in Godot `4.3.stable` with Android export templates installed (`4.3.stable`), JDK 17, and Android SDK (`build-tools` + `platform-tools`).
  2. Configure Android SDK / JDK / debug keystore paths in *Editor Settings → Export → Android*.
  3. Run:
     ```bash
     godot --headless --path . --export-debug "Android" SolaraCityCourier-v1.0-arm64.apk
     ```

## Performance & Target Device Notes
- **Target Device Class:** Mid-range Android 10+ (`arm64-v8a`, e.g. Snapdragon 695 / Adreno 619 / 6 GB RAM) running `gl_compatibility` (OpenGL ES 3.0) with `msaa_3d=0`, single orthogonal shadow cascade, horizontal window bands (instead of per-window meshes), and a compact shared material palette (~16 city materials).
- **Measured Desktop Telemetry (`--demo-tour`, Godot `4.3.stable`, `gl_compatibility` / OpenGL 3.3 on `NVIDIA GeForce GTX 1050` / `Intel(R) Core(TM) i5-8300H CPU @ 2.30GHz`):**
  - Average CPU frame time: **`1.35 ms/frame`** (`2.76 s` total CPU across `2,041` rendered frames)
  - Average GPU frame time: **`7.64 ms/frame`** (`15.60 s` total GPU — well under the `16.67 ms` 60 FPS budget on desktop; Movie Maker recording was fixed at `30 FPS`)
  - Average draw calls / frame: **`352.3`** · Average primitives / frame: **`19,416`**
  - Process monitor average: **`7.65 ms`** · Static memory: **`33.75 MB`**
  - Demo mission verification: **`mission_completed: true`** (*Harbor Espresso Run* finished with **`80.9 s`** left on the `90 s` timer)
- **APK Size:** **`24,265,946` bytes (`23.14 MiB`)**, `arm64-v8a`, `minSdk 21` / `targetSdk 34`, `apksigner` v1/v2/v3 verified, **zero Android permissions (`INTERNET` disabled)**
- **Gameplay Video:** **`gameplay.mp4`** (`7,290,045` bytes / `6.95 MiB`, `1280×720`, `30/1 fps`, H.264 `yuv420p`, **`68.03 s`**, `2,041` frames)

## Honest Limitations & Placeholders
- Visuals use clean procedural low-poly geometry and Godot's default font as placeholder art for easy readability and MIT redistribution.
- **No audio/SFX** is bundled in v1.0.
- Frame telemetry was collected on the Windows `gl_compatibility` desktop host (`fixed_fps=30` movie recorder) rather than on a physical mid-range Android handset; on-device FPS/thermal behavior should be validated when deploying to physical hardware.
- Traffic and pedestrians use forward-distance obstacle checks rather than full pathfinding or lane-change AI.
- Exported APK is signed with a standard Android debug key for easy sideloading/testing.
