#!/usr/bin/env python3
"""Готовит android-скаффолд (сгенерированный `flutter create .`) к сборке Sicnorp.

`flutter create` кладёт пустой манифест без сетевых и микрофонных прав,
а WebRTC и Supabase без них в release-сборке не работают. Плюс шаблон
Flutter несёт старые compileSdk/Kotlin, а плагины (flutter_tts) требуют
новее. Скрипт:

1. добавляет в android/app/src/main/AndroidManifest.xml права
   INTERNET / RECORD_AUDIO / MODIFY_AUDIO_SETTINGS (+ Bluetooth-гарнитуры);
2. вешает на MainActivity intent-filter для deep link
   `sicnorp://invite/<token>` (способ добавления друзей № 3);
3. задаёт android:label="Sicnorp";
4. поднимает compileSdk до 36 и Kotlin-плагин до 2.2.0 (требования
   flutter_tts 4.2.x: kotlin-stdlib 2.2 и compileSdk 36);
5. подключает release-подпись, если рядом появился android/key.properties
   (в CI файл восстанавливается из секретов ANDROID_KEYSTORE_*):
   без него release-APK подписывается debug-ключом, как в шаблоне;
6. ставит фирменную иконку приложения: готовые mipmap-наборы из
   tool/app_icon/res (legacy + adaptive для Android 8+) копируются
   поверх дефолтного флаттеровского лаунчера;
7. если рядом есть ios/Runner/Info.plist (ios/ не коммитится и в CI не
   генерируется) — добавляет NSMicrophoneUsageDescription и URL-схему.

Скрипт идемпотентен: повторный запуск ничего не ломает.
"""

from __future__ import annotations

import re
import shutil
import sys
from pathlib import Path

ANDROID_PERMISSIONS = (
    "android.permission.INTERNET",
    "android.permission.RECORD_AUDIO",
    "android.permission.MODIFY_AUDIO_SETTINGS",
    "android.permission.BLUETOOTH_CONNECT",
    # Автоподстановка номера телефона при регистрации (аккаунт создаётся
    # по номеру). READ_PHONE_STATE опасное право — запрашивается в рантайме;
    # если не дано/не читается — номер вводится вручную.
    "android.permission.READ_PHONE_STATE",
    "android.permission.READ_PHONE_NUMBERS",
)

COMPILE_SDK = 36
MIN_SDK = 24
KOTLIN_VERSION = "2.2.0"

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


def patch_gradle(root: Path) -> None:
    """compileSdk 36, minSdk 24, Kotlin 2.2.0 — требования flutter_tts 4.2.x.

    Kotlin 1.8 из шаблона не читает metadata 2.2.0 (kotlin-stdlib из
    flutter_tts), compileSdk 35 меньше требуемого плагином 36, а
    minSdk 21 — ниже требуемых плагином 24.
    """
    # 1) compileSdk/minSdk в android/app/build.gradle(.kts).
    for name in ("build.gradle", "build.gradle.kts"):
        app_gradle = root / "android" / "app" / name
        if not app_gradle.exists():
            continue
        text = app_gradle.read_text(encoding="utf-8")
        new_text, n = re.subn(
            r"compileSdk\s*=\s*(flutter\.compileSdkVersion|\d+)",
            f"compileSdk = {COMPILE_SDK}",
            text,
        )
        if n and new_text != text:
            app_gradle.write_text(new_text, encoding="utf-8")
            print(f"compileSdk -> {COMPILE_SDK} в {app_gradle}")
        else:
            print(f"{app_gradle}: compileSdk уже настроен")

        text = app_gradle.read_text(encoding="utf-8")
        new_text, n = re.subn(
            r"minSdk\s*=\s*(flutter\.minSdkVersion|\d+)",
            f"minSdk = {MIN_SDK}",
            text,
        )
        if n and new_text != text:
            app_gradle.write_text(new_text, encoding="utf-8")
            print(f"minSdk -> {MIN_SDK} в {app_gradle}")
        else:
            print(f"{app_gradle}: minSdk уже настроен")
        break
    else:
        sys.exit("android/app/build.gradle не найден")

    # 2) Kotlin-плагин в android/settings.gradle(.kts).
    for name in ("settings.gradle", "settings.gradle.kts"):
        settings = root / "android" / name
        if not settings.exists():
            continue
        text = settings.read_text(encoding="utf-8")
        new_text, n = re.subn(
            r'(org\.jetbrains\.kotlin\.android"\s+version\s+")([^"]+)(")',
            rf"\g<1>{KOTLIN_VERSION}\g<3>",
            text,
        )
        if n and new_text != text:
            settings.write_text(new_text, encoding="utf-8")
            print(f"kotlin.android -> {KOTLIN_VERSION} в {settings}")
        else:
            print(f"{settings}: версия Kotlin уже настроена")
        break

    # 3) Подавляем предупреждение AGP о compileSdk выше максимума AGP.
    props = root / "android" / "gradle.properties"
    if props.exists():
        text = props.read_text(encoding="utf-8")
        if "android.suppressUnsupportedCompileSdk" not in text:
            props.write_text(
                text.rstrip("\n")
                + f"\nandroid.suppressUnsupportedCompileSdk={COMPILE_SDK}\n",
                encoding="utf-8",
            )
            print("android.suppressUnsupportedCompileSdk добавлен")

    # 4) Release-подпись из android/key.properties (восстанавливается в CI
    #    из секретов ANDROID_KEYSTORE_*). Без ключа release-сборка
    #    подписывается debug-ключом, как в шаблоне Flutter.
    _patch_signing(root)


