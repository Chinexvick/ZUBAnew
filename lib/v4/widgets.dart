import 'dart:io';
import 'package:flutter/foundation.dart';
import 'state.dart';
import 'package:flutter/material.dart';
import 'icons.dart';
import 'tokens.dart';

/// Shrinks slightly under the finger.
class Tap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const Tap({super.key, required this.child, this.onTap});
  @override
  State<Tap> createState() => _TapState();
}

class _TapState extends State<Tap> {
  bool _d = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _d = true),
        onTapCancel: () => setState(() => _d = false),
        onTapUp: (_) => setState(() => _d = false),
        onTap: widget.onTap,
        child: AnimatedScale(scale: _d ? .97 : 1, duration: const Duration(milliseconds: 120), child: widget.child),
      );
}

/// A real photograph from assets/photos.
class Photo extends StatelessWidget {
  final String name;
  final double? w, h;
  final BorderRadius radius;
  final Alignment align;
  const Photo(this.name, {super.key, this.w, this.h, this.radius = Z.r16, this.align = Alignment.center});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: radius,
        child: Image.asset('assets/photos/$name', width: w, height: h, fit: BoxFit.cover, alignment: align, filterQuality: FilterQuality.medium),
      );
}

class SectionHead extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionHead(this.title, {super.key, this.action = 'See all', this.onAction});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
        child: Row(children: [
          Expanded(child: Text(title, style: t(18, w: FontWeight.w700))),
          if (action != null)
            Tap(
              onTap: onAction,
              child: Row(children: [
                Text(action!, style: t(13, w: FontWeight.w600, c: Z.leaf)),
                const SizedBox(width: 2),
                const ZIcon('chev', size: 15, color: Z.leaf, stroke: 2.2),
              ]),
            ),
        ]),
      );
}

/// Round icon button used in headers.
class RoundBtn extends StatelessWidget {
  final String icon;
  final VoidCallback? onTap;
  final bool dot;
  final Color bg;
  const RoundBtn(this.icon, {super.key, this.onTap, this.dot = false, this.bg = Colors.white});
  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle, border: Border.all(color: Z.border)),
            alignment: Alignment.center,
            child: ZIcon(icon, size: 21),
          ),
          if (dot)
            Positioned(
              right: 10,
              top: 9,
              child: Container(width: 9, height: 9, decoration: BoxDecoration(color: Z.coral, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.6))),
            ),
        ]),
      );
}

/// Search field (UI only).
class SearchBox extends StatelessWidget {
  final String hint;
  final bool filter;
  const SearchBox(this.hint, {super.key, this.filter = true});
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
          child: Container(
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r16, border: Border.all(color: Z.border)),
            child: Row(children: [
              const ZIcon('search', size: 20, color: Z.muted),
              const SizedBox(width: 10),
              Expanded(child: Text(hint, style: t(14, c: Z.muted, w: FontWeight.w400), overflow: TextOverflow.ellipsis)),
              const ZIcon('mic', size: 20, color: Z.forest),
            ]),
          ),
        ),
        if (filter) ...[
          const SizedBox(width: 10),
          Container(
            width: 50,
            height: 50,
            decoration: const BoxDecoration(color: Z.forest, borderRadius: Z.r16),
            alignment: Alignment.center,
            child: const ZIcon('filter', color: Colors.white, size: 21, stroke: 2),
          ),
        ],
      ]);
}

/// Selectable chip.
class ZChip extends StatelessWidget {
  final String label;
  final bool on;
  final String? icon;
  final VoidCallback? onTap;
  const ZChip(this.label, {super.key, this.on = false, this.icon, this.onTap});
  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.fromLTRB(icon == null ? 16 : 12, 9, 16, 9),
          decoration: BoxDecoration(
            color: on ? Z.forest : Colors.white,
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: on ? Z.forest : Z.border),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[ZIcon(icon!, size: 17, color: on ? Colors.white : Z.forest), const SizedBox(width: 6)],
            Text(label, style: t(13, w: FontWeight.w600, c: on ? Colors.white : Z.slate)),
          ]),
        ),
      );
}

/// Small tag on photos.
class Tag extends StatelessWidget {
  final String text;
  final Color bg, fg;
  final String? icon;
  const Tag(this.text, {super.key, this.bg = Colors.white, this.fg = Z.ink, this.icon});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[ZIcon(icon!, size: 12, color: icon == 'star' ? Z.sun : fg), const SizedBox(width: 3)],
          Text(text, style: t(11, w: FontWeight.w700, c: fg)),
        ]),
      );
}

