# Sicnorp 0.3.1 — installable APKs and legacy-account sign-in fix

[Русский](https://github.com/RVMXL/Sicnorp/blob/main/docs/RELEASE-0.3.1.ru.md) | English

Patch release over 0.3.0. The 0.3.0 release page shipped **without APK
files**: the CI step that renames artifacts crashed after a fully
successful build, so there was nothing to install. This release carries
the working files.

## 1. APKs are attached for real this time

The rename step passed a filename to `sed` as if it were a file, so the
step died after the build and the release page stayed empty. The step is
now plain bash parameter expansion and fails loudly if no APK files are
found. Artifact names keep the app name and version, split per ABI.

| Platform | Artifact | Notes |
| --- | --- | --- |
| Android arm64-v8a | `Sicnorp-0.3.1-arm64-v8a.apk` | release signature; installs over 0.2.1+ |
| Android armeabi-v7a | `Sicnorp-0.3.1-armeabi-v7a.apk` | release signature |
| Android x86_64 | `Sicnorp-0.3.1-x86_64.apk` | release signature |
| checksums | `SHA256SUMS-android.txt` | sha256 of the APKs above |

## 2. Accounts from the email era can sign in again

Supabase Auth refuses password sign-in while an account's email is not
confirmed. Accounts registered before 0.3.0 (the email + password era)
hit this on every login attempt, even after the app issued them a device
secret. The server functions that hand out the secret
(`sicnorp_confirm_login_by_nickname`, `sicnorp_claim_secret`) now confirm
the email on the way, and existing accounts are confirmed by the one-time
migration `0005_housekeeping_and_legacy_fix.sql`. Both login paths — the
@nickname code and email recovery — work end to end again.

## 3. The database cleans itself up

Free-tier databases have a hard 500 MB limit, so finished calls, stale
"ringing" calls and ICE candidates older than 1 hour, plus consumed
login codes older than 1 day, are now deleted automatically — hourly via
`pg_cron` with a trigger-based fallback on `calls` activity (migration
`0005`). Voice traffic stays strictly P2P over WebRTC; Supabase only ever
holds short signaling JSON and statuses.

## Updating

Install 0.3.1 over any 0.1.x/0.2.x release — the release signature is
unchanged since 0.2.1, so updates install over. New installs need
nothing but the APK; the server-side migration `0005` ships in
`supabase/migrations/`.
