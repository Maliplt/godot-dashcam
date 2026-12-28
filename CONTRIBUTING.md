# Contributing

A saved file that shows the problem is the best bug report. Open it first: it has pictures and log lines of your game in it.

- The repository is a Godot project. Open it with 4.5 or newer and press F5 to play the demo.
- Tests: `cd test && npm install && GODOT=/path/to/godot npm test`. That runs the checks inside Godot without a window, then opens the file they made in jsdom and scrubs through it.
- The page is `viewer/viewer.html`. After a change run `node scripts/build-viewer.mjs`, which copies it into `addons/dashcam/viewer_template.gd`. A test checks that you did.
- Text from a game is never put into the page as HTML. Use `textContent`.
- What costs time in `_process`? `godot --path . --disable-vsync res://test/bench.tscn` tells you. Please run it before and after.
- The README pictures come from `scripts/readme-picture.mjs`, see the comment at its top.