/// Thin progress bar.
class Bar extends StatelessWidget {
  final double v;
  final Color fg, bg;
  final double h;
  const Bar(this.v, {super.key, this.fg = Z.leaf, this.bg = Z.mintSoft, this.h = 6});
  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(h),
        child: Stack(children: [
          Container(height: h, color: bg),
          FractionallySizedBox(widthFactor: v.clamp(0, 1), child: Container(height: h, color: fg)),
        ]),
      );
}

/// Page header with back button and title, for pushed screens.
class TopTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const TopTitle(this.title, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
        child: Row(children: [
          RoundBtn('back', onTap: () => Navigator.maybePop(context)),
          Expanded(child: Text(title, textAlign: TextAlign.center, style: t(17, w: FontWeight.w700))),
          trailing ?? const SizedBox(width: 44),
        ]),
      );
}

/// The signed-in user's avatar (their picked photo, or the sample portrait).
class MeAvatar extends StatelessWidget {
  final double size;
  final bool ring;
  const MeAvatar({super.key, this.size = 40, this.ring = false});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (_, __) {
          final p = app.avatarPath;
          final Widget img = (p != null && !kIsWeb)
              ? Image.file(File(p), width: size, height: size, fit: BoxFit.cover)
              : SizedBox(width: size, height: size, child: Transform.scale(scale: 3.2, alignment: const Alignment(-.04, -.72), child: Image.asset('assets/photos/avatar.jpg', fit: BoxFit.cover)));
          final circle = ClipOval(child: img);
          if (!ring) return circle;
          return Container(
            padding: const EdgeInsets.all(2),
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Z.glow, Z.forest])),
            child: Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: circle),
          );
        },
      );
}

/// Round photo avatar from assets/photos, with optional story ring.
class PicAvatar extends StatelessWidget {
  final String photo;
  final double size;
  final bool ring;
  final Alignment align;
  const PicAvatar(this.photo, {super.key, this.size = 40, this.ring = false, this.align = const Alignment(0, -.5)});
  @override
  Widget build(BuildContext context) {
    final c = ClipOval(child: Image.asset('assets/photos/$photo', width: size, height: size, fit: BoxFit.cover, alignment: align));
    if (!ring) return c;
    return Container(
      padding: const EdgeInsets.all(2.2),
      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: SweepGradient(colors: [Z.glow, Z.leaf, Z.lime, Z.glow])),
      child: Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle), child: c),
    );
  }
}

/// Primary / secondary full-width button.
class ZButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool outline;
  final String? icon;
  final Widget? lead;
  final double h;
  const ZButton(this.label, {super.key, this.onTap, this.outline = false, this.icon, this.lead, this.h = 54});
  @override
  Widget build(BuildContext context) => Tap(
        onTap: onTap,
        child: Container(
          height: h,
          decoration: BoxDecoration(
            color: outline ? Colors.white : (onTap == null ? Z.mint : Z.forest),
            borderRadius: BorderRadius.circular(40),
            border: outline ? Border.all(color: Z.border, width: 1.4) : null,
            boxShadow: outline || onTap == null ? null : [BoxShadow(color: Z.forest.withValues(alpha: .25), blurRadius: 16, offset: const Offset(0, 6))],
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (lead != null) ...[lead!, const SizedBox(width: 10)],
            if (icon != null) ...[ZIcon(icon!, size: 19, color: outline ? Z.ink : Colors.white, stroke: 2), const SizedBox(width: 8)],
            Text(label, style: t(15.5, w: FontWeight.w700, c: outline ? Z.ink : Colors.white)),
          ]),
        ),
      );
}

/// Text input in the app style.
class ZField extends StatefulWidget {
  final String label, hint;
  final String? icon, initial;
  final bool secret;
  final TextInputType? type;
  final ValueChanged<String>? onChanged;
  final int lines;
  const ZField(this.label, this.hint, {super.key, this.icon, this.secret = false, this.type, this.onChanged, this.initial, this.lines = 1});
  @override
  State<ZField> createState() => _ZFieldState();
}

