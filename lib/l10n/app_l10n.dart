import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/entities/chaos_button.dart';
import '../domain/entities/mock_friend.dart';
import '../domain/entities/sicnorp_scenario.dart';

/// Локали приложения.
enum AppLocale { ru, en }

/// Локализация Sicnorp.
///
/// Правило проекта: строгая языковая сегрегация. В русской версии
/// интерфейса — только названия из левой колонки глоссария («Сыклонить»,
/// «Оротить», «Хах»...), в английской — только из правой (Sicnorp, Orote,
/// Hah...). Никакой транслитерации.
class SicnorpL10n {
  SicnorpL10n._(this.locale);

  final AppLocale locale;

  bool get isRu => locale == AppLocale.ru;

  static final SicnorpL10n ru = SicnorpL10n._(AppLocale.ru);
  static final SicnorpL10n en = SicnorpL10n._(AppLocale.en);

  /// Эффективная локаль: ручной выбор cubit-а, иначе — системная.
  static SicnorpL10n of(BuildContext context) {
    final chosen = context.watch<LocaleCubit>().state;
    if (chosen != null) return chosen == AppLocale.ru ? ru : en;
    final system = WidgetsBinding.instance.platformDispatcher.locale;
    return system.languageCode == 'ru' ? ru : en;
  }

  // ------------------------------------------------------------ общие

  String get appTagline =>
      isRu ? 'Симулятор абсурдных звонков' : 'The absurd call simulator';

  String get demoBadge => isRu ? 'ОФЛАЙН-ДЕМО' : 'OFFLINE DEMO';

  String get demoBanner => isRu
      ? 'Автономный режим: бэкенд не нужен, все контакты — мок-актёры.'
      : 'Standalone mode: no backend needed, all contacts are mock actors.';

  String get friendsTitle => isRu ? 'Друзья' : 'Friends';

  String get languageTooltip => isRu ? 'Язык / Language' : 'Language / Язык';

  String get systemLocaleOption =>
      isRu ? 'Как в системе' : 'Match the system';

  String get statusOnline => isRu ? 'на связи' : 'available';

  String get demoContactNote => isRu
      ? 'Мок-контакт: нажми — и он «позвонит» тебе'
      : 'Mock contact: tap and it will “call” you';

  // ------------------------------------------------------------ друзья

  String friendName(MockFriendId id) => switch (id) {
        MockFriendId.mom => isRu ? 'Мама' : 'Mom',
        MockFriendId.boss => isRu ? 'Начальник' : 'Boss',
        MockFriendId.ex => isRu ? 'Бывшая' : 'Ex',
        MockFriendId.draftOffice => isRu ? 'Военкомат' : 'Draft Office',
        MockFriendId.debtor => isRu ? 'Друг-должник' : 'Debtor Friend',
        MockFriendId.unknown => isRu ? 'Неизвестный номер' : 'Unknown Number',
      };

  String friendBio(MockFriendId id) => switch (id) {
        MockFriendId.mom => isRu
            ? 'Звонит по любому поводу и без него. Теперь можно не брать — есть кнопки.'
            : 'Calls for any reason and no reason at all. Now you can simply not pick up.',
        MockFriendId.boss => isRu
            ? '«Есть минутка?» — конечно есть, правда не сегодня.'
            : '“Got a minute?” — sure I do, just not today.',
        MockFriendId.ex => isRu
            ? 'Пишет «нам надо поговорить» в 2:47 ночи.'
            : 'Texts “we need to talk” at 2:47 AM.',
        MockFriendId.draftOffice => isRu
            ? 'Единственный, кто звонит чаще мамы.'
            : 'The only one who calls more often than Mom.',
        MockFriendId.debtor => isRu
            ? 'Должен 300 рублей с 2019-го. Голосом напоминает о себе чаще, чем деньгами.'
            : 'Owes you 300 rubles since 2019. Reminds you of himself by voice, never by money.',
        MockFriendId.unknown => isRu
            ? 'Молчит в трубку первые 5 секунд. Потом спрашивает, откуда у вас его номер.'
            : 'Stays silent for the first 5 seconds. Then asks how you got this number.',
      };

  String get friendCardCallMe => isRu ? 'Позвони мне' : 'Call Me Now';

  // ------------------------------------------------------------ звонок

