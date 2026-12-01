import 'package:flutter/material.dart';

const kBg1 = Color(0xFF0C2D18);
const kBg2 = Color(0xFF040A06);
const kCard = Color(0xFF0E2016);
const kGreen = Color(0xFF22C55E);
const kLime = Color(0xFF86EFAC);
const kGold = Color(0xFFFFC83D);

final darkN = ValueNotifier<bool>(true);

bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

ThemeData buildTheme(bool dark) {
  if (dark) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: kBg2,
      colorScheme: const ColorScheme.dark(
        primary: kGreen,
        onPrimary: Colors.black,
        secondary: kLime,
        surface: kCard,
        surfaceContainerHighest: Color(0xFF173222),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        scrolledUnderElevation: 0,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF08140D),
        indicatorColor: kGreen.withOpacity(.2),
      ),
    );
  }
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: kGreen),
    appBarTheme: const AppBarTheme(centerTitle: true),
  );
}

class Bg extends StatelessWidget {
  final Widget child;
  const Bg({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!isDark(context)) return child;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [kBg1, kBg2],
        ),
      ),
      child: child,
    );
  }
}

class GCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? color;
  const GCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final d = isDark(context);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: color ?? (d ? kCard.withOpacity(.85) : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: d ? kGreen.withOpacity(.25) : Colors.black12),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

class GreenBtn extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  const GreenBtn({super.key, required this.label, this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: const LinearGradient(colors: [Color(0xFF16A34A), Color(0xFF4ADE80)]),
          boxShadow: [BoxShadow(color: kGreen.withOpacity(.4), blurRadius: 18, offset: const Offset(0, 6))],
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(30),
          onTap: onTap,
          child: SizedBox(
            height: 56,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) Icon(icon, color: Colors.black),
                if (icon != null) const SizedBox(width: 8),
                Text(label,
                    style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 17)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget pageScaffold(BuildContext c, String title, Widget body, {Widget? fab, List<Widget>? actions}) {
  return Scaffold(
    extendBodyBehindAppBar: false,
    appBar: AppBar(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      actions: actions,
    ),
    floatingActionButton: fab,
    body: Bg(child: SafeArea(top: false, child: body)),
  );
}

class RingPainter extends CustomPainter {
  final double p;
  final Color c, bg;
  final double w;
  RingPainter(this.p, this.c, this.bg, {this.w = 16});

  @override
  void paint(Canvas cv, Size sz) {
    final r = Rect.fromLTWH(w / 2 + 2, w / 2 + 2, sz.width - w - 4, sz.height - w - 4);
    cv.drawArc(
        r,
        0,
        6.2832,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..color = bg);
    final pp = p < 0 ? 0.0 : (p > 1 ? 1.0 : p);
    cv.drawArc(
        r,
        -1.5708,
        6.2832 * pp,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..strokeCap = StrokeCap.round
          ..color = c);
  }

  @override
  bool shouldRepaint(RingPainter o) => o.p != p || o.c != c || o.bg != bg;
}

Future<int?> askNumber(BuildContext c, String title, String label, int initial) {
  final ctl = TextEditingController(text: '$initial');
  return showDialog<int>(
    context: c,
    builder: (d) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: ctl,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(labelText: label),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () {
            final v = int.tryParse(ctl.text.trim());
            Navigator.pop(d, (v != null && v > 0) ? v : null);
          },
          child: const Text('حفظ'),
        ),
      ],
    ),
  );
}

Future<String?> askText(BuildContext c, String title, String label) {
  final ctl = TextEditingController();
  return showDialog<String>(
    context: c,
    builder: (d) => AlertDialog(
      title: Text(title),
      content: TextField(controller: ctl, decoration: InputDecoration(labelText: label)),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () => Navigator.pop(d, ctl.text.trim().isEmpty ? null : ctl.text.trim()),
          child: const Text('حفظ'),
        ),
      ],
    ),
  );
}

Widget deleteBg() => Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(20)),
      alignment: AlignmentDirectional.centerEnd,
      padding: const EdgeInsetsDirectional.only(end: 24),
      child: const Icon(Icons.delete, color: Colors.white),
    );
