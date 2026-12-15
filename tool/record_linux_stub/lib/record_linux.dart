import 'package:record_platform_interface/record_platform_interface.dart';

/// Compile-safe Linux stub of the `record` federated plugin.
///
/// Flutter's generated dart_plugin_registrant imports every federated
/// implementation of a plugin on every target platform, so the Linux
/// Dart code is compiled even into Android builds. The upstream
/// `record_linux 0.7.2` does not implement all members of the current
/// `record_platform_interface` (`startStream`, `hasPermission` with the
/// `request` flag), which fails the kernel snapshot with type errors.
///
/// Sicnorp records the microphone on Android/iOS only; the Linux stub
/// never runs there (the registrant calls it solely inside the
/// `Platform.isLinux` branch), so every method intentionally throws via
/// `noSuchMethod`. Building a real Linux recorder is upstream's job.
class RecordLinux extends RecordPlatform {
  static void registerWith() {
    RecordPlatform.instance = RecordLinux();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
