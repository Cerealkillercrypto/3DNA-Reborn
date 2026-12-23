# Reborn 2.0 — Genesis

**Abitare lo spazio digitale.**

## First world: Classic Loft
Reconstruct the original reference-inspired two-level loft: atrium, stairs, mezzanine, brick and timber, panoramic glazing, retractable cylindrical navigator, application/media/browser alcoves, exterior deck and lake. Preserve the existing Godot implementation as reference; do not overwrite main. No proprietary assets without permission.

## Desktop-first architecture
Unreal Engine 5, Windows x64, C++ core with Blueprint-authored world interactions. Separate world geometry from desktop services. Use stable object IDs and a versioned local JSON mapping of objects to approved file, folder, application and HTTPS targets. Launch only on explicit interaction; validate targets, avoid shell command concatenation. Native Windows applications open normally outside the 3D viewport initially; embedded windows are a later feasibility investigation. Provide keyboard/mouse navigation, collision, accessible 2D fallback menu, exit to Windows, and persistence. Do not replace Windows Explorer shell in the first release.

## Visual direction
Architectural visualization quality: physically based materials, detailed licensed furniture, natural light, warm evening lighting, reflections, shadows. Evaluate Lumen and Nanite on actual desktop hardware, with scalability presets. Use original or properly licensed assets and record provenance.

## Milestones and acceptance
1. Recover existing Loft geometry and screenshots; inventory reusable assets and interactions.
2. Create UE5 project and a walkable Loft with collision, stairs, lighting and real viewport captures.
3. Connect navigator and physical objects to Windows applications, files and folders; verify actual launches and persistence.
4. Package Windows build; test startup, navigation, frame times, memory, resolution scaling and graceful exit on target hardware. Record measurements, not assumed performance.
5. Polish the Loft before expanding to Villa Colonna, Eremo, territory or Villa Wayne.

## Deferred
Room/world editor, Android, augmented reality, shell replacement, AI integration and embedded native application windows. REA is an optional analysis tool, not a graphics engine; review its source and installation instructions before installing on a development machine.

## Current status
Planning only. Unreal Engine, REA, scene assets, packaged build and runtime tests are not yet provisioned or verified.
