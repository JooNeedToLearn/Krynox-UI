# 0.19.0-rc.1 Obsidian V8 integration

Baseline: user-supplied KrynoxUI(10).lua; V8 visual reference: KrynoxUI_Obsidian_V8.lua.

- 109 existing named method declarations retained; 110 total. This is a declaration comparison, not proof of behavioral compatibility.
- 24 unique reference asset IDs matched in Fluent/src/Icons.lua. Asset availability/rendering in Roblox is not verified.
- The original advanced API, profile/config managers, command palette, keybind list, data table, and notifications remain in the source. Advanced widget visuals were not individually redesigned.
- Default window size, footer and section columns changed; explicit old configuration still supported (Columns=1, Footer=false). Search is global; full V8 inline filtering and independently scrolling columns were not ported.
- Library does not mount until Window() is called. Demo and starter are separate. Existing toast notifications still render in the original notification host; use SetStatus for non-overlapping feedback.

## Verification
17 source units · 7763 lines · SHA256 aebaaa1a1dea11f4bad3bab637df681d894392a2c89a6e311df08eaa55016a5c
PASS static block balance: 41 Lua/Luau files
PASS bundle/source/model synchronization
PASS version, API wiring, and duplicate named method checks
NOTE This is a structural check, not a Luau parser, analyzer, or runtime test.

Lua 5.4 compatibility syntax check (simple Luau compound assignments translated in a temporary copy): passed.
Minimal Lua 5.4 logic mock: gallery mount, four tabs, toggle/slider/dropdown/segmented values, collapse, responsive reflow state, theme switch, minimize/restore and destroy passed. This mock does not validate Roblox property reflection or pixels.
Native Luau compiler, native Roblox rendering, complete runtime regression suite and Potassium runtime: not executed.