SIGNING_PROPS_KTS = """\
val sicnorpKeystoreProperties = java.util.Properties()
val sicnorpKeystoreFile = rootProject.file("key.properties")
if (sicnorpKeystoreFile.exists()) {
    sicnorpKeystoreFile.inputStream().use { sicnorpKeystoreProperties.load(it) }
}

"""

SIGNING_PROPS_GROOVY = """\
def sicnorpKeystoreProperties = new Properties()
def sicnorpKeystoreFile = rootProject.file("key.properties")
if (sicnorpKeystoreFile.exists()) {
    sicnorpKeystoreFile.withInputStream { sicnorpKeystoreProperties.load(it) }
}

"""

SIGNING_CONFIG_KTS = """\
    signingConfigs {
        create("sicnorpRelease") {
            if (sicnorpKeystoreFile.exists()) {
                storeFile = file(sicnorpKeystoreProperties.getProperty("storeFile"))
                storePassword = sicnorpKeystoreProperties.getProperty("storePassword")
                keyAlias = sicnorpKeystoreProperties.getProperty("keyAlias")
                keyPassword = sicnorpKeystoreProperties.getProperty("keyPassword")
            }
        }
    }
"""

SIGNING_CONFIG_GROOVY = """\
    signingConfigs {
        sicnorpRelease {
            if (sicnorpKeystoreFile.exists()) {
                storeFile file(sicnorpKeystoreProperties.getProperty("storeFile"))
                storePassword sicnorpKeystoreProperties.getProperty("storePassword")
                keyAlias sicnorpKeystoreProperties.getProperty("keyAlias")
                keyPassword sicnorpKeystoreProperties.getProperty("keyPassword")
            }
        }
    }
"""


