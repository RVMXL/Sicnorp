# Sicnorp

[Русский](README.ru.md) | English

<p align="center">
  <img src="docs/preview.png" alt="Sicnorp — the absurd call simulator with the 17-button chaos console" width="720">
</p>

**Sicnorp** is a concept humorous calling app in the spirit of Telegram calls. On the incoming call screen, next to the usual Accept / Decline, there is a constellation of **17 chaos buttons** (Sicnorp, Orote, Hah, Lazor, Zanter, Stob, Mandrech, Loglop, Nobuse, Daridel, Stalioze, Ragger, Shirito, Tomrin, Kalala, Borik, Pord) — each one turns the conversation into an absurd excuse scenario.

The repository ships as an **offline showcase (sandbox)**: the app works out of the box, with no internet connection, no registration and no API keys. Every mock contact can "call" you, and an effect simulator shows and sounds what each button does to the line. Fork the repo and plug your own backend in where the mock layer lives (see [For developers](#for-developers)).

## How the demo works

1. **Friends screen** — six colorful mock contacts right after launch: Mom, Boss, Ex, Draft Office, Debtor Friend, Unknown Number (localized RU / EN).
2. **Friend card** — tap a contact and press **"Call Me Now"**: the contact "calls" you back.
3. **Incoming call simulator** — a realistic ringing screen with ringtone and vibration, Accept / Decline, and the 17-button constellation (long press a button for a hint on what it does).
4. **Effect simulator (Demo Mode)** — tap any of the 17 buttons and see exactly what happens:
   * a **HUD panel "What the caller hears"** with an animated waveform, a plain-language description and step-by-step audio routing lines ("Mic muted → 1.5 s echo loop enabled");
   * a **real audio demo**: the virtual callee's voice (baked into `assets/`) with the actual effect layered on — gurgling static, canned laughter, a drill or screaming seagulls, elevator music, censor beeps, pitch shift, 1.5x speed-up, reversed speech, or the Sicnorp roulette spinning one of its 5 excuses;
   * **Mic Live Test** — record 3 seconds of your own voice and hear it distorted by the selected button.
5. Accept the call normally and the mock callee "talks" in the line every few seconds — a full UI/UX and audio prototype without a single server.

## The chaos console (approved glossary)

| # | Button | Effect |
| --- | --- | --- |
| 1 | **Sicnorp** | Roulette of 5 excuses: endless ringback, gurgling static, cringe voicemail, one-click alibi, reroute to random user #4812 |
| 2 | **Orote** | 1.5 s echo loop — the caller hears themselves back |
| 3 | **Hah** | Sitcom mode — canned laughter, applause and crickets |
| 4 | **Lazor** | Fake location — drill, airport, siren or screaming seagulls over your voice |
| 5 | **Zanter** | Prank bridge — two friends connected, you listen in silence |
| 6 | **Stob** | Matrix lag — audio chopped into 0.3 s loops |
| 7 | **Mandrech** | Pitch shifter — demon bass or chipmunk squeak |
| 8 | **Loglop** | 1.5x speed-up — squirrel-mode conversation |
| 9 | **Nobuse** | Underwater mode — hard low-pass on your mic |
| 10 | **Daridel** | Censor beeper — TV beeps every 3–5 seconds |
| 11 | **Stalioze** | Auto teleprompter (TTS) — a deadpan robot reads what you type |
| 12 | **Ragger** | Walkie-talkie — half-duplex with "pshh… over" static |
| 13 | **Shirito** | Whisper amplifier — breathing at max volume, voice as overloaded bass |
| 14 | **Tomrin** | Music on hold — endless elevator music, "you are number 48 in line" |
| 15 | **Kalala** | Reverse speech — phrases played backwards |
| 16 | **Borik** | Random translator — emotional Simlish instead of your voice |
| 17 | **Pord** | Speedrun call — exactly 5 seconds, spoken countdown, fanfare hang-up |

## Documentation

| Document | Description |
| --- | --- |
| [Main specification](docs/SPECIFICATION.md) | Concept specification v1.0: idea, friends system, the 5-scenario roulette, data model |
| [Release notes](docs/RELEASE-0.4.3.md) | What's in the current release |

Interface languages: **English and Russian** (strict glossary — no transliteration between the two), switchable in the app bar; the default follows the system locale.

## For developers

The app is a UI/UX and audio prototype. All backend communication is isolated behind two interfaces, both currently served by mocks:

| Mock | File | Interface |
| --- | --- | --- |
| `MockFriendsRepository` | `lib/data/repositories/mock_friends_repository.dart` | `FriendsRepository` (`lib/domain/repositories/friends_repository.dart`) |
| `MockCallService` | `lib/data/repositories/mock_calls_repository.dart` | `CallsRepository` (`lib/domain/repositories/calls_repository.dart`) |

To attach a real backend (Supabase, Firebase, your own WebRTC stack):

1. Implement `FriendsRepository` and `CallsRepository` with the same signatures;
2. Register your implementations in `lib/injection.dart` (that's the only wiring point);
3. The BLoC layer (`lib/features/call/bloc/call_bloc.dart`) and all screens keep working unchanged.

Audio pipeline: all 17 effect clips are composed in pure Dart by `EffectComposer` (`lib/data/services/effect_composer.dart`) from WAV sources — the callee voice and spoken lines per language (`assets/audio/ru/`, `assets/audio/en/`) and effect stems (laugh, applause, drill, elevator music, …: `assets/audio/stems/`). The same composer distorts the live microphone recording for the Mic Live Test. Assets are generated by `tool/gen_demo_audio.py` (espeak-ng + numpy), and the ringtone / dial tones are synthesized on the fly by `ToneSynth`.

## Building from source

1. Generate the platform scaffolding and configure the manifest:

   ```bash
   flutter create . --platforms android --org dev.rvmxl
   python3 tool/ci_prepare_android.py   # mic permissions, label, release signing
   ```

2. Run the app: `flutter run`.
3. Release build: `flutter build apk --release --split-per-abi`.

GitHub Actions builds release APKs **split per ABI** (`arm64-v8a`, `armeabi-v7a`, `x86_64`) named `Sicnorp-<version>-<abi>.apk` with a `SHA256SUMS-android.txt`, and signs them with a stable release key stored in repository secrets, so updates install over previous versions.

### Release signing

Updates must be signed with the same key, so the keystore lives in repository secrets:

* `ANDROID_KEYSTORE_BASE64` — the keystore, base64-encoded;
* `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.

Generate once, keep the file safe and never commit it:

```bash
keytool -genkeypair -v -keystore sicnorp-release.jks -alias sicnorp \
  -keyalg RSA -keysize 2048 -validity 10950 \
  -dname "CN=Sicnorp, O=RVMXL, C=RU"
base64 -w0 sicnorp-release.jks   # value for ANDROID_KEYSTORE_BASE64
```

## Support

If the project turned out to be useful, you can support the author:

* **USDT (TRC-20):** `TCq2uVAyJXj8nhA9vZuE1PPMCVq7zVKUo6`
* **TON / USDT (TON):** `UQCgJWZwDLIZ9DTHslrPIFtrx1grTxR1I9Hm1hlnnlVtkTnG`
* **Solana (SOL / USDT):** `CGEmjACKaVNMVkSmurbz9eNT2jD7eHyuA8qdwLogN5Zz`
* **Monero (XMR):** `47bFVBzXMreKg4TFyFWrS6DPGG762dDnb23a2brw7pXxAHztfBBh1EKjTbCNDmUe4i6TsiLjBVB46b9NYZhJ4hL8QhP5oRy`
* **Bitcoin (BTC):** `bc1qax6cc08q5p0l944de4kapnangzw69nuzd9f53e`
* **Ethereum (ETH):** `0x72f0d50a7b88cc10D48015135215A2b1BD81AD0E`
