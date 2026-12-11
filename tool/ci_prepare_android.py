#!/usr/bin/env python3
"""Готовит android-скаффолд (сгенерированный `flutter create .`) к сборке Sicnorp.

`flutter create` кладёт пустой манифест без сетевых и микрофонных прав,
а WebRTC и Supabase без них в release-сборке не работают. Скрипт:

1. добавляет в android/app/src/main/AndroidManifest.xml права
   INTERNET / RECORD_AUDIO / MODIFY_AUDIO_SETTINGS (+ Bluetooth-гарнитуры);
2. вешает на MainActivity intent-filter для deep link
   `sicnorp://invite/<token>` (способ добавления друзей № 3);
3. задаёт android:label="Sicnorp";
4. если рядом есть ios/Runner/Info.plist (ios/ не коммитится и в CI не
   генерируется) — добавляет NSMicrophoneUsageDescription и URL-схему.

Скрипт идемпотентен: повторный запуск ничего не ломает.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ANDROID_PERMISSIONS = (
    "android.permission.INTERNET",
    "android.permission.RECORD_AUDIO",
    "android.permission.MODIFY_AUDIO_SETTINGS",
    "android.permission.BLUETOOTH_CONNECT",
)

INTENT_FILTER = """\
            <intent-filter>
                <action android:name="android.intent.action.VIEW" />
                <category android:name="android.intent.category.DEFAULT" />
                <category android:name="android.intent.category.BROWSABLE" />
                <data android:scheme="sicnorp" android:host="invite" />
            </intent-filter>""".rstrip("\n")

IOS_URL_TYPES = """\
\t<key>CFBundleURLTypes</key>
\t<array>
\t\t<dict>
\t\t\t<key>CFBundleURLName</key>
\t\t\t<string>app.rvmxl.sicnorp</string>
\t\t\t<key>CFBundleURLSchemes</key>
\t\t\t<array>
\t\t\t\t<string>sicnorp</string>
\t\t\t</array>
\t\t</dict>
\t</array>
"""


def patch_android_manifest(path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    changed = False

    # 1. Права: вставляем перед <application ...>.
    for permission in ANDROID_PERMISSIONS:
        if permission not in text:
            text = text.replace(
                "<application",
                f'    <uses-permission android:name="{permission}" />\n    <application',
                1,
            )
            changed = True

    # 2. Deep link: intent-filter внутрь единственного <activity>.
    if 'android:scheme="sicnorp"' not in text:
        if text.count("</activity>") != 1:
            sys.exit(
                f"Ожидался один </activity> в {path}, "
                f"найдено {text.count('</activity>')}"
            )
        text = re.sub(
            r"\n\s*</activity>",
            "\n" + INTENT_FILTER + "\n        </activity>",
            text,
            count=1,
        )
        changed = True

    # 3. Подпись приложения.
    new_text, n = re.subn(r'android:label="[^"]*"', 'android:label="Sicnorp"', text, count=1)
    if n and new_text != text:
        text = new_text
        changed = True

    if changed:
        path.write_text(text, encoding="utf-8")
        print(f"пропатчен {path}")
    else:
        print(f"{path} уже настроен")


def patch_ios_info_plist(path: Path) -> None:
    text = path.read_text(encoding="utf-8")
    changed = False

    if "NSMicrophoneUsageDescription" not in text:
        usage = (
            "\t<key>NSMicrophoneUsageDescription</key>\n"
            "\t<string>Sicnorp нужен микрофон для звонков и сценариев «Сыклонить».</string>\n"
        )
        text = text.replace("<dict>\n", "<dict>\n" + usage, 1)
        changed = True

    if "CFBundleURLTypes" not in text:
        text = text.replace("<dict>\n", "<dict>\n" + IOS_URL_TYPES + "\n", 1)
        changed = True

    if changed:
        path.write_text(text, encoding="utf-8")
        print(f"пропатчен {path}")
    else:
        print(f"{path} уже настроен")


def main() -> None:
    root = Path(__file__).resolve().parent.parent

    manifest = root / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
    if manifest.exists():
        patch_android_manifest(manifest)
    else:
        print("android/ не найден — сначала выполните: flutter create . --platforms android")
        sys.exit(1)

    info_plist = root / "ios" / "Runner" / "Info.plist"
    if info_plist.exists():
        patch_ios_info_plist(info_plist)


if __name__ == "__main__":
    main()
