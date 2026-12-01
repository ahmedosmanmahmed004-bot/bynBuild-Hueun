import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'core.dart';
import 'pages_alarm.dart';
import 'ui.dart';

void _open(BuildContext c, Widget w) => Navigator.push(c, MaterialPageRoute(builder: (_) => w));

// ======================= الرئيسية =======================
class HomePage extends StatefulWidget {
  final void Function(int) goTab;
  const HomePage({super.key, required this.goTab});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int q = DateTime.now().day % homeQuotes.length;

  Widget tile(String t, IconData ic, Color c, Widget page) {
    return Expanded(
      child: SizedBox(
        height: 110,
        child: GCard(
          onTap: () => _open(context, page),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(ic, size: 36, color: c),
              const SizedBox(height: 8),
              Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Bg(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          children: [
            Row(
              children: [
                IconButton(icon: const Icon(Icons.menu), onPressed: () => widget.goTab(1)),
                const Expanded(
                  child: Column(
                    children: [
                      Text('👑', style: TextStyle(fontSize: 16)),
                      Text('Study Pro', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
                      Text('منبه مذاكرة ومتابعة', style: TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ),
                IconButton(icon: const Icon(Icons.settings), onPressed: () => widget.goTab(2)),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [kGreen.withOpacity(.35), Colors.transparent]),
                ),
                child: const Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(Icons.access_time_filled, size: 110, color: kGreen),
                    Positioned(bottom: 22, child: Icon(Icons.auto_stories, size: 52, color: Color(0xFFF5E6B8))),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            GCard(
              onTap: () => setState(() => q = (q + 1) % homeQuotes.length),
              child: Center(
                child: Text(homeQuotes[q],
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 17, color: kLime, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 16),
            AnimatedBuilder(
              animation: Session.i,
              builder: (_, __) => GreenBtn(
                label: Session.i.active ? 'متابعة الجلسة' : 'بدء جلسة المذاكرة',
                icon: Icons.play_arrow,
                onTap: () => _open(context, const SessionPage()),
              ),
            ),
            const SizedBox(height: 16),
            Row(children: [
              tile('إحصائياتي', Icons.bar_chart, kGreen, const StatsPage()),
              const SizedBox(width: 12),
              tile('جدولي اليومي', Icons.calendar_month, kGreen, const SchedulePage()),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              tile('أهدافي', Icons.emoji_events, kGold, const GoalsPage()),
              const SizedBox(width: 12),
              tile('منبهاتي', Icons.notifications_active, kGold, const AlarmsPage()),
            ]),
          ],
        ),
      ),
    );
  }
}

// ======================= جلسة المذاكرة =======================
class SessionPage extends StatefulWidget {
  const SessionPage({super.key});
  @override
  State<SessionPage> createState() => _SessionPageState();
}

class _SessionPageState extends State<SessionPage> {
  @override
  void initState() {
    super.initState();
    if (!Session.i.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) => Session.i.start());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Session.i,
      builder: (_, __) {
        final s = Session.i;
        final left = s.left;
        final col = s.isFocus ? kGreen : Colors.orange;
        return pageScaffold(
          context,
          'منبه المذاكرة',
          ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const SizedBox(height: 8),
              const Center(child: Icon(Icons.notifications_active, size: 90, color: kGold)),
              const SizedBox(height: 12),
              Center(
                child: Text(s.isFocus ? 'وقت المذاكرة الآن!' : 'وقت الاستراحة ☕',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
              ),
              Center(
                child: Text(s.isFocus ? 'ابدأ جلستك الدراسية' : 'خد نفس وارجع بحماس',
                    style: const TextStyle(color: Colors.grey)),
              ),
              const SizedBox(height: 24),
              Center(
                child: SizedBox(
                  width: 250,
                  height: 250,
                  child: CustomPaint(
                    painter: RingPainter(s.total == 0 ? 0 : left / s.total, col, col.withOpacity(.15)),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${two(left ~/ 60)}:${two(left % 60)}',
                              style: const TextStyle(fontSize: 54, fontWeight: FontWeight.bold)),
                          const Text('دقيقة', style: TextStyle(color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: GCard(
                      onTap: s.running ? s.pause : s.start,
                      child: Column(
                        children: [
                          Icon(s.running ? Icons.pause : Icons.play_arrow, color: kGreen, size: 30),
                          const SizedBox(height: 4),
                          Text(s.running ? 'إيقاف مؤقت' : 'ابدأ / متابعة'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GCard(
                      color: Colors.red.withOpacity(.12),
                      onTap: () {
                        s.stop();
                        Navigator.pop(context);
                      },
                      child: const Column(
                        children: [
                          Icon(Icons.stop, color: Colors.red, size: 30),
                          SizedBox(height: 4),
                          Text('إيقاف'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text('مدة التركيز (دقيقة)', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                for (final v in [15, 25, 45, 60])
                  ChoiceChip(
                    label: Text('$v'),
                    selected: s.fMin == v,
                    onSelected: s.running ? null : (_) => s.setDur(true, v),
                  ),
              ]),
              const SizedBox(height: 14),
              const Text('مدة الاستراحة (دقيقة)', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                for (final v in [5, 10, 15])
                  ChoiceChip(
                    label: Text('$v'),
                    selected: s.bMin == v,
                    onSelected: s.running ? null : (_) => s.setDur(false, v),
                  ),
              ]),
              const SizedBox(height: 14),
              const Text(
                'هيرن عليك المنبه لما الوقت يخلص حتى لو التطبيق مقفول، وكل جلسة تركيز بتتسجل في إحصائياتك.',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ======================= المزيد =======================
class MorePage extends StatelessWidget {
  const MorePage({super.key});

  Widget item(BuildContext c, IconData ic, Color col, String t, String sub, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GCard(
        onTap: onTap,
        child: Row(
          children: [
            Icon(ic, color: col, size: 28),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(sub, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            ),
            const Icon(Icons.chevron_left, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Bg(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: Text('المزيد', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
            ),
            item(context, Icons.school, kGreen, 'الامتحانات', 'عد تنازلي لامتحاناتك', () => _open(context, const ExamsPage())),
            item(context, Icons.verified_user, kGold, 'الأذونات والصلاحيات', 'فعّل كل اللي المنبه محتاجه',
                () => _open(context, const PermissionsPage())),
            item(context, Icons.notifications_active, kGreen, 'تجربة المنبه', 'اسمع الصوت والإشعار دلوقتي', Notif.test),
            item(context, Icons.lightbulb, kGold, 'نصائح للمذاكرة', 'أفكار تساعدك تركز أكتر', () => _tips(context)),
            item(context, Icons.share, kGreen, 'مشاركة التطبيق', 'انسخ رسالة وابعتها لصحابك', () => _share(context)),
          ],
        ),
      ),
    );
  }

  void _tips(BuildContext c) {
    showDialog<void>(
      context: c,
      builder: (d) => AlertDialog(
        title: const Text('نصائح للمذاكرة 💡'),
        content: const Text(
          '• ذاكر 25 دقيقة وخد استراحة 5 دقايق.\n'
          '• ابدأ بالمادة الأصعب وانت نشيط.\n'
          '• ابعد الموبايل أثناء الجلسة.\n'
          '• اشرب مية ونام كويس.\n'
          '• راجع اللي ذاكرته قبل ما تنام.',
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('تمام'))],
      ),
    );
  }

  void _share(BuildContext c) {
    Clipboard.setData(const ClipboardData(text: 'جرّب تطبيق Study Pro لتنظيم المذاكرة ⏰📚'));
    ScaffoldMessenger.of(c).showSnackBar(const SnackBar(content: Text('تم نسخ رسالة المشاركة')));
  }
}

// ======================= الإعدادات =======================
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  Widget sw(IconData ic, Color col, String t, String sub, bool v, Future<void> Function(bool) f) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Icon(ic, color: col),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t, style: const TextStyle(fontWeight: FontWeight.bold)),
                  if (sub.isNotEmpty) Text(sub, style: const TextStyle(color: Colors.grey, fontSize: 11)),
                ],
              ),
            ),
            Switch(value: v, onChanged: (x) async {
              await f(x);
              if (mounted) setState(() {});
            }),
          ],
        ),
      ),
    );
  }

  Widget nav(IconData ic, String t, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: GCard(
          onTap: onTap,
          child: Row(
            children: [
              Icon(ic, color: kGreen),
              const SizedBox(width: 12),
              Expanded(child: Text(t, style: const TextStyle(fontWeight: FontWeight.bold))),
              const Icon(Icons.chevron_left, color: Colors.grey),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Bg(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: Text('الإعدادات', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
            ),
            sw(Icons.notifications_active, kGold, 'استخدام صوت المنبه', '(بدلاً من صوت الإشعار)', Store.useAlarmUsage,
                (v) async {
              await Store.p.setBool('usealarm', v);
              await Notif.rescheduleAll();
            }),
            sw(Icons.vibration, kGreen, 'الاهتزاز', 'اهتزاز الجهاز مع الرنين', Store.vibrate, (v) async {
              await Store.p.setBool('vib', v);
              await Notif.rescheduleAll();
            }),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.alarm, color: kGreen),
                    const SizedBox(width: 12),
                    const Expanded(child: Text('تذكير قبل المنبه', style: TextStyle(fontWeight: FontWeight.bold))),
                    DropdownButton<int>(
                      value: Store.remind,
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('بدون')),
                        DropdownMenuItem(value: 5, child: Text('5 دقائق')),
                        DropdownMenuItem(value: 10, child: Text('10 دقائق')),
                        DropdownMenuItem(value: 15, child: Text('15 دقيقة')),
                      ],
                      onChanged: (v) async {
                        if (v == null) return;
                        await Store.p.setInt('remind', v);
                        await Notif.rescheduleAll();
                        if (mounted) setState(() {});
                      },
                    ),
                  ],
                ),
              ),
            ),
            sw(Icons.nightlight_round, kGreen, 'الوضع الليلي', '', darkN.value, (v) async {
              darkN.value = v;
              await Store.p.setBool('dark', v);
            }),
            nav(Icons.verified_user, 'الأذونات والصلاحيات', () => _open(context, const PermissionsPage())),
            nav(Icons.info, 'حول التطبيق', () {
              showDialog<void>(
                context: context,
                builder: (d) => AlertDialog(
                  title: const Text('Study Pro'),
                  content: const Text('منبه مذاكرة ومتابعة\nالإصدار 1.0.0\n\nذاكر بذكاء .. وحقق أهدافك'),
                  actions: [TextButton(onPressed: () => Navigator.pop(d), child: const Text('تمام'))],
                ),
              );
            }),
            nav(Icons.share, 'مشاركة التطبيق', () {
              Clipboard.setData(const ClipboardData(text: 'جرّب تطبيق Study Pro لتنظيم المذاكرة ⏰📚'));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم نسخ رسالة المشاركة')));
            }),
          ],
        ),
      ),
    );
  }
}

// ======================= الأذونات =======================
class _PI {
  final String title, sub;
  final IconData icon;
  final Permission? perm;
  const _PI(this.title, this.sub, this.icon, this.perm);
}

class PermissionsPage extends StatefulWidget {
  const PermissionsPage({super.key});
  @override
  State<PermissionsPage> createState() => _PermissionsPageState();
}

class _PermissionsPageState extends State<PermissionsPage> with WidgetsBindingObserver {
  final items = <_PI>[
    _PI('الإشعارات', 'عشان المنبه يظهر ويرن', Icons.notifications, Permission.notification),
    _PI('المنبهات الدقيقة', 'عشان المنبه يرن في الوقت بالظبط', Icons.alarm_on, Permission.scheduleExactAlarm),
    _PI('تجاهل توفير البطارية', 'عشان النظام ميقفلش المنبه', Icons.battery_charging_full,
        Permission.ignoreBatteryOptimizations),
    _PI('الوصول للموسيقى', 'لاختيار أغنية من جهازك كصوت للمنبه', Icons.library_music, Permission.audio),
    _PI('تجاوز عدم الإزعاج', 'المنبه يرن حتى في وضع عدم الإزعاج', Icons.do_not_disturb_off,
        Permission.accessNotificationPolicy),
    _PI('العرض على الشاشة المقفولة', 'فتح المنبه فوق شاشة القفل (أندرويد 14+)', Icons.fullscreen, null),
  ];
  final st = <int, bool>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) refresh();
  }

  Future<void> refresh() async {
    for (var i = 0; i < items.length; i++) {
      final p = items[i].perm;
      if (p == null) continue;
      try {
        st[i] = (await p.status).isGranted;
      } catch (_) {
        st[i] = false;
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> req(int i) async {
    final p = items[i].perm;
    if (p == null) {
      await Native.fullScreenSettings();
      return;
    }
    final s = await p.request();
    if (s.isPermanentlyDenied) await openAppSettings();
    await refresh();
  }

  Future<void> all() async {
    for (var i = 0; i < items.length; i++) {
      if (items[i].perm != null && st[i] != true) await req(i);
    }
    await Native.fullScreenSettings();
  }

  @override
  Widget build(BuildContext context) {
    return pageScaffold(
      context,
      'الأذونات والصلاحيات',
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'عشان المنبه يشتغل بدقة حتى والتطبيق مقفول، فعّل الأذونات دي:',
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GCard(
                child: Row(
                  children: [
                    Icon(items[i].icon, color: kGold),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(items[i].title, style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text(items[i].sub, style: const TextStyle(color: Colors.grey, fontSize: 11)),
                        ],
                      ),
                    ),
                    if (st[i] == true)
                      const Icon(Icons.check_circle, color: kGreen)
                    else
                      FilledButton(
                        style: FilledButton.styleFrom(visualDensity: VisualDensity.compact),
                        onPressed: () => req(i),
                        child: Text(items[i].perm == null ? 'فتح' : 'تفعيل'),
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 10),
          GreenBtn(label: 'تفعيل الكل', icon: Icons.done_all, onTap: all),
        ],
      ),
    );
  }
}

// ======================= الامتحانات =======================
class ExamsPage extends StatefulWidget {
  const ExamsPage({super.key});
  @override
  State<ExamsPage> createState() => _ExamsPageState();
}

class _ExamsPageState extends State<ExamsPage> {
  List<Map<String, dynamic>> list = Store.exams();

  int daysLeft(int ms) {
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return (DateTime(d.year, d.month, d.day).difference(today).inHours / 24).round();
  }

  Future<void> add() async {
    final ctl = TextEditingController();
    DateTime? date;
    final ok = await showDialog<bool>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, set) => AlertDialog(
          title: const Text('امتحان جديد'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: ctl, decoration: const InputDecoration(labelText: 'اسم المادة')),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.event),
                label: Text(date == null ? 'اختار التاريخ' : fmtDate(date!)),
                onPressed: () async {
                  final x = await showDatePicker(
                    context: d,
                    initialDate: DateTime.now().add(const Duration(days: 7)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 1500)),
                  );
                  if (x != null) set(() => date = x);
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
    if (ok != true || date == null || ctl.text.trim().isEmpty) return;
    list.add({'n': ctl.text.trim(), 'd': date!.millisecondsSinceEpoch});
    list.sort((a, b) => (a['d'] as int).compareTo(b['d'] as int));
    await Store.saveExams(list);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return pageScaffold(
      context,
      'الامتحانات',
      list.isEmpty
          ? const Center(child: Text('ضيف امتحاناتك وتابع العد التنازلي ⏳', style: TextStyle(color: Colors.grey)))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final e = list[i];
                final dl = daysLeft(e['d'] as int);
                final col = dl < 0
                    ? Colors.grey
                    : dl <= 3
                        ? Colors.red
                        : dl <= 10
                            ? Colors.orange
                            : kGreen;
                final txt = dl < 0 ? 'خلص' : (dl == 0 ? 'النهارده' : 'فاضل $dl يوم');
                return Dismissible(
                  key: ValueKey('${e['n']}${e['d']}'),
                  background: deleteBg(),
                  onDismissed: (_) async {
                    list.removeAt(i);
                    await Store.saveExams(list);
                    if (mounted) setState(() {});
                  },
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GCard(
                      child: Row(
                        children: [
                          CircleAvatar(backgroundColor: col.withOpacity(.15), child: Icon(Icons.school, color: col)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(e['n'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
                                Text(fmtDate(DateTime.fromMillisecondsSinceEpoch(e['d'] as int)),
                                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
                              ],
                            ),
                          ),
                          Text(txt, style: TextStyle(color: col, fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
      fab: FloatingActionButton.extended(
        onPressed: add,
        icon: const Icon(Icons.add),
        label: const Text('امتحان جديد'),
      ),
    );
  }
}