  String get incomingCallLabel => isRu ? 'Входящий вызов' : 'Incoming call';

  String get accept => isRu ? 'Ответить' : 'Accept';

  String get decline => isRu ? 'Отклонить' : 'Decline';

  String get chaosHint => isRu
      ? 'Долгое нажатие — подсказка, что делает кнопка'
      : 'Long press for a hint on what a button does';

  String get activeLabel => isRu ? 'Разговор' : 'In call';

  String get calleeSpeaking =>
      isRu ? 'Собеседник говорит' : 'The other side is talking';

  String get endCall => isRu ? 'Завершить' : 'End';

  String get callEndedTitle => isRu ? 'Разговор окончен' : 'Call ended';

  String get backToFriends => isRu ? 'К списку друзей' : 'Back to friends';

  String get callWasAccepted => isRu
      ? 'Это демо: на линии — голос мок-актёра'
      : 'This is a demo: the voice on the line is a mock actor';

  // ------------------------------------------------------ симулятор эффекта

  String get demoModeTitle => isRu ? 'Симулятор эффекта' : 'Effect simulator';

  String get demoModeBadge => isRu ? 'ДЕМО-РЕЖИМ' : 'DEMO MODE';

  String get hudTitle =>
      isRu ? 'Что слышит собеседник' : 'What the caller hears';

  String get hudIdle => isRu
      ? 'Нажми «Показать эффект» — услышишь, что происходит в линии.'
      : 'Press “Show the effect” to hear what happens on the line.';

  String get playDemo => isRu ? 'Показать эффект' : 'Show the effect';

  String get replayDemo => isRu ? 'Повторить' : 'Replay';

  String get stop => isRu ? 'Стоп' : 'Stop';

  String get sicnorpSpinning =>
      isRu ? 'Рулетка крутится…' : 'The wheel is spinning…';

  String sicnorpScenarioName(SicnorpScenario scenario) => switch (scenario) {
        SicnorpScenario.ghost =>
          isRu ? 'Бесконечный гудок' : 'Endless ringback',
        SicnorpScenario.schrodinger => isRu ? 'Шрёдингер' : 'Schrodinger',
        SicnorpScenario.voicemail =>
          isRu ? 'Кринж-автоответчик' : 'Cringe voicemail',
        SicnorpScenario.excuse =>
          isRu ? 'Алиби в один клик' : 'One-click alibi',
        SicnorpScenario.roulette =>
          isRu ? 'Социальная рулетка' : 'Social roulette',
      };

  String sicnorpScenarioOutcome(SicnorpScenario scenario) => switch (scenario) {
        SicnorpScenario.ghost => isRu
            ? 'Гудки навсегда. Собеседник ещё ничего не понял.'
            : 'Ringback forever. The caller has no idea yet.',
        SicnorpScenario.schrodinger => isRu
            ? 'Бульканье и помехи, через 3 секунды — фейковая ошибка связи.'
            : 'Gurgles and static, then a fake “connection error” in 3 seconds.',
        SicnorpScenario.voicemail => isRu
            ? 'Голосовой секретарь принял звонок и вежливо повесил трубку.'
            : 'A voice secretary took the call and politely hung up.',
        SicnorpScenario.excuse => isRu
            ? 'Вызов отклонён, абсурдная отмазка доставлена звонящему.'
            : 'Call declined, an absurd excuse was delivered to the caller.',
        SicnorpScenario.roulette => isRu
            ? 'Звонок переброшен случайному юзеру #4812. Приятного знакомства.'
            : 'The call was rerouted to random user #4812. Enjoy the meeting.',
      };

  // ------------------------------------------------------ тест микрофона

  String get micTestTitle => isRu ? 'Живой тест микрофона' : 'Mic Live Test';

  String get micTestHint => isRu
      ? 'Скажи фразу — услышишь, как она искажается этой кнопкой.'
      : 'Say a phrase and hear how this button distorts it.';

  String get micRecord => isRu ? 'Записать 3 секунды' : 'Record 3 seconds';

  String micCountdown(int seconds) =>
      isRu ? 'Запись через $seconds…' : 'Recording in $seconds…';

  String get micRecording =>
      isRu ? 'Говори! Идёт запись…' : 'Speak! Recording…';

  String get micProcessing =>
      isRu ? 'Обрабатываю голос…' : 'Processing your voice…';

