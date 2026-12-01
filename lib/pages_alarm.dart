import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'core.dart';
import 'ui.dart';

const _weekOrder = [6, 7, 1, 2, 3, 4, 5];

// ======================= منبهاتي =======================
class AlarmsPage extends StatefulWidget {
  const AlarmsPage({super.key});
  @override
  State<AlarmsPage> createState() => _AlarmsPageState();
}

class _AlarmsPageState extends State<AlarmsPage> with WidgetsBindingObserver {
  List<Alarm> list = [];
  Timer? t;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
    t = Timer.periodic(const Duration(seconds: 30), (_) => load());
  }

  @override
  void dispose() {
    t?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) load();
  }

  void load() {
    list = Store.alarms();
    var ch = false;
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final a in list) {
      if (a.enabled && a.days.isEmpty && a.fireAt > 0 && a.fireAt <= now) {
        a.enabled = false;
        ch = true;
      }
    }
    if (ch) Store.saveAlarms(list);
    if (mounted) setState(() {});
  }

  Future<void> edit([Alarm? a]) async {
    final r = await Navigator.push<Alarm>(
        context, MaterialPageRoute(builder: (_) => AddAlarmPage(alarm: a)));
    if (r == null) return;
    await Notif.ask();
    await Notif.schedule(r);
    final idx = list.indexWhere((e) => e.id == r.id);
    if (idx >= 0) {
      list[idx] = r;
    } else {
      list.add(r);
    }
    await Store.saveAlarms(list);
    if (mounted) setState(() {});
  }

  Future<void> toggle(Alarm a, bool v) async {
    a.enabled = v;
    await Notif.schedule(a);
    await Store.saveAlarms(list);
    setState(() {});
  }

  Widget header() {
    Alarm? b;
    DateTime? bt;
    for (final a in list) {
      if (!a.enabled) continue;
      final n = nextFire(a);
      if (bt == null || n.isBefore(bt)) {
        bt = n;
        b = a;
      }
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF15803D), Color(0xFF14532D)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(bt == null ? 'مفيش منبه شغال' : 'أقرب منبه', style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 6),
          Text(
            bt == null ? 'اضغط "منبه جديد" وابدأ مذاكرتك 📚' : fmtDur(bt.difference(DateTime.now())),
            style: TextStyle(color: Colors.white, fontSize: bt == null ? 18 : 28, fontWeight: FontWeight.bold),
          ),
          if (b != null)
            Text('${fmtTime(b.hour, b.minute)}${b.label.isEmpty ? '' : ' • ${b.label}'}',
                style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: Notif.test,
            icon: const Icon(Icons.notifications_active),
            label: const Text('جرّب صوت المنبه'),
          ),
        ],
      ),
    );
  }

  Widget card(Alarm a) {
    final daysText = a.days.isEmpty
        ? 'مرة واحدة'
        : a.days.length == 7
            ? 'كل يوم'
            : _weekOrder.where(a.days.contains).map((d) => dayNames[d - 1]).join('، ');
    return Dismissible(
      key: ValueKey(a.id),
      direction: DismissDirection.horizontal,
      background: deleteBg(),
      onDismissed: (_) async {
        list.removeWhere((e) => e.id == a.id);
        await Notif.cancel(a);
        await Store.saveAlarms(list);
        if (mounted) setState(() {});
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: GCard(
          onTap: () => edit(a),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: kGold.withOpacity(.15), shape: BoxShape.circle),
                child: Icon(Icons.notifications_active, color: a.enabled ? kGold : Colors.grey),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(fmtTime(a.hour, a.minute),
                        style: TextStyle(
                            fontSize: 28, fontWeight: FontWeight.bold, color: a.enabled ? null : Colors.grey)),
                    if (a.label.isNotEmpty)
                      Text(a.label, style: const TextStyle(color: kGreen, fontWeight: FontWeight.w600)),
                    Text('$daysText • ${soundTitleOf(a.sound, a.soundTitle)}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
              Switch(value: a.enabled, onChanged: (v) => toggle(a, v)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sorted = List<Alarm>.from(list)
      ..sort((x, y) => (x.hour * 60 + x.minute).compareTo(y.hour * 60 + y.minute));
    return pageScaffold(
      context,
      'منبهاتي',
      ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          header(),
          if (sorted.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: Text('لسه مضفتش أي منبه', style: TextStyle(color: Colors.grey))),
            ),
          ...sorted.map(card),
        ],
      ),
      fab: FloatingActionButton.extended(
        onPressed: () => edit(),
        icon: const Icon(Icons.add_alarm),
        label: const Text('منبه جديد'),
      ),
    );
  }
}

