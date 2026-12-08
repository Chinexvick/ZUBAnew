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
