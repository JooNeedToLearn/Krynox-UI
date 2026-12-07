# RC.5 integrated repository audit

Base: supplied `KrynoxUI_0.19.0-rc.3_GitHub(3).zip`. The original modular units were checked against distribution anchors before applying the RC.5 changes. The prior updater is not required and is not included.

## Changes
- `03_window_runtime.lua`: official-logo launcher, pointer discrimination, remembered position, clamping, input routing, focus/visibility cancellation and cleanup. Existing button focus and navigation wiring are reused. No extra global input listeners or frame polling.
- `04_containers.lua`: cancel active launcher input when SetVisible is called.
- `07_version.lua`: RC.5; template defaults updated. All distribution artifacts rebuilt from the canonical source.
- `tests/LogicMock.lua`: six integrated regression groups exercise real rebuilt bundle via mock input events. Existing component regression groups retained.

## Scope and limits
The original named APIs and source files are retained. Testing covers translated Lua 5.4 syntax, structural checks, synchronization and logic fixture behavior; it does not establish native Luau compilation, actual Roblox input/rendering or compatibility with a specific external runtime. Automatic official logo loading requires the existing supported image loader; without it a native fallback is shown. Logo URL retained from RC.3, actual network download/rendering not tested. There is no claim of a measured RAM or FPS improvement. Other library components have not received a fresh exhaustive runtime audit. No changes have been pushed to GitHub.
