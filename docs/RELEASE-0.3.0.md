# Sicnorp 0.3.0 — phone-first authorization

[Русский](https://github.com/RVMXL/Sicnorp/blob/main/docs/RELEASE-0.3.0.ru.md) | English

Feature release. Authorization is reworked the Telegram way: no more email
confirmation letters, no passwords to forget — and the long-standing
"sign-up/sign-in does not work" bug is fixed at the database level.

## 1. An account is created from a phone number, automatically

Enter the phone number (the app tries to read it from the SIM card first)
and pick a @nickname. That's it — no email, no password, no confirmation
letter. The number is stored only in Supabase Auth and is never exposed
through the API; friends find you by the unique @nickname or by your
invite link (`sicnorp://invite/<token>`).

## 2. Login by @nickname: the code arrives on the account's device

The device where the account was created (the one with the SIM) stays
signed in. From a new device, enter the @nickname and a 6-digit code
appears **in the Sicnorp app on the account's device** — delivered over
Supabase Realtime, no SMS provider required, so it works on the free
Supabase plan. Codes are single-use, expire in 5 minutes, and are
rate-limited. Email can be attached optionally from the new Account
sheet and is used only for recovery with a one-time code.

## 3. The "authorization does not work" bug, closed for real

GoTrue (Supabase Auth) scans `auth.users` rows into Go structs. Rows
inserted through SQL with `NULL` in `confirmation_token`,
`recovery_token`, `email_change_token_new` or `email_change` — columns
without a DEFAULT — made GoTrue fail with 500 "Database error querying
schema" on **every** request touching such rows: sign-in, the admin user
list, everything. This is what killed sign-in despite a healthy schema.
Migration `0004_phone_auth.sql` backfills those columns to `''` and the
new auth RPCs always write empty strings. The Supabase Security Advisor
is now clean too: the junk `_migration_0001..0003` tables (RLS disabled,
full `anon` access) are dropped, RLS is enabled everywhere, and policies
use `(select auth.uid())`.

## 4. Artifacts and packaging

| Platform | Artifact | Notes |
| --- | --- | --- |
| Android arm64-v8a | `Sicnorp-0.3.0-arm64-v8a.apk` | release signature; installs over 0.2.x |
| Android armeabi-v7a | `Sicnorp-0.3.0-armeabi-v7a.apk` | release signature |
| Android x86_64 | `Sicnorp-0.3.0-x86_64.apk` | release signature |
| checksums | `SHA256SUMS-android.txt` | sha256 of the APKs above |

APK files are now named after the app. The phone-number field is
auto-filled from the SIM where possible (runtime
`READ_PHONE_STATE`/`READ_PHONE_NUMBERS` permission; manual entry as the
fallback).

## Updating

Install 0.3.0 over any 0.1.x/0.2.x release — the release signature is
unchanged since 0.2.1. Existing accounts of the old email+password scheme
keep working: they can sign in by email recovery or ask for a code via
their @nickname.
