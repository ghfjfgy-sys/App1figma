# SKYBOUND — Lost Isles

A touch-first 3D exploration adventure across floating islands, built for Android with **Godot 4.4.1** and GDScript.

## Gameplay
- Third-person 3D movement and camera look.
- Touchscreen directional controls and jump button.
- Swipe the right side of the screen to rotate the camera.
- Floating islands, bridges, clouds, and eight collectible energy crystals.
- Android ARM64 target.

## Build
The `Build Skybound Android` GitHub Actions workflow downloads the pinned Godot editor and export templates, installs the Android SDK, creates a temporary signing key, exports an APK, verifies its signature, and uploads it as an artifact.

The temporary signing key is unique to each CI run. A later APK signed with a different temporary key may require uninstalling the previous build before installation.

## Project
The Godot project is in `game/`. The original NOVA version remains on the `main` branch while this game is developed on `game-3d-android`.

*Explore beyond the edge of the known sky.*
