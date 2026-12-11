# Sicnorp

Русский | [English](README.md)

<p align="center">
  <img src="docs/preview.png" alt="Sicnorp — звонки-отмазки и рулетка «Сыклонить»" width="720">
</p>

**Sicnorp** — концептуальная юмористическая VoIP-звонилка для iOS и Android в духе звонков Telegram. На экране входящего вызова рядом с обычными «Принять» и «Отклонить» есть центральная кнопка **«Сыклонить» (Sicnorp)**: нажатие запускает рулетку из 5 абсурдных сценариев отмазки — от бесконечного гудка до переброса звонящего на случайного онлайн-незнакомца. Стек: Flutter (Dart) + flutter_webrtc (P2P-аудио) + Supabase (PostgreSQL, Auth, Realtime).

## Документация

| Документ | Описание |
| --- | --- |
| [Основное ТЗ](docs/SPECIFICATION.ru.md) | Техническое задание v1.0: концепция, стек, система друзей, рулетка из 5 сценариев, модель данных, план по спринтам |

## Статус

v0.2.2 реализует спринты основного ТЗ: архитектура (Clean Architecture + BLoC), SQL-миграции Supabase с RPC `redirect_call_to_random_user`, сигналинг WebRTC, все 5 сценариев «Сыклонить», экраны друзей и вызова с анимацией рулетки и кнопкой «Тест рулетки». Лаунчер получил фирменную иконку (legacy + adaptive), а конфигурация Supabase зашита в CI-сборки — регистрация и вход работают сразу после установки; экран настройки остаётся только запасным вариантом.

GitHub Actions собирает релизные APK **с разбивкой по ABI** (`arm64-v8a`, `armeabi-v7a`, `x86_64`) — каждый в несколько раз меньше универсального — и подписывает их стабильным ключом из секретов репозитория, поэтому обновления встают поверх предыдущих версий.

Расширение «Полный пульт хаоса» (все 17 кнопок из мема) разбито на отдельные шаги — см. issue с дорожной картой.

## Запуск

1. Создайте проект Supabase и выполните SQL из `supabase/migrations/` по порядку (SQL Editor или `supabase db push`).
2. Сгенерируйте платформенный скаффолд и настройте манифест:

   ```bash
   flutter create . --platforms android --org dev.rvmxl
   python3 tool/ci_prepare_android.py   # права, deep link sicnorp://, подпись release-сборки
   ```

3. Сообщите приложению конфигурацию Supabase — любой из способов:

   * **При сборке** — запустите с dart-define или задайте секреты репозитория `SUPABASE_URL` / `SUPABASE_ANON_KEY` (CI зашьёт их в APK):

     ```bash
     flutter run \
       --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
       --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
     ```

   * **На устройстве** — установите APK без конфигурации: при первом запуске откроется экран настройки, вставьте туда Project URL и anon key (значения сохраняются локально и переживают перезапуски).

4. Сборка релиза: `flutter build apk --release --split-per-abi`.

### Подпись релизов

Обновления должны быть подписаны одним и тем же ключом, поэтому кейстор живёт в секретах репозитория:

* `ANDROID_KEYSTORE_BASE64` — кейстор в base64;
* `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`.

Ключ генерируется один раз, файл храните в надёжном месте и не коммитьте:

```bash
keytool -genkeypair -v -keystore sicnorp-release.jks -alias sicnorp \
  -keyalg RSA -keysize 2048 -validity 10950 \
  -dname "CN=Sicnorp, O=RVMXL, C=RU"
base64 -w0 sicnorp-release.jks   # значение для ANDROID_KEYSTORE_BASE64
```

## Поддержка

Если проект оказался полезным, можно поддержать автора:

* **USDT (TRC-20):** `TCq2uVAyJXj8nhA9vZuE1PPMCVq7zVKUo6`
* **TON / USDT (TON):** `UQCgJWZwDLIZ9DTHslrPIFtrx1grTxR1I9Hm1hlnnlVtkTnG`
* **Solana (SOL / USDT):** `CGEmjACKaVNMVkSmurbz9eNT2jD7eHyuA8qdwLogN5Zz`
* **Monero (XMR):** `47bFVBzXMreKg4TFyFWrS6DPGG762dDnb23a2brw7pXxAHztfBBh1EKjTbCNDmUe4i6TsiLjBVB46b9NYZhJ4hL8QhP5oRy`
* **Bitcoin (BTC):** `bc1qax6cc08q5p0l944de4kapnangzw69nuzd9f53e`
* **Ethereum (ETH):** `0x72f0d50a7b88cc10D48015135215A2b1BD81AD0E`
