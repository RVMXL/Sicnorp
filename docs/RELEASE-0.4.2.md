# Sicnorp 0.4.2 — the chaos console laid out like the reference

[Русский](https://github.com/RVMXL/Sicnorp/blob/main/docs/RELEASE-0.4.2.ru.md) | English

UI update of the offline showcase. The incoming call screen now arranges
the whole chaos console the way the reference poster does — one labeled
cluster at the bottom of the screen.

## 1. The console as a single constellation

Previously the 17 meme buttons were a wrapped grid in the middle of the
screen, and Accept / Decline stood separately at the very bottom. Now
the whole console is one scatter cluster at the bottom, like on the
reference image:

- **Decline** — top center of the cluster; **Accept** — left side;
  both keep their red/green look;
- **Orote** — the gray ring in the exact center;
- the other 16 buttons scattered around, each with its **name printed
  underneath** (previously names were only in long-press tooltips);
- colors follow the reference: Stob orange, Zanter purple, Loglop gold,
  Stalioze magenta, Hah brown, Mandrech violet, Daridel royal blue,
  Borik olive, Pord navy, Nobuse yellow, Ragger sage, Lazor dark green,
  Shirito light green, Kalala sky blue, Tomrin turquoise, Sicnorp indigo;
- the layout is a 400x460 design canvas scaled to any screen — the whole
  console fits without scrolling, nothing overlaps.

Accepting, declining and every button behave exactly as before — this is
a pure layout change. The CI regression test still walks the full chain
"Call Me Now → incoming screen → Decline → call ended".

## 2. Housekeeping

- README "Release notes" links pointed to the withdrawn 0.4.0 release
  notes; they now link to the current release notes document.

## Updating

0.4.2 installs over 0.4.1 and 0.4.0 — the release signing key is
unchanged.

| Platform | Artifact | Notes |
| --- | --- | --- |
| Android arm64-v8a | `Sicnorp-0.4.2-arm64-v8a.apk` | release signature |
| Android armeabi-v7a | `Sicnorp-0.4.2-armeabi-v7a.apk` | release signature |
| Android x86_64 | `Sicnorp-0.4.2-x86_64.apk` | release signature |
| checksums | `SHA256SUMS-android.txt` | sha256 of the APKs above |

## For developers

The offline mock layer is unchanged: `MockFriendsRepository` (friends)
and `MockCallService` (call simulation) behind the `FriendsRepository` /
`CallsRepository` interfaces — swap them for your backend in
`lib/injection.dart`, UI and blocs stay untouched. See the README
"For developers" section.
