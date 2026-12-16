# Sicnorp 0.4.5 — the console is now a strict grid of even rows

[Русский](https://github.com/RVMXL/Sicnorp/blob/main/docs/RELEASE-0.4.5.ru.md) | English

Second follow-up to the on-device checks: 0.4.4 leveled the rows that
were level on the reference poster, but the deliberately staggered
buttons still made the whole console read as "scattered". This release
removes the stagger completely.

## 1. What changed on screen

- **The constellation is now a strict grid of 7 even rows** — every
  button in a row sits at exactly the same height:
  1. Отклонить (alone, top center)
  2. Стоббить = Зантерить
  3. Логлоп = Сталиозить = Хах = Мандречить
  4. Новусить = Дариделить = **Оротить** = Борик = Порить (center row)
  5. Принять = Раггрить = Лазорить = Сыклонить
  6. Ширито = Калала
  7. Томрин (alone, bottom center)
- Horizontal positions keep the x coordinates measured from the
  reference poster, so the silhouette is still the familiar
  constellation — just perfectly straightened out.
- **The canvas is sized for the grid** (620–700 design units, was
  460–620): seven rows with labels need the extra height. On shorter
  phones the whole grid scales down uniformly (FittedBox), and the rows
  stay even — verified with golden screenshots on a tall (412×892) and
  a short (412×715) screen.
- Nothing else changes: colors, ring, labels, effects and the whole
  call flow stay exactly as in 0.4.4.

## Updating

0.4.5 installs over 0.4.4, 0.4.3, 0.4.2, 0.4.1 and 0.4.0 — the release
signing key is unchanged.

| Platform | Artifact | Notes |
| --- | --- | --- |
| Android arm64-v8a | `Sicnorp-0.4.5-arm64-v8a.apk` | release signature |
| Android armeabi-v7a | `Sicnorp-0.4.5-armeabi-v7a.apk` | release signature |
| Android x86_64 | `Sicnorp-0.4.5-x86_64.apk` | release signature |
| checksums | `SHA256SUMS-android.txt` | sha256 of the APKs above |

## For developers

The offline mock layer is unchanged: `MockFriendsRepository` (friends)
and `MockCallService` (call simulation) behind the `FriendsRepository` /
`CallsRepository` interfaces — swap them for your backend in
`lib/injection.dart`, UI and blocs stay untouched. See the README
"For developers" section.
