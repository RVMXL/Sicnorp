# Sicnorp 0.4.3 — polish from the first real-device run

[Русский](https://github.com/RVMXL/Sicnorp/blob/main/docs/RELEASE-0.4.3.ru.md) | English

Follow-up to 0.4.2 after checking the console on a real phone: three
visual corrections so the constellation matches the reference poster
even more closely.

## 1. What changed on screen

- **Orote's ring is now drawn almost as wide as the button itself** —
  a custom-painted thick ring with a hollow center. Previously the
  "ring" was a small Material radio icon inside a transparent circle,
  and on a real device it looked about half the size of the neighboring
  buttons. Now it reads the same size as everything else.
- **The green button is labeled "Принять" in Russian** (was
  "Ответить"), exactly like on the reference poster. The English label
  stays "Accept".
- **The console canvas adapts its height to the screen** (460–620
  design units, chosen from the free space below the header). On tall
  phones the cluster now fills the bottom of the screen instead of
  floating in the middle with large empty bands above and below it.
  On shorter screens nothing changes — the 460-unit minimum keeps the
  buttons comfortably large.

Nothing else is touched: buttons, effects, the mic test and the
regression chain "Call Me Now → incoming screen → Decline" work
exactly as in 0.4.2.

## Updating

0.4.3 installs over 0.4.2, 0.4.1 and 0.4.0 — the release signing key is
unchanged.

| Platform | Artifact | Notes |
| --- | --- | --- |
| Android arm64-v8a | `Sicnorp-0.4.3-arm64-v8a.apk` | release signature |
| Android armeabi-v7a | `Sicnorp-0.4.3-armeabi-v7a.apk` | release signature |
| Android x86_64 | `Sicnorp-0.4.3-x86_64.apk` | release signature |
| checksums | `SHA256SUMS-android.txt` | sha256 of the APKs above |

## For developers

The offline mock layer is unchanged: `MockFriendsRepository` (friends)
and `MockCallService` (call simulation) behind the `FriendsRepository` /
`CallsRepository` interfaces — swap them for your backend in
`lib/injection.dart`, UI and blocs stay untouched. See the README
"For developers" section.
