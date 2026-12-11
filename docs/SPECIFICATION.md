# Sicnorp — Main Technical Specification

[Русский](SPECIFICATION.ru.md) | English

| | |
| --- | --- |
| Document version | 1.0 |
| Date | 2026-12-11 |
| Platforms | iOS · Android |
| Stack | Flutter (Dart) · flutter_webrtc · Supabase (PostgreSQL + Auth + Realtime) |

## 1. Concept

**Sicnorp** is a concept humorous VoIP calling app (an analog of Telegram calls) for iOS and Android. The key gimmick: on the incoming call screen, besides the standard Accept and Decline buttons, there is a central **"Syklonit" (Sicnorp)** button that rolls a roulette of 5 absurd excuse scenarios. Neither the caller nor the callee knows which scenario will fire.

Terms:

| Term | Meaning |
| --- | --- |
| "Syklonit" (Sicnorp) | The central button of the incoming call screen and the mechanic of the same name; the app's title |
| Roulette | A random pick of one of the 5 scenarios when "Syklonit" is pressed |
| Excuse scenario | One of the 5 modes of handling an incoming call (section 7) |

## 2. Goals and scope

**Goal** — a working app where two users can call each other, and the callee can either answer normally or "syklonit" the call with one of the 5 scenarios.

**Within concept v1.0:**

* 1:1 audio calls between app users (iOS ↔ Android, P2P over WebRTC);
* a friends system with three ways of adding friends (section 5);
* an incoming call screen with three buttons and the roulette animation;
* a modern dark interface in the style of Telegram Calls.

**Outside v1.0:** video and group calls; web and desktop versions; the "Full chaos console" expansion (all 17 meme buttons) — moved to a separate addendum to this spec (section 11).

## 3. Technology stack

| Layer | Technology | Purpose |
| --- | --- | --- |
| Frontend | Flutter (Dart) | A single codebase for iOS and Android; Clean Architecture + BLoC/Cubit; a modern dark interface in the style of Telegram Calls |
| VoIP engine | `flutter_webrtc` | Direct P2P audio transfer, media track (`MediaStream`) management |
| Backend & signaling | Supabase | PostgreSQL (data), Supabase Auth (user sign-in), Supabase Realtime (call signaling and events) |

## 4. Architecture

The project follows Clean Architecture (data → domain → presentation), state management — BLoC/Cubit. Key domain services:

| Service | Responsibility |
| --- | --- |
| `FriendsService` | All 3 ways of adding friends: search by @nickname, by phone hash, deep link invites |
| `WebRtcSignalingService` | Basic SDP/ICE exchange between peers via Supabase Realtime |
| `SicnorpAudioInjector` | WebRTC audio stream substitution and injection (static noise, answering machine) — the technical base for scenarios 2 and 3 |

## 5. Social & friends system (3 ways)

| # | Method | Mechanics |
| --- | --- | --- |
| 1 | Unique **@nickname** | Search by `profiles.username` in the database |
| 2 | **Phone number** | Contact synchronization or search by the phone number hash (`phone_hash`): the raw number is neither stored nor searched — privacy is enforced at the schema level |
| 3 | **Invite link (deep link)** | Generation of a one-time or permanent invite token like `sicnorp://invite/xyz`; following the link makes the users friends automatically |

Requests and confirmed friends across all three methods are tracked in the `friendships` table (section 8).

## 6. Call flow and signaling

* A regular call goes through the statuses `ringing → active → ended`; the "Syklonit" scenarios add the `sicnorp_ghost` and `sicnorp_roulette` statuses (the `calls` table).
* WebRTC ICE candidates are exchanged via the `ice_candidates` table with Supabase Realtime enabled; the SDP/ICE exchange itself is basic, via Supabase Realtime.
* The user is identified by Supabase Auth; the online status is the `profiles.is_online` flag.

## 7. Core mechanic: the 5-scenario roulette

Pressing **"Syklonit"** randomly activates one of the 5 scenarios:

