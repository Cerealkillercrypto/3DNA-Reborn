# Asset Engine / Earth-80 — experimental, zero-budget

Godot 4.6 GL Compatibility remains the default; Blender normalizes the downloadable models. No engine migration or paid dependency.

## Automated sources
- Poly Haven (CC0): GothicCabinet_01, GothicCommode_01, GothicBed_01, Chandelier_03, vintage_grandfather_clock_01, modular_industrial_pipes_01. 1K textures, GLB conversion.
- ambientCG (CC0): dark parquet WoodFloor011, Marble001, Asphalt029A. Color, normal GL and roughness maps at 1K.
- Source/asset references: tools/free_asset_catalog.json. Existing furniture and texture pipeline retained. Extra downloads are optional and logged; unavailable models fall back to boxes, and absent textures to solid color. No paid calls.

Kenney, Quaternius, Sketchfab, Fab, BlenderKit, CGTrader and 3D assets.one are catalog references, not automated download integrations. Choose free files with appropriate licenses; check individual asset/pack terms. Use Blender to convert supported assets to self-contained GLB.

## Private Batman models
In the Navigator select **Asset personali GLB**, select Batmobile, Batwing or armatura, then select a local self-contained GLB up to 50 MB. Models remain in Godot user://private_assets, not the APK, the GitHub repo or the cloud. The app fits the mesh to its reserved bounds, preserving aspect ratio; orientation may require correction in Blender. Open the Batcaverna again after import. Only download via an authorized source and use the models in accordance with both the asset license and underlying IP rights; free/personal use is not automatic permission to share. No model from Batman is bundled. Do not commit any downloaded restricted assets.

## Prototype
- Earth-80: flat city block, 5 reserved plots, Gothic exterior, single accessible hall, furnished wings and a secret portal to the cave.
- Batcaverna: separate loaded world connected by a return portal, Batcomputer approximation, workshop, garage platform, three private asset slots. Not yet a natural multi-level cavern or a faithful manor reconstruction. No car model if not imported.
- Existing object-link mechanism retained. The labels and portals are interactive.
- GL Compatibility stays default. Experimental Vulkan export remains optional.
- CI tests both world entry points. A successful headless build is not a visual or Android-device test.

## Next
Review Android performance and screenshots. Refine architecture with modular Gothic meshes, separate floors, actual stairs, cave rock meshes, lighting and optimized vehicles. Do not merge this experimental branch until build is green.

## 0.18 combined update
Four above-ground floors, six cave sectors and a separate exterior/urban scene, linked by portals and PIANI navigator. The street-level hall has a flush floor and a collision test; the entrance portal is also accessible via the interaction button. Climate uses separate Earth-80 settings and only the outdoor scene emits rain; indoor levels are sheltered. Night default; selectable sky/weather, quality and style. Water shader, CC0 textured rock meshes, existing Poly Haven props, PBR ambientCG materials. Batman-specific GLBs remain local-only. These are authored mobile-friendly scene approximations, not literal scans of the concept art or an Arkham game; stairs and elevators use scene transitions. Both GL Compatibility and experimental Vulkan builds use Godot. Device usability and visual checks remain necessary. The CI includes a scripted area/portal/entrance/weather smoke test.

0.18 uses a version-specific Android application ID so it can coexist with 0.15 despite the temporary debug signing key. Imported local GLBs and preferences must be re-imported in the new installation.
