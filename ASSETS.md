# Assets & Licensing (`ASSETS.md`)

All artwork, 3D geometry, materials, UI controls, icon, and code in **Solara Block Courier** are 100% original procedural creations released under the **MIT License** (`LICENSE`). No third-party models, textures, audio clips, fonts, maps, logos, or proprietary assets are included.

| Asset | Source | License | Notes |
| --- | --- | --- | --- |
| 3D City District (roads, sidewalks, buildings, plaza, trees, benches, streetlamps, perimeter curbs) | Procedural GDScript (`scripts/city_builder.gd`) | MIT (original work) | Built from `BoxMesh`, `CylinderMesh`, and `SphereMesh` using a shared palette of ~16 `StandardMaterial3D` materials. |
| Player Character (articulated stylized courier) | Procedural GDScript (`scripts/player_controller.gd`) | MIT (original work) | Original silhouette; limb swing animated in code. |
| Playable Vehicles (`Solara Coupe`, `Courier Van`) | Procedural GDScript (`scripts/vehicle_controller.gd`) | MIT (original work) | Original fictional designs; no real-world or GTA vehicle likenesses. |
| Ambient NPC Pedestrians & Traffic Cars | Procedural GDScript (`scripts/npc_pedestrian.gd`, `scripts/traffic_car.gd`) | MIT (original work) | Reusable waypoint-following procedural shapes with obstacle slowing. |
| Mission Beacons & Parcel Prop | Procedural GDScript (`scripts/mission_manager.gd`) | MIT (original work) | Emissive translucent cylinder beacons + floating parcel cube. |
| App Icon (`icon.svg`) | Original hand-authored SVG (`icon.svg`) | MIT (original work) | Geometric skyline + amber coupe motif. |
| HUD Controls, Pause Menu & Minimap | Procedural Godot `Control` / `_draw()` (`scripts/hud_controller.gd`, `scripts/minimap_ui.gd`) | MIT (original work) | Uses Godot's built-in default font (no external font files). |
| Game Engine Runtime (bundled in APK export template) | Godot Engine `4.3.stable` (`https://godotengine.org`) | MIT License | Standard open-source Godot Engine license; commercial use & redistribution allowed. |

## Network, Privacy & Restricted Assets Confirmation
- **No external asset-store packs** with redistribution restrictions.
- **No audio files** are bundled in v1.0 (silent prototype — documented in `README.md` limitations).
- **No accounts, ads, analytics, IAPs, passwords, API keys, or internet permissions** (`permissions/internet=false`).
