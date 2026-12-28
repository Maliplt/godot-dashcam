# Changelog

## 0.1.0

First version.

- Records pictures, input, log, script errors with backtrace, node values and the scene tree of the last 30 seconds.
- F7 or a script error writes one HTML file with everything on one timeline.
- `Dashcam.mark()`, `Dashcam.watch()`, `Dashcam.save()`, signals `saved` and `save_failed`.
- Optional recovery of the recording after a crash.
