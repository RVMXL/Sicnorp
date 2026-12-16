# Sicnorp 0.4.1 — "Call Me Now" fixed

[Русский](https://github.com/RVMXL/Sicnorp/blob/main/docs/RELEASE-0.4.1.ru.md) | English

Hotfix release. The whole previous release set (v0.2.1–v0.4.0) has been
withdrawn: older versions shipped the removed server architecture, and
0.4.0 shipped with a dead "Call Me Now" button. 0.4.1 is the first
clean release page of the offline demo.

## 1. "Call Me Now" works again

On a contact profile card the button did nothing. The call bloc was
provided inside the home route, while the card is a pushed screen — a
sibling of the home route in the navigator — so its context could not
see the bloc and every tap failed with a ProviderNotFoundException.

The bloc provider now sits above the app navigator, next to the locale
cubit, and is reachable from every pushed screen (contact card, effect
simulator). A regression test in CI opens a contact card, taps
"Call Me Now" and expects the incoming call screen with ringtone and
vibration, so this exact path can no longer silently break.

## 2. Releases cleaned up

All releases and git tags of the server era (v0.2.0–v0.3.1) plus the
broken v0.4.0 have been deleted. The Releases page now holds only the
current offline architecture.

## Updating

0.4.1 installs over 0.4.0 — the release signing key is unchanged. If
a 0.2.x/0.3.x build is still installed, update straight over it; the
app ignores any leftover preferences from the server era.

| Platform | Artifact | Notes |
| --- | --- | --- |
| Android arm64-v8a | `Sicnorp-0.4.1-arm64-v8a.apk` | release signature |
| Android armeabi-v7a | `Sicnorp-0.4.1-armeabi-v7a.apk` | release signature |
| Android x86_64 | `Sicnorp-0.4.1-x86_64.apk` | release signature |
| checksums | `SHA256SUMS-android.txt` | sha256 of the APKs above |
