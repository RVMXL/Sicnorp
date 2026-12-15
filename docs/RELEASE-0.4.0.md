# Sicnorp 0.4.0 — offline demo mode and the full 17-button chaos console

[Русский](https://github.com/RVMXL/Sicnorp/blob/main/docs/RELEASE-0.4.0.ru.md) | English

Major concept release. The app no longer needs a server: it ships as an
interactive offline showcase — six mock contacts can "call" you, the
incoming call screen carries all 17 chaos buttons, and a demo simulator
shows and sounds what every button does to the line.

## 1. Works out of the box

Accounts, registration, Supabase config and the setup screen are gone.
The app starts straight on the friends screen: Mom, Boss, Ex, Draft
Office, Debtor Friend, Unknown Number. Tap a contact, press "Call Me
Now" — and it calls you back with a ringtone and vibration. No
internet, no API keys, nothing to configure. Forks can attach their own
backend by replacing two mock classes (`MockFriendsRepository`,
`MockCallService`) behind the existing repository interfaces — see the
README "For developers" section.

## 2. The effect simulator (Demo Mode)

Pressing any of the 17 buttons opens a screen that demonstrates the
effect instead of just describing it:

- **HUD "What the caller hears"** — animated waveform, an outcome
  description and step-by-step audio routing lines ("Mic muted → 1.5 s
  echo loop enabled");
- **real audio demo** — the virtual callee's voice with the actual
  effect layered on it: gurgling static, sitcom laughter, a drill or
  screaming seagulls, elevator music with a queue informant, censor
  beeps, pitch shift, 1.5x speed-up, reversed speech, Simlish, a spoken
  countdown with a fanfare hang-up;
- **Sicnorp** spins the original 5-scenario wheel inside the simulator;
- **Mic Live Test** — record 3 seconds of your voice and hear it
  distorted by the selected button's effect (processed in pure Dart
  DSP, no audio engine dependencies). Stalioze keeps the mic off and
  reads typed text with a robot voice instead.

## 3. Localization under the approved glossary

The interface is now fully bilingual — English and Russian — with a
strict two-column glossary: the Russian UI uses only «Сыклонить»,
«Оротить», «Хах»…, the English UI only Sicnorp, Orote, Hah…. The
language is switchable in the app bar and follows the system locale by
default.

## 4. Smaller APKs

The WebRTC and Supabase stacks were replaced by the local audio engine
(`audioplayers`, on-device TTS, a small WAV recorder). Release APKs are
several times smaller; all demo audio is baked into the app assets.

| Platform | Artifact | Notes |
| --- | --- | --- |
| Android arm64-v8a | `Sicnorp-0.4.0-arm64-v8a.apk` | release signature |
| Android armeabi-v7a | `Sicnorp-0.4.0-armeabi-v7a.apk` | release signature |
| Android x86_64 | `Sicnorp-0.4.0-x86_64.apk` | release signature |
| checksums | `SHA256SUMS-android.txt` | sha256 of the APKs above |

## Updating

- Android: 0.4.0 installs over any 0.3.x build (same release key).
- Preferences from previous versions (Supabase setup) are simply
  ignored — the app does not use them anymore.