// ======================= إضافة منبه =======================
class AddAlarmPage extends StatefulWidget {
  final Alarm? alarm;
  const AddAlarmPage({super.key, this.alarm});
  @override
  State<AddAlarmPage> createState() => _AddAlarmPageState();
}

class _AddAlarmPageState extends State<AddAlarmPage> {
  late int h, m;
  late TextEditingController lc;
  late Set<int> days;
  late String sound, soundTitle;

  @override
  void initState() {
    super.initState();
    final a = widget.alarm;
    final now = TimeOfDay.now();
    h = a?.hour ?? now.hour;
    m = a?.minute ?? now.minute;
    lc = TextEditingController(text: a?.label ?? '');
    days = Set<int>.from(a?.days ?? <int>[]);
    sound = a?.sound ?? 'default';
    soundTitle = a?.soundTitle ?? '';
  }

  @override
  void dispose() {
    lc.dispose();
    super.dispose();
  }

  Future<void> pickTime() async {
    final r = await showTimePicker(context: context, initialTime: TimeOfDay(hour: h, minute: m));
    if (r != null) {
      setState(() {
        h = r.hour;
        m = r.minute;
      });
    }
  }

  Future<void> pickSound() async {
    final r = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(builder: (_) => SoundPickerPage(current: sound, currentTitle: soundTitle)),
    );
    if (r != null) {
      setState(() {
        sound = r['key']!;
        soundTitle = r['title']!;
      });
    }
  }

  Widget label(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      );

  @override
  Widget build(BuildContext context) {
    return pageScaffold(
      context,
      widget.alarm == null ? 'إضافة منبه جديد' : 'تعديل المنبه',
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          label('عنوان المنبه'),
          GCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: TextField(
              controller: lc,
              decoration: const InputDecoration(
                hintText: 'مثال: مذاكرة الرياضيات',
                border: InputBorder.none,
                suffixIcon: Icon(Icons.edit, color: Colors.grey),
              ),
            ),
          ),
          label('وقت المنبه'),
          GCard(
            onTap: pickTime,
            child: Row(
              children: [
                const Icon(Icons.access_time, color: kGreen),
                const SizedBox(width: 12),
                Text(fmtTime(h, m), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              label('أيام التكرار'),
              TextButton(
                onPressed: () => setState(() => days = days.length == 7 ? <int>{} : {1, 2, 3, 4, 5, 6, 7}),
                child: Text(days.length == 7 ? 'إلغاء الكل' : 'كل يوم'),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final d in _weekOrder)
                FilterChip(
                  label: Text(dayNames[d - 1]),
                  selected: days.contains(d),
                  onSelected: (v) => setState(() => v ? days.add(d) : days.remove(d)),
                ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text('لو مختارتش أيام، المنبه هيرن مرة واحدة بس.',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
          ),
          label('صوت المنبه'),
          GCard(
            onTap: pickSound,
            child: Row(
              children: [
                Icon(sound.startsWith('uri:') ? Icons.music_note : Icons.notifications_active, color: kGold),
                const SizedBox(width: 12),
                Expanded(child: Text(soundTitleOf(sound, soundTitle))),
                const Icon(Icons.chevron_left, color: Colors.grey),
              ],
            ),
          ),
          const SizedBox(height: 28),
          GreenBtn(
            label: 'حفظ المنبه',
            icon: Icons.check,
            onTap: () {
              final a = widget.alarm;
              Navigator.pop(
                context,
                Alarm(
                  id: a?.id ?? Store.nextId(),
                  label: lc.text.trim(),
                  hour: h,
                  minute: m,
                  days: days.toList()..sort(),
                  enabled: true,
                  sound: sound,
                  soundTitle: soundTitle,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ======================= اختيار الصوت =======================
class SoundPickerPage extends StatefulWidget {
  final String current, currentTitle;
  const SoundPickerPage({super.key, required this.current, required this.currentTitle});
  @override
  State<SoundPickerPage> createState() => _SoundPickerPageState();
}

class _SoundPickerPageState extends State<SoundPickerPage> {
  late String sel, selTitle;
  int tab = 0;
  String? playing;

  @override
  void initState() {
    super.initState();
    sel = widget.current;
    selTitle = widget.currentTitle;
    tab = sel.startsWith('uri:') ? 1 : 0;
  }

  @override
  void dispose() {
    Native.stopPreview();
    super.dispose();
  }

  void play(String key) {
    if (playing == key) {
      Native.stopPreview();
      setState(() => playing = null);
    } else {
      Native.preview(key);
      setState(() => playing = key);
    }
  }

  Widget tabBtn(int i, String t, IconData ic) {
    final on = tab == i;
    return Expanded(
      child: GCard(
        color: on ? kGreen.withOpacity(.18) : null,
        onTap: () => setState(() => tab = i),
        child: Column(
          children: [
            Icon(ic, color: on ? kGreen : Colors.grey),
            const SizedBox(height: 4),
            Text(t, style: TextStyle(color: on ? kGreen : null, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget soundRow(String key, String title) {
    final on = sel == key;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GCard(
        onTap: () => setState(() {
          sel = key;
          selTitle = title;
        }),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            IconButton(
              icon: Icon(playing == key ? Icons.stop_circle : Icons.play_circle, color: kGreen, size: 34),
              onPressed: () => play(key),
            ),
            Expanded(child: Text(title, style: const TextStyle(fontSize: 16))),
            Icon(on ? Icons.radio_button_checked : Icons.radio_button_off, color: on ? kGreen : Colors.grey),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  Future<void> pickDevice() async {
    final r = await Native.pickRingtone();
    if (r == null) return;
    setState(() {
      sel = 'uri:${r['uri']}';
      selTitle = (r['title'] ?? '').isEmpty ? 'موسيقى من جهازك' : r['title']!;
    });
  }

  @override
  Widget build(BuildContext context) {
    return pageScaffold(
      context,
      'اختيار صوت المنبه',
      Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                tabBtn(0, 'أصوات المنبه', Icons.notifications_active),
                const SizedBox(width: 12),
                tabBtn(1, 'موسيقى من جهازك', Icons.music_note),
              ],
            ),
          ),
          Expanded(
            child: tab == 0
                ? ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [for (final s in builtinSounds) soundRow(s[0], s[1])],
                  )
                : ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      const Text(
                        'اختار أي نغمة أو أغنية من جهازك (من قائمة النغمات، وتقدر تضيف ملف موسيقى من الجهاز نفسه).',
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 14),
                      GCard(
                        onTap: pickDevice,
                        child: const Row(
                          children: [
                            Icon(Icons.library_music, color: kGold),
                            SizedBox(width: 12),
                            Expanded(child: Text('اختيار من الجهاز')),
                            Icon(Icons.chevron_left, color: Colors.grey),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (sel.startsWith('uri:')) soundRow(sel, selTitle.isEmpty ? 'موسيقى من جهازك' : selTitle),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: GreenBtn(
              label: 'استخدم هذا الصوت',
              icon: Icons.check_circle_outline,
              onTap: () => Navigator.pop(context, {'key': sel, 'title': soundTitleOf(sel, selTitle)}),
            ),
          ),
        ],
      ),
    );
  }
}

// ======================= إحصائياتي =======================
class StatsPage extends StatelessWidget {
  const StatsPage({super.key});

  int streak(Map<String, int> s) {
    var d = DateTime.now();
    if ((s[dayKey(d)] ?? 0) == 0) d = d.subtract(const Duration(days: 1));
    var c = 0;
    while ((s[dayKey(d)] ?? 0) > 0) {
      c++;
      d = d.subtract(const Duration(days: 1));
    }
    return c;
  }

  Widget stat(String title, String val, IconData ic, Color col) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(ic, color: col),
          const SizedBox(width: 10),
          Expanded(child: Text(title, style: const TextStyle(color: Colors.grey, fontSize: 13))),
          Text(val, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return pageScaffold(
      context,
      'إحصائياتي',
      ValueListenableBuilder<int>(
        valueListenable: tick,
        builder: (_, __, ___) {
          final s = Store.stats();
          final se = Store.sess();
          final now = DateTime.now();
          final goal = Store.dailyGoal;
          final week = [for (var i = 6; i >= 0; i--) now.subtract(Duration(days: i))];
          final vals = week.map((d) => s[dayKey(d)] ?? 0).toList();
          final mx = vals.fold<int>(1, (a, b) => b > a ? b : a);
          var sum = 0.0;
          for (final v in vals) {
            sum += min(v / goal, 1.0);
          }
          final adh = (sum / 7 * 100).round();
          final totalMin = s.values.fold<int>(0, (a, b) => a + b);
          final totalSess = se.values.fold<int>(0, (a, b) => a + b);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              GCard(
                child: Row(
                  children: [
                    SizedBox(
                      width: 120,
                      height: 120,
                      child: CustomPaint(
                        painter: RingPainter(adh / 100, kGreen, kGreen.withOpacity(.15), w: 12),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('$adh%', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                              const Text('معدل الالتزام', style: TextStyle(fontSize: 10, color: Colors.grey)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        children: [
                          stat('جلسات مكتملة', '$totalSess', Icons.check_circle, kGreen),
                          stat('إجمالي الوقت', hm(totalMin), Icons.alarm, kGold),
                          stat('أيام متتالية', '${streak(s)}', Icons.local_fire_department, Colors.deepOrange),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('تطور المذاكرة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 160,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (var i = 0; i < 7; i++)
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(vals[i] > 0 ? '${vals[i]}' : '', style: const TextStyle(fontSize: 10)),
                                  const SizedBox(height: 4),
                                  Container(
                                    height: 4 + 100.0 * vals[i] / mx,
                                    margin: const EdgeInsets.symmetric(horizontal: 5),
                                    decoration: BoxDecoration(
                                      color: vals[i] > 0 ? kGreen : kGreen.withOpacity(.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(dayNames[week[i].weekday - 1],
                                      style: const TextStyle(fontSize: 9), maxLines: 1, overflow: TextOverflow.clip),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('الأرقام بالدقايق • هدفك اليومي $goal دقيقة',
                        style: const TextStyle(color: Colors.grey, fontSize: 11)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              GCard(
                color: kGold.withOpacity(.1),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.emoji_events, color: kGold),
                    const SizedBox(width: 10),
                    Text(adh >= 80 ? 'أنت رائع! استمر في التقدم' : 'كمّل وهتوصل لهدفك 💪',
                        style: const TextStyle(color: kGold, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(14)),
                onPressed: () async {
                  final v = await askNumber(context, 'سجّل وقت مذاكرة', 'عدد الدقايق', 30);
                  if (v != null) {
                    await Store.addMinutes(v);
                    tick.value++;
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('سجّل مذاكرة يدوي'),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ======================= أهدافي =======================
class GoalsPage extends StatefulWidget {
  const GoalsPage({super.key});
  @override
  State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> {
  List<Map<String, dynamic>> goals = Store.goals();

  Future<void> addGoal() async {
    final t = await askText(context, 'هدف جديد', 'اكتب هدفك');
    if (t == null) return;
    goals.add({'t': t, 'done': false});
    await Store.saveGoals(goals);
    setState(() {});
  }

  Widget progress(String title, String sub, double v, IconData ic, VoidCallback onEdit) {
    return GCard(
      onTap: onEdit,
      child: Row(
        children: [
          SizedBox(
            width: 70,
            height: 70,
            child: CustomPaint(
              painter: RingPainter(v, v >= 1 ? kGold : kGreen, kGreen.withOpacity(.15), w: 9),
              child: Center(child: Icon(ic, color: v >= 1 ? kGold : kGreen)),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(sub, style: const TextStyle(color: Colors.grey)),
                if (v >= 1) const Text('🏆 حققت الهدف!', style: TextStyle(color: kGold)),
              ],
            ),
          ),
          const Icon(Icons.edit, size: 18, color: Colors.grey),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Store.stats();
    final se = Store.sess();
    final now = DateTime.now();
    final today = s[dayKey(now)] ?? 0;
    var weekSess = 0;
    for (var i = 0; i < 7; i++) {
      weekSess += se[dayKey(now.subtract(Duration(days: i)))] ?? 0;
    }
    final dg = Store.dailyGoal;
    final wg = Store.weeklyGoal;
    return pageScaffold(
      context,
      'أهدافي',
      ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          progress('هدف المذاكرة اليومي', '$today من $dg دقيقة', today / dg, Icons.today, () async {
            final v = await askNumber(context, 'الهدف اليومي', 'عدد الدقايق في اليوم', dg);
            if (v != null) {
              await Store.p.setInt('dgoal', v);
              tick.value++;
              setState(() {});
            }
          }),
          const SizedBox(height: 12),
          progress('هدف الجلسات الأسبوعي', '$weekSess من $wg جلسة (آخر 7 أيام)', weekSess / wg, Icons.timer, () async {
            final v = await askNumber(context, 'الهدف الأسبوعي', 'عدد الجلسات في الأسبوع', wg);
            if (v != null) {
              await Store.p.setInt('wgoal', v);
              setState(() {});
            }
          }),
          const Padding(
            padding: EdgeInsets.only(top: 24, bottom: 8),
            child: Text('أهدافي الشخصية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ),
          if (goals.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: Text('ضيف هدف وتابع إنجازه 🎯', style: TextStyle(color: Colors.grey))),
            ),
          for (var i = 0; i < goals.length; i++)
            Dismissible(
              key: ValueKey('g$i${goals[i]['t']}'),
              background: deleteBg(),
              onDismissed: (_) async {
                goals.removeAt(i);
                await Store.saveGoals(goals);
                setState(() {});
              },
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GCard(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: goals[i]['done'] as bool,
                    title: Text(
                      goals[i]['t'] as String,
                      style: TextStyle(
                        decoration: (goals[i]['done'] as bool) ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    onChanged: (v) async {
                      goals[i]['done'] = v ?? false;
                      await Store.saveGoals(goals);
                      setState(() {});
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
      fab: FloatingActionButton.extended(
        onPressed: addGoal,
        icon: const Icon(Icons.add),
        label: const Text('هدف جديد'),
      ),
    );
  }
}

// ======================= جدولي اليومي =======================
class SchedulePage extends StatefulWidget {
  const SchedulePage({super.key});
  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  List<Map<String, dynamic>> all = Store.tasks();

  List<Map<String, dynamic>> get today {
    final k = dayKey(DateTime.now());
    final l = all.where((e) => e['d'] == k).toList();
    l.sort((a, b) => ((a['h'] as int) * 60 + (a['m'] as int)).compareTo((b['h'] as int) * 60 + (b['m'] as int)));
    return l;
  }

  Future<void> add() async {
    final ctl = TextEditingController();
    TimeOfDay? time;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, set) => AlertDialog(
          title: const Text('مهمة جديدة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: ctl, decoration: const InputDecoration(labelText: 'المهمة (مثال: حل تمارين فيزياء)')),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.access_time),
                label: Text(time == null ? 'الوقت (اختياري - هيجيلك تنبيه)' : fmtTime(time!.hour, time!.minute)),
                onPressed: () async {
                  final x = await showTimePicker(context: d, initialTime: TimeOfDay.now());
                  if (x != null) set(() => time = x);
                },
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(d, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (ok != true || ctl.text.trim().isEmpty) return;
    final id = Store.nextId();
    final now = DateTime.now();
    all.add({
      'id': id,
      'd': dayKey(now),
      't': ctl.text.trim(),
      'h': time?.hour ?? 23,
      'm': time?.minute ?? 59,
      'hasTime': time != null,
      'done': false,
    });
    if (time != null) {
      final when = DateTime(now.year, now.month, now.day, time!.hour, time!.minute);
      if (when.isAfter(now)) {
        await Notif.ask();
        await Notif.task(id, ctl.text.trim(), when);
      }
    }
    await Store.saveTasks(all);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = today;
    final done = l.where((e) => e['done'] == true).length;
    return pageScaffold(
      context,
      'جدولي اليومي',
      ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          GCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('النهارده • ${fmtDate(DateTime.now())}', style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 6),
                Text(l.isEmpty ? 'مفيش مهام لسه' : 'خلّصت $done من ${l.length} مهام',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: l.isEmpty ? 0 : done / l.length,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(8),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final e in l)
            Dismissible(
              key: ValueKey('t${e['id']}'),
              background: deleteBg(),
              onDismissed: (_) async {
                await Notif.cancelTask(e['id'] as int);
                all.removeWhere((x) => x['id'] == e['id']);
                await Store.saveTasks(all);
                setState(() {});
              },
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GCard(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    value: e['done'] as bool,
                    title: Text(
                      e['t'] as String,
                      style: TextStyle(decoration: (e['done'] as bool) ? TextDecoration.lineThrough : null),
                    ),
                    subtitle: (e['hasTime'] == true) ? Text(fmtTime(e['h'] as int, e['m'] as int)) : null,
                    onChanged: (v) async {
                      e['done'] = v ?? false;
                      await Store.saveTasks(all);
                      setState(() {});
                    },
                  ),
                ),
              ),
            ),
        ],
      ),
      fab: FloatingActionButton.extended(
        onPressed: add,
        icon: const Icon(Icons.add_task),
        label: const Text('مهمة جديدة'),
      ),
    );
  }
}
