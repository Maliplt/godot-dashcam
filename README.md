# Dashcam for Godot

**The last 30 seconds before the bug, as one HTML file.** A tester presses F7, or a script error happens, and you get a file you can scrub through: picture, pressed keys, log, node values and scene tree, all at the same moment.

![A recording of the demo game: the playhead moves over the timeline and picture, keys, values and log follow, up to a script error](assets/dashcam.webp)

That is the demo in this repository, with one deliberate bug. At the error you can see it without a debugger: the player has just picked up Coin3, and `target` of SlimeA says `<freed>`. (The picture is drawn from a real saved file by [a script](scripts/readme-picture.mjs), it is not a browser screenshot. Download [examples/slime-bug.html](examples/slime-bug.html) and open it to try the real page.)

## Install

1. Copy `addons/dashcam` into your project.
2. Turn on *Dashcam* in *Project > Project Settings > Plugins*.
3. Play. Press F7. The path of the file is printed in the output, and a small note shows in the game.

Godot 4.5 or newer, GDScript only. No account, no server. The file loads nothing from the network, so you can send it by mail or chat and open it anywhere.

To try the demo, open this repository in Godot and press F5. Walk with WASD and pick up a coin that a slime is after.

Why not F8? When you run the game from the editor, F8 stops it. F9 and F10 are taken by the editor's Game tab. You can pick any key in the settings.

## Reading a file

Drag the timeline. The arrow keys move one step, with Shift one second. Space plays, E goes to the next error. A click on a log line goes to that moment. Red lines are errors. The hill called "Slowest frame" shows where the game stuttered. Yellow values changed at that moment.

## What it records

| | |
|---|---|
| Pictures | 4 a second, 480 pixels wide, JPEG. None when the game runs headless. |
| Input | Keys, mouse buttons, touch, gamepad buttons and sticks, with the action they stand for. Actions pressed from code too. |
| Log | `print`, warnings, errors, and script errors with their backtrace. |
| Values | 10 times a second: position, velocity and simple script variables of every `CharacterBody2D` and `CharacterBody3D`, of the current scene's root and of your autoloads. |
| Scene tree | When it changes, at most twice a second. New nodes are marked. |
| The rest | Frame times, node count, memory, scene changes, system info. |

To record more nodes, add them to the group `dashcam`, or say it in code:

```gdscript
Dashcam.watch($Boss, ["phase", "scale:x"])
Dashcam.mark("boss spawned")

Dashcam.save("player fell through the floor")
Dashcam.saved.connect(func(path: String, reason: String) -> void:
	print("Please send me ", path))
```

`save()` returns the path at once. The file is written on another thread, so wait for `saved` before you read it. There are also `Dashcam.unwatch(node)`, `Dashcam.open_folder()` and the signal `save_failed(message)`.

## In exported games

| | Editor | Debug export | Release export |
|---|---|---|---|
| Records | yes | yes | only with `dashcam/general/enabled_in_release_builds` |
| F7, `save()`, `push_error()` | yes | yes | yes |
| Saves by itself on a script error | yes | yes | **no: Godot does not report them there** |
| Backtraces | yes | yes | only with `debug/settings/gdscript/always_track_call_stacks` |

I checked this with Linux exports of the demo made with the official 4.5 templates. A release build skips the failing line and carries on without a word, so nothing can catch that. **For playtests, export with debug.** The recorder is off in release builds unless you ask for it, so that you don't ship it by accident.

When you run from the editor, a script error stops the game in the debugger first. The file is written after you press Continue.

## Settings

*Project Settings > General > Dashcam*, or `dashcam/...` in code.

