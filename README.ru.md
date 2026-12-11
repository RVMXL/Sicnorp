# Sicnorp

Русский | [English](README.md)

**Sicnorp** — концептуальная юмористическая VoIP-звонилка для iOS и Android в духе звонков Telegram. На экране входящего вызова рядом с обычными «Принять» и «Отклонить» есть центральная кнопка **«Сыклонить» (Sicnorp)**: нажатие запускает рулетку из 5 абсурдных сценариев отмазки — от бесконечного гудка до переброса звонящего на случайного онлайн-незнакомца. Стек: Flutter (Dart) + flutter_webrtc (P2P-аудио) + Supabase (PostgreSQL, Auth, Realtime).

## Документация

| Документ | Описание |
| --- | --- |
| [Основное ТЗ](docs/SPECIFICATION.ru.md) | Техническое задание v1.0: концепция, стек, система друзей, рулетка из 5 сценариев, модель данных, план по спринтам |

## Статус

v0.1.0 реализована строго по спринтам основного ТЗ: архитектура (Clean Architecture + BLoC), SQL-миграции Supabase с RPC `redirect_call_to_random_user`, сигналинг WebRTC, все 5 сценариев «Сыклонить», экраны друзей и вызова с анимацией рулетки и кнопкой «Тест рулетки». Сборку релизного APK выполняет GitHub Actions (артефакт на каждом пуше в `main`, прикладывается к релизам `v*`). Расширение «Полный пульт хаоса» (все 17 кнопок из мема) будет оформлено отдельным дополнением.

## Запуск

1. Создайте проект Supabase и выполните SQL из `supabase/migrations/` по порядку (SQL Editor или `supabase db push`).
2. Сгенерируйте платформенный скаффолд и настройте манифест:

   ```bash
   flutter create . --platforms android --org dev.rvmxl
   python3 tool/ci_prepare_android.py   # права, deep link sicnorp://, подпись приложения
   ```

3. Запустите приложение с ключами проекта:

   ```bash
   flutter run \
     --dart-define=SUPABASE_URL=https://YOUR-PROJECT.supabase.co \
     --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-KEY
   ```

Готовность к «Социальной рулетке» включается тумблером на экране друзей — профиль попадает в пул `roulette_pool`. Для сборки релизного APK: `flutter build apk --release`.

## Поддержка

Если проект оказался полезным, можно поддержать автора:

* **USDT (TRC-20):** `TCq2uVAyJXj8nhA9vZuE1PPMCVq7zVKUo6`
* **TON / USDT (TON):** `UQCgJWZwDLIZ9DTHslrPIFtrx1grTxR1I9Hm1hlnnlVtkTnG`
* **Solana (SOL / USDT):** `CGEmjACKaVNMVkSmurbz9eNT2jD7eHyuA8qdwLogN5Zz`
* **Monero (XMR):** `47bFVBzXMreKg4TFyFWrS6DPGG762dDnb23a2brw7pXxAHztfBBh1EKjTbCNDmUe4i6TsiLjBVB46b9NYZhJ4hL8QhP5oRy`
* **Bitcoin (BTC):** `bc1qax6cc08q5p0l944de4kapnangzw69nuzd9f53e`
* **Ethereum (ETH):** `0x72f0d50a7b88cc10D48015135215A2b1BD81AD0E`
