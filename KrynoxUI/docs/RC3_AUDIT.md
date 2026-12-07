# Krynox UI 0.19.0-rc.3 — Branding audit

Baseline: rc.2, reported working by the user. Visual layout and gameplay backend were deliberately not redesigned.

## Library
- Default display name KRYNOX UI; application titles remain configurable.
- Official PNG URL recorded as Brand.LogoURL. Optional custom image loading, PNG header and size validation, native monogram fallback, SetLogo/GetLogo and generation guard. No remote PNG request unless UseBrandLogo=true; library still never mounts on import.
- Header title geometry matches 48px header.
- All 115 distinct named API declarations in the baseline retained; 118 total.

## Separate hub
- Visible branding Krynox Hub, subtitle Blade Ball / Krynox UI. Supports rc.2 and rc.3.
- Removes original Discord invite rather than claiming ownership of it. Preserves legacy internal IDs, paths and attribution for compatibility.
- Adds session diagnostics, window size presets and reset, command palette entries, tracked cleanup table clearing.
- Existing gameplay backend is unchanged except visible message branding and English translations; no additional gameplay mechanics. It is a previously reconstructed source and has not been re-audited for complete behavior or safety.

## Checks actually run
- 17-module build; bundle/source/RBXMX synchronization; static block balance of 44 library Lua/Luau files.
- Lua 5.4 compatibility compilation of library, standalone demo and starter (translated Luau compound assignments).
- Mock gallery plus seven regression groups including logo state/fallback.
- Mock UI-only startup and layout reset of the new hub using both rc.2 and rc.3. No gameplay backend was executed.
- Full hub structural block scan, not native compilation. Backend comparison passed.

## Limits
The PNG URL could not be fetched in this environment (web retrieval failed; container DNS unavailable). Its bytes and Roblox rendering were not verified. Loading the PNG depends on runtime support for HTTP, writefile and custom asset registration; an approved Roblox asset URI is an alternative. Native Luau, real client rendering, Potassium and actual backend behavior were not tested in this revision. Mock objects are permissive and cannot establish pixel-level layout or actual Roblox property behavior. The public raw URL is mutable.