| Setting | Default | |
|---|---|---|
| `general/enabled` | on | |
| `general/seconds` | 30 | How much it keeps. |
| `general/hotkey` | `F7` | Also `Ctrl+F12` and the like. Empty for none. |
| `general/show_toast` | on | The note in the game after saving. |
| `general/show_in_file_manager` | off | Opens the folder after saving. Handy for testers. |
| `general/crash_recovery` | off | Exports only. Writes the recording to disk every 3 seconds. If the game crashes or gets killed, the next start turns it into a file. |
| `errors/save_on` | script errors | Or never, or any error, which includes `push_error()`. |
| `errors/seconds_after` | 1 | Waits this long, so that you also see what happened next. |
| `errors/min_seconds_between_saves`, `errors/max_saves_per_run` | 60, 5 | An error in every frame does not fill the disk. |
| `pictures/enabled`, `per_second`, `width`, `jpeg_quality` | on, 4, 480, 0.7 | |
| `values/per_second`, `values/max_nodes` | 10, 24 | |
| `values/watch_characters`, `values/watch_scene_and_autoloads` | on | Autoloads from `res://addons/` are left out. |
| `values/script_variables` | all simple ones | Or only `@export`, or none. |
| `values/extra_properties` | | More property names, for every recorded node that has them. |
| `values/scene_tree`, `values/scene_tree_max_nodes` | on, 300 | |

## What does it cost?

Measured with [test/bench.tscn](test/bench.tscn): 500 moving nodes, 24 of them recorded, 20 log lines and 10 key events a second, for 35 seconds. The machine was a 4-core cloud server with Godot 4.5, busy with other work at the time, so read these as pessimistic:

| Main thread | How often | Median | 99 % below |
|---|---|---|---|
| Ordinary frame | most frames | 0.02 ms | 0.3 ms |
| Values, input state, scene tree | 10 a second | 1.0 ms | 9.3 ms |
| Clean-up | once a second | 0.2 ms | 2.4 ms |
| Mean over all frames, at 144 fps | | 0.18 ms | |
| Reading back a picture (software renderer, separate run) | 4 a second | 6.7 ms | 21 ms |
| `save()` | when it saves | 3 ms, one run | |

The picture number says little about your computer, because there was no graphics card. Run the bench on yours: `godot --path . --disable-vsync res://test/bench.tscn`. Scaling, JPEG and writing the file happen on other threads.

Memory: 7 MB for the 30 seconds in that test, plus 1.5 MB of pictures. All buffers have a limit, by time and by count. The file for those 30 seconds had 2.2 MB.

## Privacy

Everything stays on the computer of the person who plays until they send the file. Look into one before you ask strangers for theirs. It contains pictures of the game window, the log, and the system information you find at the bottom of the page.

- User names are taken out of paths: `C:\Users\someone\...` becomes `~\...` or `C:\Users\***\...`.
- What is typed into a `LineEdit` or `TextEdit` is not recorded as keys. The pictures still show the field.
- Script variables with `password`, `secret`, `token`, `credential` or `api_key` in their name are skipped, also inside small dictionaries. If you `print()` a secret, it is in the log.

## Limits

- Tested on Linux with Godot 4.5 and 4.8, the Compatibility renderer and a software graphics driver. **Not tested: Windows, macOS, Android, iOS, web, a real graphics card, Forward+ and Mobile.** In a web build it should offer the file as a download, but nobody has tried.
- The page was tested in jsdom, which has no eyes. The layout in real browsers needs a look.
- Reading a picture back from the graphics card makes the game wait for it. If you see small stutters, lower `pictures/per_second` or turn pictures off.
- Input is taken from the main window, not from extra `Window` nodes.
- Variables with a getter (`get:`) are left out, because reading them runs your code. Name them in `Dashcam.watch()` if you want them. Getters written as `get = _my_function` can't be told apart from plain variables, so those do run, 10 times a second.
- When a script calls itself forever, the file has the error, but no backtrace. Godot has no room left on the stack for it.
- Errors in C# and GDExtension code come through if Godot reports them. That was not tried.

## Other tools

- [Forge Logger](https://store.godotengine.org/asset/stoneforge-labs/forge-logger/) makes a report with a screenshot, the log and the scene at one moment, and has a hosted dashboard. Dashcam shows how it got there.
- [GodotGIFReplayRecorder](https://github.com/thepolypusher/GodotGIFReplayRecorder) saves the last seconds as a GIF. Better for sharing a funny moment, and there is no log in it.
- [Bugnet](https://bugnet.io/for/godot) collects reports from many players on a server, with an account. Take that if you need a dashboard and not a file.
- [OpenPlaytest](https://github.com/heimixieb/OpenPlaytest) lets an AI play your build from outside and has a 30 second clip in its report. Dashcam is for people who play.

## Licence

[MIT](LICENSE). Contributions: [CONTRIBUTING.md](CONTRIBUTING.md).
