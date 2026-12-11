# Changelog

English | [Русский](CHANGELOG.ru.md)

All notable changes to the **Sicnorp** application are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), versioning follows [SemVer](https://semver.org/).

## [0.2.2] — 2026-12-11

### Fixed

- **Sign-up / sign-in now work out of the box.** Two root causes were found and eliminated: the live Supabase project was missing its SQL schema (`profiles` / `friendships` / `calls` / `ice_candidates` tables never existed — the login request died right after authentication), and the CI build had no Supabase config, so release APKs shipped with placeholder values and showed the setup screen instead of the login form.

### Added

- The real project config is now baked into builds (repository secrets `SUPABASE_URL` / `SUPABASE_ANON_KEY` plus in-code defaults); the setup screen remains a fallback only.
- Brand app icon: legacy launcher icons for all densities plus an adaptive icon (Android 8+), installed by `tool/ci_prepare_android.py` from committed assets in `tool/app_icon/`.
- Repository preview banner (`docs/preview.png`).

[0.2.2]: https://github.com/RVMXL/Sicnorp/releases/tag/v0.2.2

## [0.2.1] — 2026-12-11

### Fixed

- Release APKs are now **actually signed with the stable release key**: the signing patch silently missed the Flutter 3.27.4 template line (`signingConfig = signingConfigs.debug` instead of the older `signingConfig signingConfigs.debug`), so the pulled v0.2.0 artifacts came out debug-signed while CI reported success. Install 0.2.1 as a fresh install (over v0.1.0 or clean).
- The signing script now fails loudly if the debug signing line cannot be replaced, and CI verifies every release APK certificate (`apksigner`) before attaching it to a release.

[0.2.1]: https://github.com/RVMXL/Sicnorp/releases/tag/v0.2.1

## [0.2.0] — 2026-12-11

### Fixed

- Registration and login work in builds without a baked-in Supabase config: on first launch the app shows an in-app setup screen where the Project URL and anon key are validated with a live `/auth/v1/health` check and saved on the device (no restart needed). Previously such builds pointed at a placeholder address, so every auth request failed.
- Registration now handles email confirmation explicitly: when it is enabled in the Supabase project (the default), the app reports that the account was created and asks to confirm the email and log in, instead of a misleading error.
- Human-readable auth error messages: wrong credentials, unconfirmed email, already registered email, weak password, missing Supabase tables (migrations not applied), no network.

### Changed

- Release APKs are split per ABI (`arm64-v8a`, `armeabi-v7a`, `x86_64`) — each file is several times smaller than the former universal APK.
- Supabase config can be baked in at build time via the new `SUPABASE_URL` / `SUPABASE_ANON_KEY` repository secrets.

[0.2.0]: https://github.com/RVMXL/Sicnorp/releases/tag/v0.2.0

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
