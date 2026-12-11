# Street Hustle: Bayview Stories

A story-driven PC game prototype set in a procedurally built neighborhood. The original browser version remains available as `index.html`; the new Godot 4 project is in [`pc-game/`](pc-game/).

## Play on Windows

The project is configured to build a standalone Windows executable with GitHub Actions. Open the repository's **Actions → Build Windows game**, select a successful run, and download the `Street-Hustle-Bayview-Windows` artifact. The executable contains the game data; no separate `.pck` file is needed.

To make a permanent downloadable release, push a version tag such as `v0.1.0`. The same build workflow attaches the Windows game to a GitHub Release.

## Run from source

Install Godot 4.8 or newer, import `pc-game/project.godot`, and press **F6** or **F5**.

## Controls

- **WASD** move, **Shift** run, **Space** jump
- **Mouse** look, **E** talk or deliver, **Esc** release/capture cursor

## First story slice

Return to Bayview, help Lena restock the community pantry, then find three records that can help the neighborhood defend its future. The city is generated from a large 8-by-8 district grid. Uploaded asphalt artwork textures the roads; the three HDR panoramas light and reflect in Lena's garage, the community center, and the old records room.

The Windows build is a prototype, not a finished commercial game. Mobile support and additional content are planned after the PC controls and mission loop are established.
