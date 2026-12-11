# 3DNA Reborn Classic 0.3

Independent recreation of the Loft using the reference screenshots: a two-level atrium, stairs, mezzanine, brick and timber materials, a cylindrical navigator, and configurable media/browser/application panels. Other worlds are still placeholders. Original proprietary models and textures have not been imported. Android app launching uses AndroidRuntime and JavaClassWrapper (Godot 4.5.1), not yet tested on a tablet. New package ID permits installing next to 0.2. Debug APK signing uses a temporary key per CI build.

## 0.3.1

Loft exterior deck with lake and simplified mountains, decorative basketball hoop and a real doorway; the cylindrical navigator now slides into the floor and returns via the TORRE button. Reconstruction remains approximate. Basketball is decorative, not a minigame. Android app launching and tablet performance still require physical testing.

## 0.4

Local import of recovered tower button textures (ZIP) and user-supplied converted GLB scenes (free-flight preview, without original collisions or hotspots). No proprietary assets are distributed in this repository. Android file picker and preview need device testing.

## 0.5

Direct tap interaction, scrollable panels, corrected Android Intent constructor, separate applications/media/browser bays with individually launchable and renameable tiles, six customizable quick shortcuts, open roof hatch and flight controls, irregular procedural mountain ridges. Geometry and graphics remain a reconstruction, not the recovered W3D. Android functionality requires device testing.

## 0.6

Six individually customizable wall posters, native image file selection, local photo persistence, reset per frame, day/dusk/night presets, warm interior lights and directional shadows, more furniture and foliage details, restyled scrollable UI. Photos remain on device. Gallery picker, interactions and performance need tablet testing. Original W3D geometry is not yet converted.

## 0.7 Fidelity update

Three console alcoves with editable glass tiles and physical shortcut props; expanded navigator (worlds, skies, styles, apps, options); three material styles and five sky presets; direct touch flight lift and native image byte-decoding fallback; upper terrace, outdoor stair and wrap-around walkway. All graphics are original approximate reconstruction; device tests for photo picker, touch flight, stairs and app launching remain necessary.

## 0.8 Living Worlds

Real wall openings and transparent panoramic glazing; revised stair clearance and mezzanine rail; wide wrap-around deck, furnished upper terrace, animated water and navigator orb, textured collidable mountain terrain with instanced trees, stronger day/night contrast, exterior destinations and ChatGPT launcher. Android app launching changed to try package manager then explicit launcher intent; voice launch is not integrated. Photo issue not yet resolved, hermitage and licensed external landscape assets deferred. Device verification required.

## 0.9 Beyond the Valley

Godot 4.6.1 (SAF file access); native photo selection with local storage and Android launcher on UI thread. Independent automatic day/night and randomized weather with 8-second sky/light/fog transitions, clear/cloudy/fog/rain/storm presets and lightweight outdoor rain, three graphics quality profiles, irregular instanced forest canopy, expanded terrain, an explorable stone hermitage beyond the basin, new original stone/slate textures and console details. Hermitage has a simple interior; crypt and path across the lake remain future work. Style B is an artistic direction, not a fully achieved rendering. No external proprietary assets. Android device tests and persistent signing remain outstanding.

## 0.10 Exterior Fidelity

Rebuilt chapel exterior following the supplied image: taller stone nave, gabled slate roof, recessed upper arch, projecting Romanesque entrance with concentric arches and columns, approach walls and rocks. Interior remains provisional until the floor plan arrives. Mountain mesh and rocky detail expanded; exterior timber trim, planters, seating, lanterns and console details. Added experimental installed-app selector (Android package visibility may limit results), alternate local photo picker and failure diagnostics. Climate retained. Still an approximate low-cost reconstruction, not the concept render. Device testing and stable signing outstanding.

## 0.11 Architectural Rebirth

Reconstructed chamfered front facade with real glass, expanded upper terrace with umbrella and telescope, chamfered deck, pitched roof and roof observatory. Preserves working launcher niches and weather. Enlarged the image-inspired hermitage to fit furnished domestic rooms and a real staircase to eight connected underground chambers; the dungeon is in the same scene, not a teleport. Terrain has a stairwell opening. Dungeon floor plan is adapted from the image, not a dimensionally exact survey. CPU-side connectivity check passed for the floor-cell layout; device traversal, lighting, art fidelity and Android integrations still need testing. No paid assets or services.

## 0.12 The Colonna World

New default world, Villa Colonna: contemporary two-floor villa, panoramic glass, terrace, solar panels, garage, furnished living areas and 36 launcher slots with the original retractable tower, personal photos and Elara link. Walkable bridge spans an actual channel with animated water. Garden includes pergola and firepit. Four-storey timber/stone hermitage with two underground floors, alternating stair lanes and eight connected dungeon chambers. Classic Loft remains selectable. Enhanced alpine ridges and snow coloration, optional CC0 photographic diffuse maps from Poly Haven at 1K (wood_planks, medieval_wood, stone_wall, rocky_terrain_02, sparse_grass, concrete_floor_01, snow_02), downloaded during CI with procedural fallbacks; no paid services or copyrighted reference photographs included. Visual fidelity is an approximation, not a photorealistic render; runtime traversal, photo/app functionality and Android performance require device testing. Debug signing remains temporary.

## 0.13-lab — Blender pipeline

GitHub Actions installs Blender from Ubuntu, builds a textured GLB library with bevelled furniture, individually modeled book covers and grouped meshes, and optionally imports the CC0 Poly Haven Wooden Bookshelf Worn (Ulan Cabanilla). Optional 1K CC0 diffuse/normal/roughness maps from Poly Haven; missing assets fall back to original materials. Library lab is selectable via MONDI; Villa Colonna is unchanged. CI attempts a real Godot viewport screenshot, not a concept image. Standard GL Compatibility APK and experimental Mobile Vulkan APK with distinct Android package ID; Vulkan test remains device-dependent. Temporary debug signing still applies. No paid runners or assets.

## 0.13.1 — photographic library test

Required CC0 Poly Haven 1K color, normal and roughness maps (wood_planks, rock_wall_02); case-insensitive API map names. Required real assets: Wooden Bookshelf Worn, Book Encyclopedia Set 01, Wooden Table 02, Dining Chair 02, Wooden Lantern 01. Blender uses linked imported meshes and generates furniture collision bounds; no replacement by primitive furniture on download failure. Isolated library materials, lower ambient light, warm shadow-casting lights. Other worlds retain their prior materials. Assets manifest and actual Godot preview in CI. Runtime rendering and appearance still require tablet verification.

## 0.14-alpha — World Rebirth
First implementation: Colonna 2x2 km bounds with 100 m streamed terrain chunks, four prototype POIs, furniture replacements using reusable Blender GLBs, photographic wood/stone maps, configurable furniture shortcuts (HTTPS/Android package, long press). Existing floor layouts, stairs, tower and dungeon are retained. The final reference architecture, detailed POIs, individually modeled books, fauna, native file selection and settings export are not finished. Optional sofa/bed/tree assets may be unavailable; original furniture is retained for missing sofa/bed. Tablet performance unverified.
