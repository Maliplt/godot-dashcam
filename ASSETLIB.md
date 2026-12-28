# Asset Library entry

Text and settings for the Godot Asset Library form. Not part of the addon.

| Field | Value |
|---|---|
| Asset name | Dashcam |
| Category | Tools |
| Godot version | 4.5 |
| Asset version | 0.1.0 (also in `addons/dashcam/plugin.cfg`, `addons/dashcam/report_writer.gd` and `project.godot`) |
| License | MIT |
| Repository host | GitHub |
| Repository URL | `https://github.com/Maliplt/godot-dashcam` |
| Issues URL | `https://github.com/Maliplt/godot-dashcam/issues` |
| Download commit | the full hash of the release commit |
| Icon URL | `https://raw.githubusercontent.com/Maliplt/godot-dashcam/main/assets/icon.png` (256 x 256, made from `icon.svg`) |
| Preview | `https://raw.githubusercontent.com/Maliplt/godot-dashcam/main/assets/dashcam.png` |

`.gitattributes` leaves everything except `addons/` out of the download, so people get no demo and no tests in their project.

## Description

The last 30 seconds before the bug, as one HTML file.

Dashcam keeps the last seconds of your game in memory: small pictures, pressed keys and actions, log lines, script errors with their backtrace, the values of your nodes and the scene tree. Press F7, or let a script error do it, and all of it is saved as one HTML file. Your tester sends you that file. You open it in a browser and drag the timeline, and everything moves together.

- No account, no server. The file works offline and loads nothing.
- Works in the editor and in exported games. Release exports need one setting.
- `Dashcam.mark("boss spawned")`, `Dashcam.watch(node, ["hp"])`, `Dashcam.save("reason")`.
- User names are taken out of paths, and text typed into input fields is not recorded.

Setup: enable the plugin in Project Settings > Plugins. That is all. The settings are under Project Settings > Dashcam.
