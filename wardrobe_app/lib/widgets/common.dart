import 'dart:io';

import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';

Color colorOf(String name) => Color(colorByName(name).value);

/// Pushes a page.
Future<T?> go<T>(BuildContext context, Widget page) => Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.onTap, this.color});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color,
      clipBehavior: Clip.antiAlias,
      child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing, this.icon});
  final String title;
  final Widget? trailing;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Row(children: [
        if (icon != null) Padding(padding: const EdgeInsets.only(right: 6), child: Text(icon!, style: const TextStyle(fontSize: 16))),
        Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.text, {super.key, this.icon = '👔', this.action});
  final String text;
  final String icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(icon, style: const TextStyle(fontSize: 40)),
        const SizedBox(height: 10),
        Text(text, textAlign: TextAlign.center, style: const TextStyle(color: kMuted, height: 1.4)),
        if (action != null) ...[const SizedBox(height: 16), action!],
      ]),
    );
  }
}

class Bar extends StatelessWidget {
  const Bar(this.value, {super.key, this.color = kAccent, this.height = 6});
  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value.isNaN ? 0 : value.clamp(0.0, 1.0),
        minHeight: height,
        color: color,
        backgroundColor: kBorder,
      ),
    );
  }
}

class ScoreRing extends StatelessWidget {
  const ScoreRing({super.key, required this.value, required this.label, this.size = 56, this.color = kAccent});
  final double value; // 0..1
  final String label;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(alignment: Alignment.center, children: [
        SizedBox(
          width: size,
          height: size,
          child: CircularProgressIndicator(
            value: value.clamp(0.0, 1.0),
            strokeWidth: size / 10,
            color: color,
            backgroundColor: kBorder,
            strokeCap: StrokeCap.round,
          ),
        ),
        Text(label, style: TextStyle(fontWeight: FontWeight.w700, fontSize: size / 4.2)),
      ]),
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile({super.key, required this.label, required this.value, this.sub});
  final String label;
  final String value;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: kMuted, fontSize: 12), maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 6),
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
        if (sub != null) Text(sub!, style: const TextStyle(color: kMuted, fontSize: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = kAccent});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withOpacity(0.16), borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }
}

class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6, left: 2),
        child: Text(text, style: const TextStyle(color: kMuted, fontSize: 12, fontWeight: FontWeight.w600)),
      );
}

/// Photo of a clothing item, or a colour swatch with the category emoji.
class ItemThumb extends StatelessWidget {
  const ItemThumb(this.item, {super.key, this.size = 72, this.radius = 12});
  final Item item;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final file = Store.I.photoFile(item);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: size,
        height: size,
        child: file != null
            ? Image.file(file, fit: BoxFit.cover, cacheWidth: (size * 3).round(), errorBuilder: (_, __, ___) => _swatch())
            : _swatch(),
      ),
    );
  }

  Widget _swatch() {
    final c = colorOf(item.colorName);
    return Container(
      color: c,
      alignment: Alignment.center,
      child: Text(item.emoji, style: TextStyle(fontSize: size * 0.42)),
    );
  }
}

class ColorDot extends StatelessWidget {
  const ColorDot(this.name, {super.key, this.size = 14});
  final String name;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: colorOf(name), shape: BoxShape.circle, border: Border.all(color: kMuted.withOpacity(0.5))),
      );
}

Future<String?> promptText(BuildContext context, String title, {String initial = '', String hint = '', String ok = 'Save'}) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(hintText: hint),
        onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: Text(ok)),
      ],
    ),
  );
}

Future<bool> confirm(BuildContext context, String message, {String ok = 'Delete'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: ok == 'Delete' ? kRed : kAccent),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ok),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Opens a full-screen photo.
void showPhoto(BuildContext context, File file) {
  Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => Scaffold(
      appBar: AppBar(),
      body: Center(child: InteractiveViewer(child: Image.file(file))),
    ),
  ));
}

/// Photo that fills its parent (BoxFit.cover), or a colour swatch with the category emoji.
class ItemPhoto extends StatelessWidget {
  const ItemPhoto(this.item, {super.key, this.emojiSize = 40});
  final Item item;
  final double emojiSize;

  @override
  Widget build(BuildContext context) {
    final file = Store.I.photoFile(item);
    if (file != null) {
      return Image.file(file, fit: BoxFit.cover, cacheWidth: 600, errorBuilder: (_, __, ___) => _swatch());
    }
    return _swatch();
  }

  Widget _swatch() => Container(
        color: colorOf(item.colorName),
        alignment: Alignment.center,
        child: Text(item.emoji, style: TextStyle(fontSize: emojiSize)),
      );
}
