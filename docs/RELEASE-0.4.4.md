# Sicnorp 0.4.4 — the constellation now sits in even rows, like the reference

[Русский](https://github.com/RVMXL/Sicnorp/blob/main/docs/RELEASE-0.4.4.ru.md) | English

Follow-up to 0.4.3 after the on-device check: buttons that read as one
row on the reference poster no longer drift apart vertically in the app.

## 1. What changed on screen

- **All button positions are re-measured from the reference image
  pixel-by-pixel.** Instead of eyeballed coordinates, each button's
  center is extracted from «пример кнопок.png» by its color (the
  extraction script lives in `scripts/extract_reference_layout.py`),
  and rows that are level on the poster are level in the app:
  - Стоббить = Зантерить,
  - Логлоп = Сталиозить,
  - **Новусить = Оротить = Порить — exactly on the canvas center
    line**, with Дариделить and Борик stepped above/below it,
  - Принять = Лазорить,
  - Ширито = Калала, with Томрин below on the vertical spine.
- The deliberately staggered buttons keep their reference heights, so
  the scatter still looks organic — but every row that reads as level
  on the poster now reads as level on the phone.
- Nothing else changes: colors, ring, labels, effects and the whole
  call flow stay exactly as in 0.4.3.

## Updating

0.4.4 installs over 0.4.3, 0.4.2, 0.4.1 and 0.4.0 — the release
signing key is unchanged.

| Platform | Artifact | Notes |
| --- | --- | --- |
| Android arm64-v8a | `Sicnorp-0.4.4-arm64-v8a.apk` | release signature |
| Android armeabi-v7a | `Sicnorp-0.4.4-armeabi-v7a.apk` | release signature |
| Android x86_64 | `Sicnorp-0.4.4-x86_64.apk` | release signature |
| checksums | `SHA256SUMS-android.txt` | sha256 of the APKs above |

## For developers

The offline mock layer is unchanged: `MockFriendsRepository` (friends)
and `MockCallService` (call simulation) behind the `FriendsRepository` /
`CallsRepository` interfaces — swap them for your backend in
`lib/injection.dart`, UI and blocs stay untouched. See the README
"For developers" section.