class _ZFieldState extends State<ZField> {
  late bool _hide = widget.secret;
  late final _c = TextEditingController(text: widget.initial);
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(widget.label, style: t(13, w: FontWeight.w600, c: Z.slate)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r16, border: Border.all(color: Z.border, width: 1.3)),
          child: Row(crossAxisAlignment: widget.lines > 1 ? CrossAxisAlignment.start : CrossAxisAlignment.center, children: [
            if (widget.icon != null) ...[Padding(padding: EdgeInsets.only(top: widget.lines > 1 ? 16 : 0), child: ZIcon(widget.icon!, size: 20, color: Z.muted)), const SizedBox(width: 10)],
            Expanded(
              child: TextField(
                controller: _c,
                obscureText: _hide,
                keyboardType: widget.type,
                onChanged: widget.onChanged,
                maxLines: widget.lines,
                style: t(15, w: FontWeight.w600),
                cursorColor: Z.forest,
                decoration: InputDecoration(border: InputBorder.none, hintText: widget.hint, hintStyle: t(15, c: Z.muted, w: FontWeight.w400), contentPadding: const EdgeInsets.symmetric(vertical: 17)),
              ),
            ),
            if (widget.secret) GestureDetector(onTap: () => setState(() => _hide = !_hide), child: ZIcon('eye', size: 20, color: _hide ? Z.muted : Z.forest)),
          ]),
        ),
      ]);
}

/// Settings row: icon, title, optional value / toggle / chevron.
class SetRow extends StatelessWidget {
  final String icon, title;
  final String? value, sub;
  final bool? on;
  final ValueChanged<bool>? onToggle;
  final VoidCallback? onTap;
  final Color color;
  final bool danger;
  const SetRow(this.icon, this.title, {super.key, this.value, this.sub, this.on, this.onToggle, this.onTap, this.color = Z.forest, this.danger = false});
  @override
  Widget build(BuildContext context) => Tap(
        onTap: on != null ? () => onToggle?.call(!on!) : onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: danger ? const Color(0xFFFDECE7) : Z.mintSoft, borderRadius: Z.r12),
              alignment: Alignment.center,
              child: ZIcon(icon, size: 18, color: danger ? Z.coral : color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: t(14.5, w: FontWeight.w600, c: danger ? Z.coral : Z.ink)),
                if (sub != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(sub!, style: t(12, c: Z.muted, w: FontWeight.w400))),
              ]),
            ),
            if (value != null) Text(value!, style: t(13, c: Z.muted, w: FontWeight.w500)),
            if (on != null)
              Switch.adaptive(value: on!, onChanged: onToggle, activeThumbColor: Colors.white, activeTrackColor: Z.leaf, inactiveTrackColor: Z.border, inactiveThumbColor: Colors.white, trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent))
            else if (!danger)
              const Padding(padding: EdgeInsets.only(left: 6), child: ZIcon('chev', size: 17, color: Z.muted)),
          ]),
        ),
      );
}

/// White grouped card for settings rows.
class Group extends StatelessWidget {
  final String? title;
  final List<Widget> children;
  const Group({super.key, this.title, required this.children});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (title != null) Padding(padding: const EdgeInsets.only(left: 4, bottom: 8), child: Text(title!.toUpperCase(), style: t(11.5, w: FontWeight.w700, c: Z.muted, ls: .8))),
          Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: Z.r20, border: Border.all(color: Z.border)),
            child: Column(children: [
              for (var i = 0; i < children.length; i++) ...[
                children[i],
                if (i < children.length - 1) const Divider(height: 1, thickness: 1, indent: 62, color: Z.border),
              ],
            ]),
          ),
        ]),
      );
}

/// Bottom sheet with a grabber.
Future<T?> sheet<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (c) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
        padding: EdgeInsets.only(bottom: MediaQuery.of(c).viewInsets.bottom + MediaQuery.of(c).padding.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 40, height: 4, margin: const EdgeInsets.only(top: 10, bottom: 6), decoration: BoxDecoration(color: Z.border, borderRadius: BorderRadius.circular(4))),
          Flexible(child: child),
        ]),
      ),
    );

/// Short confirmation toast.
void toast(BuildContext context, String msg, {String icon = 'check'}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: Z.navy,
    margin: const EdgeInsets.fromLTRB(20, 0, 20, 110),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    duration: const Duration(milliseconds: 1800),
    content: Row(children: [ZIcon(icon, size: 18, color: Z.lime, stroke: 2.2), const SizedBox(width: 10), Expanded(child: Text(msg, style: t(13.5, w: FontWeight.w600, c: Colors.white)))]),
  ));
}

/// Push with a soft fade-slide.
Future<T?> go<T>(BuildContext context, Widget page) => Navigator.of(context).push<T>(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, a, __, c) => FadeTransition(
        opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
        child: SlideTransition(position: Tween(begin: const Offset(0, .04), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)), child: c),
      ),
    ));
