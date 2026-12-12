# Snow Mercy: CrazyGames readiness (v0.5)

Done in code (no SDK needed to build):
- `scripts/Portal.gd`: shim for the CrazyGames SDK. gameplay_start / gameplay_stop (run start, resume, pause, game over), a midgame ad between runs (on PLAY AGAIN only, never on menu buttons), mute while an ad plays, the portal's `muteAudio` setting overrides the game's toggles. No-op when the addon is absent. Tested against a mock: `godot --headless --path . -s tools/test_portal.gd`.
- Google Analytics is skipped when the SDK is present (the portal build ships without it).
- Export: threads and extensions off (already), CSS `user-select: none` in the head include, compressed web export.

Still needed (needs you / the portal):
1. CrazyGames developer account.
2. Download the CrazyGames Godot 4 addon ("crazysdk") from the Godot asset store, copy to `res://addons/crazygames`, enable it in Project Settings > Plugins. Then Portal.gd starts working. Check the exact member names against the addon (Game, Ad, is_initialised_async, get_game_settings): written from the docs, not run against the real addon.
3. Export with their preset, rename the HTML to index.html, test on localhost (demo ads), then in their Developer Portal preview.
4. Size: initial download must be <= 50 MB, and <= 20 MB for the mobile homepage. v0.5 raw: index.wasm 37.7 MB + index.pck 13.0 MB (the wasm compresses a lot with gzip/brotli; check the transferred size in the preview).
5. Store assets: cover images, a short video, description, tags (portrait).
6. Ask CrazyGames before shipping any external analytics. For Basic Launch aim for: 10+ min average play, Day 1 retention 10 to 15 percent, load < 10 s.

## Audit of v0.5.2 (2026-12-12)
Verified by tests (tools/test_portal.gd, tools/test_portal_run.gd against a MOCK SDK; tools/test_spikes.gd autoplay on desktop: 0 of 6858 frames over 25 ms):
- gameplay_start on run start and resume, gameplay_stop on pause and game over, a midgame ad only on PLAY AGAIN, sound muted during the ad and restored after, no Google Analytics when the SDK is present.
- All 8 sound effects are baked WAVs and load; nothing is synthesized at run time; the sfx and music files are in the web pck.
Not verified: the real CrazyGames addon, the web build in a browser (the music lag fix is unconfirmed on Chrome), rewarded ads (none built), tab-hidden behaviour.
Open risks for Full Launch:
1. "Land directly in gameplay" is a Full Launch requirement (gameplay requirements page: "Games should land new users in gameplay immediately. If this is not feasible given the game specifics, a maximum of 1 click is allowed."). Our title needs one tap on ROLL, which fits the exception; the pages do not say whether a title screen counts. Keep the title, keep ROLL as the only click, and build a portal-only auto-start only if review asks.
2. Initial download: wasm 37.7 MB + pck 11.5 MB raw. Confirm the transferred (compressed) size in their preview; the mobile homepage needs <= 20 MB.
3. The portal's mute setting is read at start and around ads only, not live.
4. No external links or cross-promotion text found in the game strings.
