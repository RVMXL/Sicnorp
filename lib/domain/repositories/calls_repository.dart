import '../entities/call_flow.dart';
import '../entities/mock_friend.dart';

/// Сервис звонков.
///
/// В офлайн-демо его реализует [MockCallService]: симулятор входящего
/// вызова (рингтон + вибрация + голос мок-актёра). Форкнувшие подменяют
/// его на реальный WebRTC-сервис, не трогая UI и BLoC.
abstract interface class CallsRepository {
  /// Состояния звонка для CallBloc.
  Stream<CallFlow> get flow;

  /// Текущее состояние.
  CallFlow get current;

  /// Запустить симуляцию входящего звонка от мок-контакта.
  Future<void> simulateIncomingCall(MockFriend from);

  /// Ответить на входящий.
  Future<void> accept();

  /// Отклонить входящий.
  Future<void> decline();

  /// Завершить активный разговор.
  Future<void> hangUp();

  /// Вернуться в idle после экрана завершения.
  Future<void> reset();

  /// Пауза/возобновление рингтона (экран демонстрации эффекта поверх
  /// входящего звонка).
  Future<void> setRingtonePaused(bool paused);

  /// Освободить ресурсы (игроки, таймеры).
  Future<void> dispose();
}