def _patch_signing(root: Path) -> None:
    """Подключает release-подпись в android/app/build.gradle(.kts).

    ВАЖНО: замена строки signingConfig обязана сработать — тихий no-op
    дал бы debug-подпись релиза (так уже случилось в v0.2.0: шаблон
    Flutter 3.27.4 пишет `signingConfig = signingConfigs.debug`, а не
    `signingConfig signingConfigs.debug`). Поэтому во всех критичных
    местах — sys.exit при отсутствии совпадения.
    """
    for name in ("build.gradle", "build.gradle.kts"):
        app_gradle = root / "android" / "app" / name
        if not app_gradle.exists():
            continue
        is_kts = name.endswith(".kts")
        text = app_gradle.read_text(encoding="utf-8")

        if "sicnorpRelease" in text:
            print(f"{app_gradle}: release-подпись уже настроена")
            return

        # 1) Свойства кейстора — перед android { ... }.
        props = SIGNING_PROPS_KTS if is_kts else SIGNING_PROPS_GROOVY
        if "android {" not in text:
            sys.exit(f"Не найден блок android {{ в {app_gradle}")
        text = text.replace("android {", props + "android {", 1)

        # 2) Блок signingConfigs — сразу после строки ndkVersion
        #    (kts: ndkVersion = flutter.ndkVersion; старый groovy:
        #    ndkVersion flutter.ndkVersion).
        sign_cfg = SIGNING_CONFIG_KTS if is_kts else SIGNING_CONFIG_GROOVY
        text, n = re.subn(
            r"(ndkVersion[=\s]+flutter\.ndkVersion[^\n]*\n)",
            r"\1\n" + sign_cfg,
            text,
            count=1,
        )
        if n == 0:
            sys.exit(f"Не найден ndkVersion в {app_gradle}")

        # 3) release-сборка подписывается нашим ключом, если он есть,
        #    иначе остаётся debug-подпись шаблона. Варианты шаблонов:
        #    kts/новый groovy: signingConfig = signingConfigs.debug
        #    kts:              signingConfig = signingConfigs.getByName("debug")
        #    старый groovy:    signingConfig signingConfigs.debug
        if is_kts:
            replacement = (
                "signingConfig = if (sicnorpKeystoreFile.exists()) { "
                'signingConfigs.getByName("sicnorpRelease") } else { '
                'signingConfigs.getByName("debug") }'
            )
        else:
            replacement = (
                "signingConfig sicnorpKeystoreFile.exists() "
                "? signingConfigs.sicnorpRelease : signingConfigs.debug"
            )
        pattern = (
            r"signingConfig\s*=\s*signingConfigs\.getByName\(\s*[\"']debug[\"']\s*\)"
            r"|signingConfig\s*=\s*signingConfigs\.debug"
            r"|signingConfig\s+signingConfigs\.debug"
        )
        text, n = re.subn(pattern, replacement, text, count=1)
        if n == 0:
            sys.exit(
                f"Не удалось заменить debug signingConfig в {app_gradle} — "
                "проверьте шаблон Flutter"
            )

        app_gradle.write_text(text, encoding="utf-8")
        print(f"release-подпись подключена в {app_gradle}")
        return

    sys.exit("android/app/build.gradle(.kts) не найден")


def install_icons(root: Path) -> None:
    """Копирует фирменные mipmap-наборы поверх шаблона flutter create.

    Источник — tool/app_icon/res: legacy ic_launcher(_round).png для всех
    плотностей + adaptive-иконка (mipmap-anydpi-v26, фон @color/
    ic_launcher_background, передний план ic_launcher_foreground).
    """
    src = root / "tool" / "app_icon" / "res"
    dst = root / "android" / "app" / "src" / "main" / "res"
    if not (src / "mipmap-xxxhdpi" / "ic_launcher.png").exists():
        sys.exit(f"иконки не найдены: {src}")
    shutil.copytree(src, dst, dirs_exist_ok=True)
    print(f"иконки установлены: {src} -> {dst}")


# MainActivity с платформенным каналом sicnorp/sim: возвращает номер
# с симки для автоподстановки при регистрации (Telegram-подход).
# Право READ_PHONE_STATE запрашивается из Dart (permission_handler);
# если номер не прочитался — экран регистрации работает в ручном режиме.
MAIN_ACTIVITY_KT = """\
package dev.rvmxl.sicnorp

import android.content.Context
import android.telephony.TelephonyManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "sicnorp/sim")
            .setMethodCallHandler { call, result ->
                if (call.method == "line1Number") {
                    try {
                        val tm = getSystemService(Context.TELEPHONY_SERVICE)
                            as TelephonyManager
                        val number = try {
                            tm.line1Number
                        } catch (e: SecurityException) {
                            null
                        }
                        result.success(number?.takeIf { it.isNotBlank() })
                    } catch (e: Exception) {
                        result.success(null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
"""


def install_main_activity(root: Path) -> None:
    """Пишет MainActivity.kt с каналом sicnorp/sim (идемпотентно)."""
    dst = root / "android" / "app" / "src" / "main" / "kotlin" / "dev" / "rvmxl" / "sicnorp" / "MainActivity.kt"
    if not dst.parent.exists():
        sys.exit(f"нет каталога MainActivity: {dst.parent}")
    dst.write_text(MAIN_ACTIVITY_KT, encoding="utf-8")
    print(f"MainActivity.kt с каналом sicnorp/sim записан: {dst}")


def main() -> None:
    root = Path(__file__).resolve().parent.parent

    manifest = root / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
    if manifest.exists():
        patch_android_manifest(manifest)
    else:
        print("android/ не найден — сначала выполните: flutter create . --platforms android")
        sys.exit(1)

    patch_gradle(root)
    install_icons(root)
    install_main_activity(root)

    info_plist = root / "ios" / "Runner" / "Info.plist"
    if info_plist.exists():
        patch_ios_info_plist(info_plist)


if __name__ == "__main__":
    main()
