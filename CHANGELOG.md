# Changelog

English | [Русский](CHANGELOG.ru.md)

All notable changes to the **Sicnorp** application are documented here.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), versioning follows [SemVer](https://semver.org/).

## [0.4.5] — 2026-12-17

### Changed

- **The console is now a strict grid: 7 even rows, every button in a row at exactly the same height.** The deliberate stagger kept from the reference in 0.4.4 still read as "scattered" on a real device, so all vertical offsets are gone: Стоббить = Зантерить; Логлоп = Сталиозить = Хах = Мандречить; Новусить = Дариделить = Оротить = Борик = Порить (center row); Принять = Раггрить = Лазорить = Сыклонить; Ширито = Калала; Томrin stays alone at the bottom center, Отклонить alone at the top. Horizontal positions keep the reference x coordinates.
- **The canvas is sized for the grid** (620–700 design units, was 460–620): seven rows with labels need the taller canvas; on shorter phones the whole grid scales down uniformly via FittedBox, rows stay even.

[0.4.5]: https://github.com/RVMXL/Sicnorp/releases/tag/v0.4.5

## [0.4.4] — 2026-12-17

### Changed

- **The console constellation is aligned into even rows, exactly like the reference poster.** Button positions are now measured from the reference image pixel-by-pixel (by color): Стоббить = Зантерить, Логлоп = Сталиозить, Новусить = Оротить = Порить exactly on the canvas center line, Принять = Лазорить, Ширито = Калала; the deliberately staggered buttons (Мандречить, Хах, Дариделить, Борик, Раггрить, Сыклонить, Томрин) keep their reference heights. Extraction script kept in `scripts/extract_reference_layout.py`.

[0.4.4]: https://github.com/RVMXL/Sicnorp/releases/tag/v0.4.4

## [0.4.3] — 2026-12-17

### Changed

- **Orote's ring is drawn at nearly the button's full width** (custom-painted thick ring with a hollow center), so in the constellation it reads the same size as the other buttons instead of a small radio icon.
- **The green button is labeled "Принять" in Russian** (was "Ответить"), matching the reference poster; English stays "Accept".
- **The console canvas adapts its height to the screen** (460–620 design units): on tall phones the cluster fills the bottom without large empty bands above and below it.

[0.4.3]: https://github.com/RVMXL/Sicnorp/releases/tag/v0.4.3

## [0.4.2] — 2026-12-17

### Changed

- **The chaos console is laid out like the reference poster.** The whole console — Decline on top, Orote as the gray ring in the exact center, Accept at the left, and the other buttons scattered around — now sits at the bottom of the incoming call screen as one labeled cluster: every button carries its name underneath (previously only in long-press tooltips), colors follow the reference, and the 400x460 design canvas scales to any screen with no scrolling.

### Fixed

- README "Release notes" links pointed to the withdrawn 0.4.0 release notes; they now link to the current release notes document.

[0.4.2]: https://github.com/RVMXL/Sicnorp/releases/tag/v0.4.2

## [0.4.1] — 2026-12-17

### Fixed

- **"Call Me Now" works again.** The button on a contact profile card did nothing: the call bloc was provided inside the home route, while the card is a pushed screen and could not reach the provider (ProviderNotFoundException). The provider now sits above the app navigator and is reachable from every pushed screen (contact card, effect simulator). A CI regression test taps the button and expects the incoming call screen.

[0.4.1]: https://github.com/RVMXL/Sicnorp/releases/tag/v0.4.1

## [0.4.0] — 2026-12-15

### Removed

- **The backend is gone: the app is now a standalone offline showcase.** No Supabase, no accounts, no registration or login screens, no API keys — Sicnorp works out of the box, including with no internet connection. The mock friends repository and mock call service remain the single integration points for forkers (see the README "For developers" section).

### Added

- **The full chaos console on the incoming call screen.** All 17 meme buttons from the expansion spec, in a constellation of colored round buttons with the handset icon tilted at its own angle; a long press shows what each button does. Names follow the approved glossary (Sicnorp, Orote, Hah, Lazor, Zanter, Stob, Mandrech, Loglop, Nobuse, Daridel, Stalioze, Ragger, Shirito, Tomrin, Kalala, Borik, Pord).
- **Effect simulator (Demo Mode) for every button.** A HUD panel "What the caller hears" with an animated waveform, a description of the outcome and step-by-step audio routing lines; a real audio demonstration of the effect over the virtual callee's voice; the Sicnorp button spins the 5-scenario wheel inside the simulator.
- **Mic Live Test.** A 3-second recording of your own voice is processed by the selected button's effect in pure Dart DSP and played back — hear exactly how the button distorts speech. Stalioze keeps the mic off and instead reads typed text with an emotionless robot voice.
- **Six colorful mock contacts** on the friends screen: Mom, Boss, Ex, Draft Office, Debtor Friend, Unknown Number — each opens a profile card with a "Call Me Now" button that triggers a simulated incoming call (ringtone, vibration).
- **Interface localization RU / EN** with the strict two-column glossary (no transliteration between languages), switchable in the app bar and following the system locale by default.

### Changed

- Release APKs are several times smaller: the WebRTC and Supabase stacks are replaced by the local audio engine (`audioplayers` + on-device TTS + a tiny WAV recorder for the mic test). All demo audio (callee voice, effect lines, stems) is baked into `assets/audio/`.
- The Sicnorp wheel, its scenario names and the outcome texts are localized in both interface languages.

[0.4.0]: https://github.com/RVMXL/Sicnorp/releases/tag/v0.4.0

## [0.3.1] — 2026-12-11

### Fixed

- **Accounts created before 0.3.0 can sign in again.** Supabase Auth refuses password sign-in while an account's email is unconfirmed, so legacy (email-era) accounts failed with "Email not confirmed" even after the app issued them a device secret. The server functions that hand out the secret (`sicnorp_confirm_login_by_nickname`, `sicnorp_claim_secret`) now confirm the email on the way, and existing accounts were confirmed by the one-time migration `0005`.

### Added

- **Automatic database housekeeping.** Finished calls, stale "ringing" calls and ICE candidates older than 1 hour, plus consumed login codes older than 1 day, are deleted automatically — hourly via `pg_cron` and, as a fallback, by a trigger on `calls` activity. Keeps the free-tier database far below the 500 MB limit (migration `0005`).

[0.3.1]: https://github.com/RVMXL/Sicnorp/releases/tag/v0.3.1

## [0.3.0] — 2026-12-11

### Changed

- **Authorization reworked the Telegram way.** An account is now created automatically from a phone number: enter the number (prefilled from the SIM when possible) and pick a @nickname — no email, no password, no confirmation letter. The phone number is stored only in Supabase Auth and is never exposed through the API; the public identity is the unique @nickname.
- **Login by @nickname with a code on the account's device.** From a new device, enter the @nickname: a 6-digit code appears **in the app on the device where the account is already signed in** (the one with the SIM), delivered over Supabase Realtime — no SMS provider, works on the free plan. Codes expire in 5 minutes, are single-use, and rate-limited.
- Email is now optional and used **only for account recovery** (one-time code via the built-in Supabase mailer), attached from the new Account sheet.
- Friends are found by @nickname or invite link; phone-hash search is gone (the number is hidden now).
- New Account sheet: change @nickname, attach a recovery email, sign out. Incoming login codes show as dialogs on the account's device (also drained at startup if the app was closed).

### Fixed

- **The actual root cause of "sign-up/sign-in does not work" is closed at the database level.** GoTrue scans `auth.users` rows into Go structs; rows inserted via SQL with `NULL` in `confirmation_token` / `recovery_token` / `email_change_token_new` / `email_change` (these columns have no DEFAULT) made GoTrue return 500 "Database error querying schema" for **every request touching those rows** — sign-in, admin user list, everything. Migration `0004_phone_auth.sql` backfills those columns to `''` and the new auth RPCs always write empty strings.
- Supabase Security Advisor alerts are cleared: the junk `_migration_0001..0003` tables (RLS disabled, full `anon` access) are dropped, all tables have RLS, and policies use `(select auth.uid())` (fixes the "Auth RLS Initialization Plan" performance warnings).

### Added

- APK artifacts are named after the app: `Sicnorp-<version>-<abi>.apk` plus `SHA256SUMS-android.txt` attached to releases.
- The phone number field is auto-filled from the SIM card (runtime `READ_PHONE_STATE`/`READ_PHONE_NUMBERS` permission; falls back to manual entry).

[0.3.0]: https://github.com/RVMXL/Sicnorp/releases/tag/v0.3.0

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
- Incoming call screen with Accept / Decline and the central **Sicnorp** button.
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