  String get micListen =>
      isRu ? 'Послушать результат' : 'Listen to the result';

  String get micPermission => isRu
      ? 'Для теста нужен доступ к микрофону — разреши его в настройках.'
      : 'The test needs microphone access — allow it in settings.';

  String micRoulettePicked(String name) => isRu
      ? 'Рулетка Sicnorp выбрала эффект: $name'
      : 'The Sicnorp roulette picked: $name';

  // ------------------------------------------------------------ Stalioze

  String get staliozeFieldHint =>
      isRu ? 'Что зачитать роботу?' : 'What should the robot read?';

  String get staliozeRead =>
      isRu ? 'Зачитать голосом робота' : 'Read with the robot voice';

  String get staliozeMicNote => isRu
      ? 'Микрофон отключён: у Сталиозить говорит только то, что напечатано.'
      : 'Mic is off: with Stalioze only typed text speaks.';

  // ------------------------------------------------------------ глоссарий

  /// Название кнопки (строго по глоссарию: RU-версия — только русские
  /// названия, EN-версия — только утверждённые латинские).
  String chaosName(ChaosAction action) => switch (action) {
        ChaosAction.sicnorp => isRu ? 'Сыклонить' : 'Sicnorp',
        ChaosAction.orote => isRu ? 'Оротить' : 'Orote',
        ChaosAction.hah => isRu ? 'Хах' : 'Hah',
        ChaosAction.lazor => isRu ? 'Лазорить' : 'Lazor',
        ChaosAction.zanter => isRu ? 'Зантерить' : 'Zanter',
        ChaosAction.stob => isRu ? 'Стоббить' : 'Stob',
        ChaosAction.mandrech => isRu ? 'Мандречить' : 'Mandrech',
        ChaosAction.loglop => isRu ? 'Логлоп' : 'Loglop',
        ChaosAction.nobuse => isRu ? 'Нобусить' : 'Nobuse',
        ChaosAction.daridel => isRu ? 'Дариделить' : 'Daridel',
        ChaosAction.stalioze => isRu ? 'Сталиозить' : 'Stalioze',
        ChaosAction.ragger => isRu ? 'Раггрить' : 'Ragger',
        ChaosAction.shirito => isRu ? 'Ширито' : 'Shirito',
        ChaosAction.tomrin => isRu ? 'Томрин' : 'Tomrin',
        ChaosAction.kalala => isRu ? 'Калала' : 'Kalala',
        ChaosAction.borik => isRu ? 'Борик' : 'Borik',
        ChaosAction.pord => isRu ? 'Порить' : 'Pord',
      };

  /// Короткое описание эффекта (подсказка при долгом нажатии).
  String chaosEffectTitle(ChaosAction action) => switch (action) {
        ChaosAction.sicnorp =>
          isRu ? 'Рулетка из 5 отмазок' : 'The 5-excuse roulette',
        ChaosAction.orote => isRu ? 'Эхо-петля 1.5 с' : '1.5 s echo loop',
        ChaosAction.hah => isRu ? 'Ситком-режим' : 'Sitcom mode',
        ChaosAction.lazor => isRu ? 'Фейк-локация' : 'Fake location',
        ChaosAction.zanter => isRu ? 'Пранк-мост' : 'Prank bridge',
        ChaosAction.stob => isRu ? 'Матрица-лаг' : 'Matrix lag',
        ChaosAction.mandrech => isRu ? 'Питч-шифтер' : 'Pitch shifter',
        ChaosAction.loglop => isRu ? 'Ускорение 1.5x' : '1.5x speed-up',
        ChaosAction.nobuse => isRu ? 'Режим «Под водой»' : 'Underwater mode',
        ChaosAction.daridel => isRu ? 'Цензура-бипер' : 'Censor beeper',
        ChaosAction.stalioze =>
          isRu ? 'Авто-суфлёр (TTS)' : 'Auto teleprompter (TTS)',
        ChaosAction.ragger => isRu ? 'Рация' : 'Walkie-talkie',
        ChaosAction.shirito => isRu ? 'Шепот-усилитель' : 'Whisper amplifier',
        ChaosAction.tomrin => isRu ? 'Музыкальная пауза' : 'Music on hold',
        ChaosAction.kalala => isRu ? 'Реверс-речь' : 'Reverse speech',
        ChaosAction.borik => isRu ? 'Рандом-переводчик' : 'Random translator',
        ChaosAction.pord => isRu ? 'Спидран-звонок' : 'Speedrun call',
      };

