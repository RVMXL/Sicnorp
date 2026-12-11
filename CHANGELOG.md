# Changelog

English | [Русский](CHANGELOG.ru.md)

All notable changes to the **Sicnorp** application are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), versioning follows [SemVer](https://semver.org/).

## [0.1.0] — 2026-12-11

### Added

- Audio calls 1:1 between friends (WebRTC P2P, signaling via Supabase Realtime: SDP in the `calls` row, ICE candidates in the `ice_candidates` table).
- Friends system with all three ways from the spec: by @username, by phone hash (`phone_hash`, the raw number is never stored), by invite token (`sicnorp://invite/<token>` link — opening it sends the friend request automatically).
- Incoming call screen with Accept / Decline and the central **Syklonit** button.
- Sicnorp roulette — 5 absurd scenarios:
  - **Endless ringback (Ghost)** — the session stays `ringing`, the caller keeps hearing ringback;
  - **Schrodinger** — gurgles and noise, then a fake "connection error" after 3 seconds;
  - **Cringe voicemail** — a voice secretary takes the call (on-device ru-RU TTS) and hangs up;
  - **One-click excuse** — instant decline plus an absurd excuse message from the database;
  - **Social roulette** — the call is atomically redirected to a random online user from the `roulette_pool` (RPC `redirect_call_to_random_user`), the caller continues with the stranger.
- Wheel animation on the incoming call screen and a standalone debug screen "Test roulette" to spin scenarios without a call.
- "Ready for social roulette" toggle on the friends screen: opting in puts the profile into the `roulette_pool`.
- Supabase SQL migrations: `profiles`, `friendships`, `calls`, `ice_candidates`, `excuses`, RPC functions, RLS policies, Realtime publications.
- CI on GitHub Actions: static analysis + unit tests + release APK build; APK is attached to `v*` releases.

[0.1.0]: https://github.com/RVMXL/Sicnorp/releases/tag/v0.1.0
