# Sicnorp

[Русский](README.ru.md) | English

**Sicnorp** is a concept humorous VoIP calling app for iOS and Android, in the spirit of Telegram calls. On the incoming call screen, next to the usual Accept / Decline, there is a central **"Syklonit" (Sicnorp)** button: pressing it rolls a roulette of 5 absurd excuse scenarios — from the endless ringback tone to rerouting the caller to a random online stranger. Stack: Flutter (Dart) + flutter_webrtc (P2P audio) + Supabase (PostgreSQL, Auth, Realtime).

## Documentation

| Document | Description |
| --- | --- |
| [Main specification](docs/SPECIFICATION.md) | Technical specification v1.0: concept, stack, friends system, the 5-scenario roulette, data model, sprint plan |

## Status

v0.1.0 is implemented strictly per the main spec sprints: architecture (Clean Architecture + BLoC), Supabase SQL migrations with the `redirect_call_to_random_user` RPC, WebRTC signaling, all 5 Sicnorp scenarios, friends and call screens with the wheel animation and the "Test roulette" debug button. GitHub Actions builds the release APK (artifact on every push to `main`, attached to `v*` releases). The "Full chaos console" expansion (all 17 meme buttons) will be a separate addendum.

## Getting started

1. Create a Supabase project and run the SQL from `supabase/migrations/` in order (SQL Editor or `supabase db push`).
2. Generate the platform scaffolding and configure the manifest:

   ```bash
   flutter create . --platforms android --org dev.rvmxl
   python3 tool/ci_prepare_android.py   # permissions, sicnorp:// deep link, app label
   ```

3. Run the app with your project keys:

   ```bash
   flutter run \
     --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
   ```

Readiness for the Social roulette is toggled on the friends screen — the profile then joins the `roulette_pool`. To build a release APK: `flutter build apk --release`.

## Support

If the project turned out to be useful, you can support the author:

* **USDT (TRC-20):** `TCq2uVAyJXj8nhA9vZuE1PPMCVq7zVKUo6`
* **TON / USDT (TON):** `UQCgJWZwDLIZ9DTHslrPIFtrx1grTxR1I9Hm1hlnnlVtkTnG`
* **Solana (SOL / USDT):** `CGEmjACKaVNMVkSmurbz9eNT2jD7eHyuA8qdwLogN5Zz`
* **Monero (XMR):** `47bFVBzXMreKg4TFyFWrS6DPGG762dDnb23a2brw7pXxAHztfBBh1EKjTbCNDmUe4i6TsiLjBVB46b9NYZhJ4hL8QhP5oRy`
* **Bitcoin (BTC):** `bc1qax6cc08q5p0l944de4kapnangzw69nuzd9f53e`
* **Ethereum (ETH):** `0x72f0d50a7b88cc10D48015135215A2b1BD81AD0E`
