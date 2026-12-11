# Sicnorp

[Русский](README.ru.md) | English

<p align="center">
  <img src="docs/preview.png" alt="Sicnorp — excuse calls &amp; the chicken-out wheel" width="720">
</p>

**Sicnorp** is a concept humorous VoIP calling app for iOS and Android, in the spirit of Telegram calls. On the incoming call screen, next to the usual Accept / Decline, there is a central **"Syklonit" (Sicnorp)** button: pressing it rolls a roulette of 5 absurd excuse scenarios — from the endless ringback tone to rerouting the caller to a random online stranger. Stack: Flutter (Dart) + flutter_webrtc (P2P audio) + Supabase (PostgreSQL, Auth, Realtime).

## Documentation

| Document | Description |
| --- | --- |
| [Main specification](docs/SPECIFICATION.md) | Technical specification v1.0: concept, stack, friends system, the 5-scenario roulette, data model, sprint plan |

## Status

v0.3.0 reworks authorization the Telegram way. An account is created automatically from a phone number — no email, no password. The number is stored server-side only; your public identity is a unique **@nickname** friends use to find you. The device with the SIM stays signed in (the session persists), and a login from a new device by @nickname sends a confirmation code **into the app on the account's device** over Supabase Realtime — no SMS provider needed (works on the free plan). Email can be attached optionally, purely for account recovery via a one-time code.

The Supabase schema ships as `supabase/migrations/` (profiles / friendships / calls / ice_candidates + the phone-auth RPCs), RLS is enabled everywhere, and the Security Advisor is clean. The launcher ships with the brand icon (legacy + adaptive), and the Supabase project config is baked into CI builds, so sign-up works out of the box; the in-app setup screen remains only as a fallback.

GitHub Actions builds release APKs **split per ABI** (`arm64-v8a`, `armeabi-v7a`, `x86_64`) named `Sicnorp-<version>-<abi>.apk` with a `SHA256SUMS-android.txt`, and signs them with a stable release key stored in repository secrets, so updates install over previous versions.

The "Full chaos console" expansion (all 17 meme buttons) is planned as separate steps — see the roadmap issue.

## Getting started

1. Create a Supabase project and run the SQL from `supabase/migrations/` in order (SQL Editor or `supabase db push`).
2. Generate the platform scaffolding and configure the manifest:

   ```bash
   flutter create . --platforms android --org dev.rvmxl
   python3 tool/ci_prepare_android.py   # permissions, sicnorp:// deep link, release signing
   ```

3. Give the app its Supabase config — either way works:

   * **At build time** — run with defines or set the `SUPABASE_URL` / `SUPABASE_ANON_KEY` repository secrets (CI bakes them into the APK):

     ```bash
     flutter run \
       --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
       --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
     ```

   * **On the device** — install an APK without config: on first launch the app shows a setup screen, paste the Project URL and anon key there (values are stored locally and survive restarts).

4. Release build: `flutter build apk --release --split-per-abi`.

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