  /// Развернутое описание происходящего для HUD симулятора.
  String chaosDescription(ChaosAction action) => switch (action) {
        ChaosAction.sicnorp => isRu
            ? 'Сыклонить крутит рулетку из 5 отмазок: бесконечный гудок, '
                'булькающие помехи, кринж-автоответчик, смешное алиби или '
                'переброс звонка на случайного онлайн-незнакомца.'
            : 'Sicnorp spins a roulette of 5 excuses: endless ringback, '
                'gurgling static, a cringe voicemail, a funny alibi, or '
                'rerouting the call to a random online stranger.',
        ChaosAction.orote => isRu
            ? 'Звонок принимается, ваш микрофон глушится, а голос звонящего '
                'возвращается ему обратно с задержкой в 1.5 секунды.'
            : 'The call is accepted, your mic is muted, and the caller’s own '
                'voice is played back to them with a 1.5 second delay.',
        ChaosAction.hah => isRu
            ? 'Обычный разговор, но в линию периодически вбрасывается '
                'закадровый смех, аплодисменты или сверчки.'
            : 'A normal conversation, except the line gets periodic doses of '
                'canned laughter, applause or crickets.',
        ChaosAction.lazor => isRu
            ? 'Поверх вашего голоса накладывается реалистичный шум '
                '«локации»: перфоратор, аэропорт, сирена или кричащие чайки.'
            : 'A realistic “location” noise is layered over your voice: a '
                'drill, an airport, a siren or screaming seagulls.',
        ChaosAction.zanter => isRu
            ? 'Приложение в фоне звонит второму случайному другу из списка '
                'и соединяет двух друзей в одной комнате, оставляя вас '
                'беззвучным слушателем.'
            : 'The app secretly calls a second random friend from your list '
                'and bridges the two of them, leaving you a silent listener.',
        ChaosAction.stob => isRu
            ? 'Звук нарезается на микро-фрагменты по 0.3 секунды и '
                'зацикливается — имитация жесткого зависания сети.'
            : 'The audio is chopped into 0.3 second micro-fragments and '
                'looped — a hard network freeze, simulated.',
        ChaosAction.mandrech => isRu
            ? 'Высота вашего голоса меняется в реальном времени: '
                'бас демона или писк бурундука.'
            : 'Your voice pitch shifts in real time: a demon’s bass or a '
                'chipmunk’s squeak.',
        ChaosAction.loglop => isRu
            ? 'Воспроизведение входящего и исходящего аудио с ускорением '
                '1.5x — эффект «беличьего» быстрого разговора.'
            : 'Both sides of the audio play at 1.5x speed — the “squirrel” '
                'fast-forward conversation effect.',
        ChaosAction.nobuse => isRu
            ? 'Жесткий Low-Pass фильтр на вашем микрофоне: кажется, что вы '
                'говорите из-под толстого слоя воды или из закрытого сейфа.'
            : 'A hard low-pass filter on your mic: you sound like you are '
                'talking under a thick layer of water or from a locked safe.',
        ChaosAction.daridel => isRu
            ? 'Каждые 3–5 секунд случайные слова в вашей речи перекрываются '
                'громким телевизионным «пиком», даже если вы говорите о погоде.'
            : 'Every 3–5 seconds random words in your speech get covered by '
                'a loud TV censor beep, even if you talk about the weather.',
        ChaosAction.stalioze => isRu
            ? 'Ваш микрофон отключается, а на экране появляется поле ввода: '
                'всё, что вы печатаете, зачитывает безэмоциональный робот.'
            : 'Your mic switches off and a text field appears: everything '
                'you type is read aloud by a deadpan robot voice.',
        ChaosAction.ragger => isRu
            ? 'Разговор идет строго по очереди (полудуплекс), а в конце '
                'каждой фразы в линию добавляется радио-шипение «пшш-приём».'
            : 'The conversation goes strictly in turns (half-duplex), and '
                'every phrase ends with radio static: “pshh — over”.',
        ChaosAction.shirito => isRu
            ? 'Жесткая компрессия звука: даже если вы молчите или дышите, '
                'собеседник слышит это на максимальной громкости, а обычный '
                'голос превращается в перегруженный бас.'
            : 'Hard audio compression: even silence and breathing reach the '
                'other side at maximum volume, and a normal voice becomes '
                'overloaded bass.',
        ChaosAction.tomrin => isRu
            ? 'Вызов принимается, но вместо голоса собеседник слышит '
                'бесконечную лифтовую музыку и голос автоинформатора: '
                '«Ваш звонок очень важен для нас, вы 48-й в очереди».'
            : 'The call is accepted, but instead of your voice the caller '
                'hears endless elevator music and an auto-informant: “Your '
                'call is very important to us, you are number 48 in line”.',
        ChaosAction.kalala => isRu
            ? 'Приложение записывает фразы по 2 секунды и проигрывает их '
                'собеседнику задом наперёд.'
            : 'The app records 2 second phrases and plays them back to the '
                'caller, reversed.',
        ChaosAction.borik => isRu
            ? 'Ваш голос глушится, а в линию транслируются случайные '
                'эмоциональные фразы на выдуманном языке (симлиш).'
            : 'Your voice is muted and the line gets random emotional '
                'phrases in an invented language (Simlish).',
        ChaosAction.pord => isRu
            ? 'Вызов принимается ровно на 5 секунд с обратным отсчетом '
                'вслух, после чего связь торжественно обрывается фанфарами.'
            : 'The call is accepted for exactly 5 seconds with a spoken '
                'countdown, then the connection is gloriously cut off by a '
                'fanfare.',
      };

