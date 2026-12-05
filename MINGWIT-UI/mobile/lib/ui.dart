import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'store.dart';

const ink = Color(0xff213b36),
    palm = Color(0xff2f4a28),
    cream = Color(0xfffaf8f0),
    sand = Color(0xfff7e8d7),
    sea = Color(0xffafc8d4),
    line = Color(0xffdce0d3);
Widget section(String title) => Padding(
  padding: const EdgeInsets.only(top: 18, bottom: 9),
  child: Text(
    title,
    style: const TextStyle(
      fontSize: 19,
      fontWeight: FontWeight.w800,
      letterSpacing: -.5,
      color: ink,
    ),
  ),
);
Widget heading(String title) => Padding(
  padding: const EdgeInsets.only(top: 6, bottom: 12),
  child: Text(
    title,
    style: const TextStyle(
      fontSize: 32,
      fontWeight: FontWeight.w900,
      letterSpacing: -1.3,
      color: ink,
    ),
  ),
);
Widget pill(String text, {Color color = sand}) => Align(
  alignment: Alignment.centerLeft,
  child: Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: const TextStyle(
        color: ink,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
    ),
  ),
);
Widget card(Widget child, {Color color = Colors.white}) => Container(
  padding: const EdgeInsets.all(14),
  margin: const EdgeInsets.only(bottom: 10),
  decoration: BoxDecoration(
    color: color,
    border: Border.all(color: line),
    borderRadius: BorderRadius.circular(18),
  ),
  child: Material(type: MaterialType.transparency, child: child),
);
Widget info(String text, IconData icon) => card(
  Row(
    children: [
      Icon(icon, color: palm),
      const SizedBox(width: 10),
      Expanded(child: Text(text)),
    ],
  ),
);
String stamp(dynamic input) {
  if (input == null) return '—';
  final v = DateTime.tryParse(input.toString());
  if (v == null) return '—';
  final d = v.toUtc().add(const Duration(hours: 8));
  return '${d.toIso8601String().substring(0, 16).replaceFirst("T", " ")} PHT';
}

void notice(BuildContext c, String text) => ScaffoldMessenger.of(c)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(text)));
Future<void> link(BuildContext c, String url) async {
  try {
    var u = Uri.parse(url);
    if (u.scheme != 'https' ||
        !await launchUrl(u, mode: LaunchMode.externalApplication))
      throw StateError('link');
  } catch (_) {
    if (c.mounted) notice(c, 'Hindi mabuksan / Unable to open link');
  }
}

void open(BuildContext c, Widget child) =>
    Navigator.of(c).push(MaterialPageRoute(builder: (_) => child));

class SheetPage extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const SheetPage(this.title, this.children, {super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: children,
          ),
        ),
      ),
    ),
  );
}

Widget tile(String title, IconData icon, VoidCallback onTap, {String? sub}) =>
    ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: sand,
        child: Icon(icon, color: ink, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: sub == null ? null : Text(sub),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
Widget reportTile(Json r, CoastStore d, VoidCallback onTap) => card(
  tile(
    d.category(r['hazard']),
    r['priority'] == true ? Icons.flag_outlined : Icons.waves,
    onTap,
    sub: '${r["area"]} · ${d.status(r["status"])}',
  ),
);
