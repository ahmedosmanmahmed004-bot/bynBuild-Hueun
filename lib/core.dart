import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

final tick = ValueNotifier<int>(0);

const quotes = [
  'ذاكر النهارده عشان تفرح بكرة 🌟',
  'خطوة صغيرة كل يوم بتوصلك للحلم 🚀',
  'التعب مؤقت والنجاح دايم 💪',
  'ابدأ دلوقتي، متستناش الوقت المناسب ⏰',
  'كل ساعة مذاكرة بتقربك من هدفك 🎯',
  'أنت أقوى من الكسل، قوم ذاكر! 🔥',
  'اللي بيتعب النهارده بيرتاح بكرة 😎',
  'ركّز شوية وهتفرق معاك كتير 📖',
];

const homeQuotes = [
  'كُلُّ جهد صغير .. يصنع فرقاً كبيراً',
  'النجاح رحلة مش وجهة .. كمّل',
  'ذاكر بذكاء .. وحقق أهدافك',
  'اليوم تتعب وغداً تفرح',
  'الانضباط أهم من الحماس',
];

const dayNames = ['الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];

const builtinSounds = <List<String>>[
  ['default', 'صوت المنبه الافتراضي'],
  ['raw:calm_tone', 'نغمة هادئة'],
  ['raw:school_bell', 'جرس المدرسة'],
  ['raw:nature', 'صوت الطبيعة'],
  ['raw:motivational', 'موسيقى تحفيزية'],
];

String two(int n) => n.toString().padLeft(2, '0');

String fmtTime(int h, int m) {
  final p = h >= 12 ? 'م' : 'ص';
  var hh = h % 12;
  if (hh == 0) hh = 12;
  return '$hh:${two(m)} $p';
}

String fmtDate(DateTime d) => '${d.day}/${d.month}/${d.year}';
String dayKey(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';
String hm(int m) => m >= 60 ? '${m ~/ 60}س ${two(m % 60)}د' : '$mد';

String fmtDur(Duration d) {
  final tm = (d.inSeconds / 60).ceil();
  final days = tm ~/ 1440;
  final hours = (tm % 1440) ~/ 60;
  final mins = tm % 60;
  final parts = <String>[];
  if (days > 0) parts.add('$days يوم');
  if (hours > 0) parts.add('$hours ساعة');
  if (mins > 0 || parts.isEmpty) parts.add('$mins دقيقة');
  return 'بعد ${parts.join(' و ')}';
}

String soundTitleOf(String key, String? saved) {
  for (final s in builtinSounds) {
    if (s[0] == key) return s[1];
  }
  return (saved == null || saved.isEmpty) ? 'موسيقى من جهازك' : saved;
}

int _h(String s) {
  var h = 5381;
  for (final c in s.codeUnits) {
    h = ((h * 33) + c) & 0x3FFFFFFF;
  }
  return h;
}

// ======================= Models =======================
class Alarm {
  int id;
  String label;
  int hour;
  int minute;
  List<int> days;
  bool enabled;
  int fireAt;
  String sound;
  String soundTitle;

  Alarm({
    required this.id,
    required this.label,
    required this.hour,
    required this.minute,
    this.days = const [],
    this.enabled = true,
    this.fireAt = 0,
    this.sound = 'default',
    this.soundTitle = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'hour': hour,
        'minute': minute,
        'days': days,
        'enabled': enabled,
        'fireAt': fireAt,
        'sound': sound,
        'soundTitle': soundTitle,
      };

  factory Alarm.fromJson(Map<String, dynamic> j) => Alarm(
        id: j['id'] as int,
        label: j['label'] as String,
        hour: j['hour'] as int,
        minute: j['minute'] as int,
        days: List<int>.from(j['days'] as List),
        enabled: j['enabled'] as bool,
        fireAt: (j['fireAt'] as int?) ?? 0,
        sound: (j['sound'] as String?) ?? 'default',
        soundTitle: (j['soundTitle'] as String?) ?? '',
      );
}

DateTime nextFire(Alarm a) {
  final now = DateTime.now();
  DateTime at(DateTime d) => DateTime(d.year, d.month, d.day, a.hour, a.minute);
  for (var i = 0; i < 8; i++) {
    final d = at(now.add(Duration(days: i)));
    if (d.isAfter(now) && (a.days.isEmpty || a.days.contains(d.weekday))) return d;
  }
  return at(now.add(const Duration(days: 1)));
}

// ======================= Store =======================
class Store {
  static late SharedPreferences p;

  static Future<void> init() async {
    p = await SharedPreferences.getInstance();
  }

  static bool get dark => p.getBool('dark') ?? true;
  static bool get useAlarmUsage => p.getBool('usealarm') ?? true;
  static bool get vibrate => p.getBool('vib') ?? true;
  static int get remind => p.getInt('remind') ?? 5;
  static int get dailyGoal => p.getInt('dgoal') ?? 120;
  static int get weeklyGoal => p.getInt('wgoal') ?? 10;

  static int nextId() {
    final n = (p.getInt('nid') ?? 0) + 1;
    p.setInt('nid', n);
    return n;
  }

  static List<Alarm> alarms() {
    final s = p.getString('alarms');
    if (s == null) return [];
    return (jsonDecode(s) as List).map((e) => Alarm.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<void> saveAlarms(List<Alarm> l) =>
      p.setString('alarms', jsonEncode(l.map((e) => e.toJson()).toList()));

  static Map<String, int> _im(String k) {
    final s = p.getString(k);
    if (s == null) return {};
    return (jsonDecode(s) as Map<String, dynamic>).map((a, b) => MapEntry(a, b as int));
  }

  static Map<String, int> stats() => _im('stats');
  static Map<String, int> sess() => _im('sess');

  static Future<void> addMinutes(int m, {bool session = false}) async {
    final k = dayKey(DateTime.now());
    final s = stats();
    s[k] = (s[k] ?? 0) + m;
    await p.setString('stats', jsonEncode(s));
    if (session) {
      final c = sess();
      c[k] = (c[k] ?? 0) + 1;
      await p.setString('sess', jsonEncode(c));
    }
  }

  static List<Map<String, dynamic>> _lm(String k) {
    final s = p.getString(k);
    if (s == null) return [];
    return (jsonDecode(s) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<void> _sl(String k, List<Map<String, dynamic>> l) => p.setString(k, jsonEncode(l));

  static List<Map<String, dynamic>> exams() => _lm('exams');
  static Future<void> saveExams(List<Map<String, dynamic>> l) => _sl('exams', l);
  static List<Map<String, dynamic>> goals() => _lm('goals');
  static Future<void> saveGoals(List<Map<String, dynamic>> l) => _sl('goals', l);
  static List<Map<String, dynamic>> tasks() => _lm('tasks');
  static Future<void> saveTasks(List<Map<String, dynamic>> l) => _sl('tasks', l);
}

// ======================= Native bridge =======================
class Native {
  static const _c = MethodChannel('studypro/native');

  static Future<Map<String, String>?> pickRingtone() async {
    try {
      final r = await _c.invokeMethod('pickRingtone');
      if (r == null) return null;
      return Map<String, String>.from(r as Map);
    } catch (_) {
      return null;
    }
  }

  static Future<void> preview(String key) async {
    String type = 'default';
    String value = '';
    if (key.startsWith('raw:')) {
      type = 'raw';
      value = key.substring(4);
    } else if (key.startsWith('uri:')) {
      type = 'uri';
      value = key.substring(4);
    }
    try {
      await _c.invokeMethod('preview', {'type': type, 'value': value});
    } catch (_) {}
  }

  static Future<void> stopPreview() async {
    try {
      await _c.invokeMethod('stopPreview');
    } catch (_) {}
  }

  static Future<void> fullScreenSettings() async {
    try {
      await _c.invokeMethod('fullScreenSettings');
    } catch (_) {}
  }
}

// ======================= Notifications =======================
@pragma('vm:entry-point')
void notifBg(NotificationResponse r) async {
  if (r.actionId != 'snooze' || r.payload == null) return;
  try {
    await Notif.snooze(jsonDecode(r.payload!) as Map<String, dynamic>);
  } catch (_) {}
}

class Notif {
  static final _pl = FlutterLocalNotificationsPlugin();
  static const _alarmUri = 'content://settings/system/alarm_alert';
  static const _pomoId = 2000000000;
  static const _snoozeId = 1999999999;

  static AndroidFlutterLocalNotificationsPlugin? get _a =>
      _pl.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  static Future<void> init() async {
    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation(await FlutterTimezone.getLocalTimezone()));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
    }
    await _pl.initialize(
      const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
      onDidReceiveNotificationResponse: notifBg,
      onDidReceiveBackgroundNotificationResponse: notifBg,
    );
  }

  static Future<void> ask() async {
    await _a?.requestNotificationsPermission();
    await _a?.requestExactAlarmsPermission();
  }

  static AndroidNotificationSound _snd(String key) {
    if (key.startsWith('raw:')) return RawResourceAndroidNotificationSound(key.substring(4));
    if (key.startsWith('uri:')) return UriAndroidNotificationSound(key.substring(4));
    return const UriAndroidNotificationSound(_alarmUri);
  }

  static Future<String> _channel(String sound) async {
    final ua = Store.useAlarmUsage;
    final vib = Store.vibrate;
    final id = 'sp_${_h(sound)}_${ua ? 'a' : 'n'}_${vib ? 'v' : 'q'}';
    await _a?.createNotificationChannel(AndroidNotificationChannel(
      id,
      'منبه المذاكرة',
      description: 'تنبيهات المذاكرة',
      importance: Importance.max,
      playSound: true,
      sound: _snd(sound),
      enableVibration: vib,
      audioAttributesUsage: ua ? AudioAttributesUsage.alarm : AudioAttributesUsage.notification,
    ));
    return id;
  }

  static NotificationDetails _dRaw(String ch, String body, String sound, bool ua, bool vib, bool snooze) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        ch,
        'منبه المذاكرة',
        channelDescription: 'تنبيهات المذاكرة',
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        fullScreenIntent: true,
        audioAttributesUsage: ua ? AudioAttributesUsage.alarm : AudioAttributesUsage.notification,
        playSound: true,
        sound: _snd(sound),
        enableVibration: vib,
        additionalFlags: Int32List.fromList(<int>[4]),
        visibility: NotificationVisibility.public,
        timeoutAfter: 120000,
        styleInformation: BigTextStyleInformation(body),
        actions: snooze
            ? const <AndroidNotificationAction>[
                AndroidNotificationAction('snooze', 'غفوة 5 دقائق', cancelNotification: true),
              ]
            : null,
      ),
    );
  }

  static NotificationDetails _remindDetails() => const NotificationDetails(
        android: AndroidNotificationDetails(
          'sp_remind',
          'تذكير قبل المنبه',
          channelDescription: 'تذكير قبل موعد المنبه',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );

  static tz.TZDateTime _next(int h, int m, {int? weekday}) {
    final now = tz.TZDateTime.now(tz.local);
    var t = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
    while (!t.isAfter(now) || (weekday != null && t.weekday != weekday)) {
      t = tz.TZDateTime(tz.local, t.year, t.month, t.day + 1, h, m);
    }
    return t;
  }

  static Future<void> _zs(int id, String title, String body, tz.TZDateTime when, NotificationDetails d,
      String? payload,
      {DateTimeComponents? match}) async {
    try {
      await _pl.zonedSchedule(id, title, body, when, d,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: match,
          payload: payload);
    } catch (_) {
      await _pl.zonedSchedule(id, title, body, when, d,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: match,
          payload: payload);
    }
  }

  static Future<void> cancel(Alarm a) async {
    for (var i = 0; i < 20; i++) {
      await _pl.cancel(a.id * 20 + i);
    }
  }

  static Future<void> schedule(Alarm a) async {
    await cancel(a);
    if (!a.enabled) return;
    final body = quotes[Random().nextInt(quotes.length)];
    final title = a.label.isEmpty ? 'وقت المذاكرة 📚' : '📚 ${a.label}';
    final ch = await _channel(a.sound);
    final ua = Store.useAlarmUsage;
    final vib = Store.vibrate;
    final payload = jsonEncode({'ch': ch, 's': a.sound, 't': title, 'b': body, 'u': ua, 'v': vib});
    final details = _dRaw(ch, body, a.sound, ua, vib, true);
    final rem = Store.remind;
    final list = a.days.isEmpty ? <int>[0] : a.days;
    for (final d in list) {
      final repeat = d != 0;
      final t = _next(a.hour, a.minute, weekday: repeat ? d : null);
      if (!repeat) a.fireAt = t.millisecondsSinceEpoch;
      final match = repeat ? DateTimeComponents.dayOfWeekAndTime : null;
      await _zs(a.id * 20 + d, title, body, t, details, payload, match: match);
      if (rem > 0) {
        final r = t.subtract(Duration(minutes: rem));
        if (repeat || r.isAfter(tz.TZDateTime.now(tz.local))) {
          await _zs(a.id * 20 + 10 + d, 'تذكير: مذاكرتك بعد $rem دقايق ⏳',
              a.label.isEmpty ? 'جهّز كتبك وابدأ بحماس' : a.label, r, _remindDetails(), null,
              match: match);
        }
      }
    }
    if (a.days.isNotEmpty) a.fireAt = 0;
  }

  static Future<void> rescheduleAll() async {
    final l = Store.alarms();
    for (final a in l) {
      if (a.enabled) await schedule(a);
    }
    await Store.saveAlarms(l);
  }

  static Future<void> snooze(Map<String, dynamic> j) async {
    tzdata.initializeTimeZones();
    await _pl.initialize(
        const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')));
    final body = j['b'] as String;
    final title = j['t'] as String;
    final d = _dRaw(j['ch'] as String, body, j['s'] as String, j['u'] as bool, j['v'] as bool, true);
    final when = tz.TZDateTime.now(tz.UTC).add(const Duration(minutes: 5));
    await _zs(_snoozeId, '😴 غفوة - $title', body, when, d, jsonEncode(j));
  }

  static Future<void> pomo(DateTime end, bool wasFocus) async {
    final title = wasFocus ? 'خلصت جلسة التركيز 🎉' : 'الاستراحة خلصت ⏰';
    final body = wasFocus ? 'برافو عليك! خد استراحة قصيرة' : 'يلا نرجع نذاكر تاني 📖';
    final ch = await _channel('default');
    await _zs(_pomoId, title, body, tz.TZDateTime.from(end, tz.local),
        _dRaw(ch, body, 'default', Store.useAlarmUsage, Store.vibrate, false), null);
  }

  static Future<void> cancelPomo() => _pl.cancel(_pomoId);

  static Future<void> task(int id, String text, DateTime when) async {
    await _zs(1000000000 + id, 'مهمة مذاكرة 📝', text, tz.TZDateTime.from(when, tz.local),
        _remindDetails(), null);
  }

  static Future<void> cancelTask(int id) => _pl.cancel(1000000000 + id);

  static Future<void> test() async {
    final body = quotes[Random().nextInt(quotes.length)];
    final ch = await _channel('default');
    await _pl.show(1, 'تجربة المنبه 📚', body,
        _dRaw(ch, body, 'default', Store.useAlarmUsage, Store.vibrate, false));
  }
}

// ======================= Study session =======================
class Session extends ChangeNotifier {
  static final Session i = Session._();
  Session._();

  bool isFocus = true;
  bool running = false;
  DateTime? end;
  int total = 1500;
  int remain = 1500;
  int fMin = 25;
  int bMin = 5;
  Timer? _t;

  void init() {
    final p = Store.p;
    fMin = p.getInt('fmin') ?? 25;
    bMin = p.getInt('bmin') ?? 5;
    isFocus = p.getBool('f_isfocus') ?? true;
    total = remain = (isFocus ? fMin : bMin) * 60;
    final e = p.getInt('f_end') ?? 0;
    if (e > 0) {
      end = DateTime.fromMillisecondsSinceEpoch(e);
      total = p.getInt('f_total') ?? total;
      running = true;
      if (!end!.isAfter(DateTime.now())) {
        finish();
      } else {
        _tick();
      }
    }
  }

  int get left {
    if (!running || end == null) return remain;
    final s = (end!.difference(DateTime.now()).inMilliseconds / 1000).ceil();
    return s < 0 ? 0 : s;
  }

  bool get active => running || remain != total;

  void _tick() {
    _t?.cancel();
    _t = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (left <= 0) {
        finish();
      } else {
        notifyListeners();
      }
    });
  }

  void start() {
    end = DateTime.now().add(Duration(seconds: remain));
    running = true;
    Store.p.setInt('f_end', end!.millisecondsSinceEpoch);
    Store.p.setInt('f_total', total);
    Notif.ask();
    Notif.pomo(end!, isFocus);
    _tick();
    notifyListeners();
  }

  void pause() {
    remain = left;
    running = false;
    end = null;
    _t?.cancel();
    Store.p.remove('f_end');
    Notif.cancelPomo();
    notifyListeners();
  }

  void stop() {
    _t?.cancel();
    if (isFocus) {
      final el = (total - left) ~/ 60;
      if (el >= 1) Store.addMinutes(el).then((_) => tick.value++);
    }
    running = false;
    end = null;
    Store.p.remove('f_end');
    Notif.cancelPomo();
    total = remain = (isFocus ? fMin : bMin) * 60;
    notifyListeners();
  }

  void finish() {
    _t?.cancel();
    running = false;
    end = null;
    Store.p.remove('f_end');
    if (isFocus) {
      Store.addMinutes(total ~/ 60, session: true).then((_) => tick.value++);
    }
    isFocus = !isFocus;
    Store.p.setBool('f_isfocus', isFocus);
    total = remain = (isFocus ? fMin : bMin) * 60;
    notifyListeners();
  }

  void setDur(bool focus, int v) {
    if (running) return;
    if (focus) {
      fMin = v;
      Store.p.setInt('fmin', v);
    } else {
      bMin = v;
      Store.p.setInt('bmin', v);
    }
    if (focus == isFocus) total = remain = v * 60;
    notifyListeners();
  }
}