  /// Шаги маршрутизации аудио для HUD: появляются по очереди во время
  /// проигрывания демо-клипа.
  List<String> chaosRouting(ChaosAction action) => switch (action) {
        ChaosAction.sicnorp => isRu
            ? const [
                'Микрофон звонящего — слушает гудки',
                'Аудио-маршрут: рулетка отмазок',
                'Исход разговора решает колесо',
              ]
            : const [
                'Caller’s mic — listening to the ringback',
                'Audio route: the excuse roulette',
                'The wheel decides how this ends',
              ],
        ChaosAction.orote => isRu
            ? const [
                'Микрофон заглушен',
                'Включена эхо-петля 1.5 сек',
                'Звонящий слушает сам себя',
              ]
            : const [
                'Mic muted',
                '1.5 s echo loop enabled',
                'The caller is listening to themselves',
              ],
        ChaosAction.hah => isRu
            ? const [
                'Микрофон включен, разговор обычный',
                'В линию вбрасывается закадровый смех',
                'По расписанию: аплодисменты и сверчки',
              ]
            : const [
                'Mic on, normal conversation',
                'Canned laughter is injected into the line',
                'On schedule: applause and crickets',
              ],
        ChaosAction.lazor => isRu
            ? const [
                'Микрофон включен',
                'Поверх голоса — шум «локации»',
                'Сегодня вы на стройке / в аэропорту',
              ]
            : const [
                'Mic on',
                '“Location” noise layered over the voice',
                'Today you are on a construction site / at the airport',
              ],
        ChaosAction.zanter => isRu
            ? const [
                'Ваш микрофон заглушен',
                'Второй друг подключается к линии',
                'Двое друзей соединены, вы — слушатель',
              ]
            : const [
                'Your mic is muted',
                'A second friend joins the line',
                'Two friends bridged, you listen in silence',
              ],
        ChaosAction.stob => isRu
            ? const [
                'Звук нарезан на фрагменты по 0.3 сек',
                'Фрагменты зациклены',
                'Сеть «жёстко зависла»',
              ]
            : const [
                'Audio chopped into 0.3 s fragments',
                'Fragments looped',
                'The network “froze hard”',
              ],
        ChaosAction.mandrech => isRu
            ? const [
                'Микрофон включен',
                'Питч-шифт применяется в реальном времени',
                'Сегодня: бас демона / писк бурундука',
              ]
            : const [
                'Mic on',
                'Pitch shifting applied in real time',
                'Today: demon bass / chipmunk squeak',
              ],
        ChaosAction.loglop => isRu
            ? const [
                'Микрофон включен',
                'Скорость аудио: 1.5x',
                'Беличий разговор включен',
              ]
            : const [
                'Mic on',
                'Audio speed: 1.5x',
                'Squirrel-mode conversation enabled',
              ],
        ChaosAction.nobuse => isRu
            ? const [
                'На микрофон — жесткий Low-Pass',
                'Частоты выше 350 Гц отрезаны',
                'Вы говорите из-под воды',
              ]
            : const [
                'Hard low-pass on the mic',
                'Everything above 350 Hz is cut',
                'You are talking from underwater',
              ],
        ChaosAction.daridel => isRu
            ? const [
                'Микрофон включен',
                'Каждые 3-5 секунд — пиканье цензуры',
                'Даже если вы говорите о погоде',
              ]
            : const [
                'Mic on',
                'A censor beep every 3-5 seconds',
                'Even if you talk about the weather',
              ],
        ChaosAction.stalioze => isRu
            ? const [
                'Микрофон отключен',
                'Экран печатает за вас',
                'Безэмоциональный робот зачитывает текст',
              ]
            : const [
                'Mic switched off',
                'The screen types instead of you',
                'A deadpan robot reads the text aloud',
              ],
        ChaosAction.ragger => isRu
            ? const [
                'Полудуплекс: говорим строго по очереди',
                'После каждой фразы — «пшш… приём»',
                'Ретро-рация на связи',
              ]
            : const [
                'Half-duplex: strictly taking turns',
                'Every phrase ends with “pshh… over”',
                'A retro walkie-talkie is on the line',
              ],
        ChaosAction.shirito => isRu
            ? const [
                'Жесткая компрессия микрофона',
                'Даже дыхание слышно на максимуме',
                'Голос превращён в перегруженный бас',
              ]
            : const [
                'Hard mic compression',
                'Even breathing comes through at max volume',
                'The voice turned into overloaded bass',
              ],
        ChaosAction.tomrin => isRu
            ? const [
                'Вызов принят, разговор в очереди',
                'Лифтовая музыка без остановки',
                'Голос автоинформатора: «Вы 48-й»',
              ]
            : const [
                'Call accepted, conversation queued',
                'Elevator music on repeat',
                'Auto-informant voice: “You are number 48”',
              ],
        ChaosAction.kalala => isRu
            ? const [
                'Фразы пишутся по 2 секунды',
                'Проигрываются задом наперёд',
                'Собеседник в растерянности',
              ]
            : const [
                'Phrases are recorded in 2 s takes',
                'Played back reversed',
                'The caller is confused',
              ],
        ChaosAction.borik => isRu
            ? const [
                'Ваш голос заглушен',
                'В линию — эмоциональный симлиш',
                'Переводчик: никто',
              ]
            : const [
                'Your voice is muted',
                'The line gets emotional Simlish',
                'Translator: none',
              ],
        ChaosAction.pord => isRu
            ? const [
                'Разговор принят ровно на 5 секунд',
                'Обратный отсчет вслух: «пять…»',
                'Связь обрывается фанфарами',
              ]
            : const [
                'The call is accepted for exactly 5 seconds',
                'Spoken countdown: “five…”',
                'The connection ends with a fanfare',
              ],
      };
}

/// Cubit ручного выбора языка. `null` — следовать системной локали.
class LocaleCubit extends Cubit<AppLocale?> {
  LocaleCubit(this._prefs) : super(null);

  static const _key = 'sicnorp_locale';

  final SharedPreferences _prefs;

  void restore() {
    final saved = _prefs.getString(_key);
    if (saved == AppLocale.ru.name) emit(AppLocale.ru);
    if (saved == AppLocale.en.name) emit(AppLocale.en);
  }

  Future<void> set(AppLocale? locale) async {
    emit(locale);
    if (locale == null) {
      await _prefs.remove(_key);
    } else {
      await _prefs.setString(_key, locale.name);
    }
  }

  Future<void> toggle() =>
      set(ofLanguage(_currentSystem()) == AppLocale.ru
          ? AppLocale.en
          : AppLocale.ru);

  Locale _currentSystem() =>
      WidgetsBinding.instance.platformDispatcher.locale;

  /// Локаль по языку системы: ru* -> русский, остальное — английский.
  static AppLocale ofLanguage(Locale systemLocale) =>
      systemLocale.languageCode == 'ru' ? AppLocale.ru : AppLocale.en;
}