| # | Scenario | What the caller perceives | What happens technically |
| --- | --- | --- | --- |
| 1 | "Endless ringback" (Ghost Mode) | Endless ringback tones | The callee's call screen closes and the sound goes off, but the session in Supabase stays in the `ringing` status — the caller listens to ringback tones endlessly |
| 2 | "Schrödinger" (dropped call) | Gurgling and static, then an error | The app accepts the WebRTC call, substitutes the microphone track with an audio stream of gurgling and static, and after 3 seconds drops the connection with a fake error |
| 3 | "Cringe answering machine" | A voice secretary, then the call ends | An audio file with a voice secretary ("the tired grandpa", "the secret base", "rescuing a kitten" — a random one) is injected into the WebRTC channel, then the call ends |
| 4 | "One-tap alibi" | A call rejection plus a message with an excuse | The call is declined, and a random absurd excuse from the database is instantly sent to the caller into the messages/notifications table |
| 5 | "Social roulette" (stranger interception) | A conversation with a total stranger | Supabase redirects the call from the calling friend into the waiting pool (`roulette_pool`) and connects them over WebRTC with a random online user of the app instead of you |

Notes:

* Scenario 5 relies on the `profiles.ready_for_roulette` flag (roulette pool membership) and the `redirect_call_to_random_user(call_id)` RPC.
* The excuse database for scenario 4 and the answering-machine audio files for scenario 3 are content tasks; the spec does not fix their volume.

## 8. Data model (Supabase PostgreSQL)

| Object | Purpose |
| --- | --- |
| `profiles` | User profiles: `id, username, phone_hash, invite_token, is_online, ready_for_roulette` |
| `friendships` | Requests and confirmed friends across all 3 adding methods |
| `calls` | Calls and their statuses: `ringing, active, sicnorp_ghost, sicnorp_roulette, ended` |
| `ice_candidates` | WebRTC ICE candidates; Supabase Realtime is enabled for `calls` and `ice_candidates` |
| RPC `redirect_call_to_random_user(call_id)` | An atomic pick of a random peer for scenario 5 — no request races |

`profiles.id` is linked to the Supabase Auth account; the invite token (`invite_token`) serves the `sicnorp://invite/xyz` deep link.

## 9. Interface

Dark theme in the style of Telegram Calls. Screens:

| Screen | Contents |
| --- | --- |
| Sign-in | Sign-in via Supabase Auth |
| Friends | Search and adding via all 3 methods (including generating your own invite link), the friends list, requests |
| Incoming call | Three buttons: Accept, Decline, the central "Syklonit" |
| Roulette | The roulette animation when "Syklonit" is pressed; the debug "Test roulette" button to run a scenario without an incoming call |

## 10. Development plan (strictly by sprints)

### Step 1 — Architecture, Supabase database and signaling

1. Flutter project folder structure (Clean Architecture).
2. A complete SQL migration script for Supabase (PostgreSQL): the `profiles`, `friendships`, `calls`, `ice_candidates` tables (with Supabase Realtime enabled) and the `redirect_call_to_random_user(call_id)` SQL function (RPC) for an atomic pick of a random peer in Scenario 5.
3. The `FriendsService` (3 adding methods) and `WebRtcSignalingService` (basic SDP/ICE exchange via Supabase Realtime) Dart services.

**Acceptance criteria:** the migration applies to a clean Supabase project without manual edits; SDP/ICE exchange and audio session establishment pass between two devices; all 3 ways of adding friends work.

### Step 2 — `SicnorpAudioInjector` and scenarios 1 and 4

Implement `SicnorpAudioInjector` (substituting the WebRTC audio stream with static noise and answering-machine sounds — the base for scenarios 2 and 3) and the logic of the "Endless ringback" (1) and "One-tap alibi" (4) scenarios.

**Acceptance criteria:** scenarios 1–4 work end-to-end on a real call between two devices.

### Step 3 — Interface

Flutter UI: the friends screen, the incoming call screen with three buttons, the roulette animation on the "Syklonit" press, and the "Test roulette" button.

**Acceptance criteria:** the full cycle "call → Syklonit → random scenario" works on iOS and Android; the interface matches the dark Telegram Calls style.

## 11. Beyond v1.0

* **"Full chaos console"** — expanding the incoming call screen to all 17 absurd meme buttons (echo loop, sitcom laughter, fake location, pitch shifter, etc.); to be formalized as a separate addendum to this spec.
* Content filling: the excuse database for scenario 4 and the answering-machine audio files for scenario 3.
