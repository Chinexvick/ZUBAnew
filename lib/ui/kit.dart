import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/store.dart';
import '../core/theme.dart';

/// Frosted glass panel, like the cards in the reference video.
class Glass extends StatelessWidget {
  final Widget child;
  final double radius, blur;
  final EdgeInsets padding;
  final Color? tint;
  final Border? border;
  const Glass({super.key, required this.child, this.radius = 24, this.blur = 18, this.padding = const EdgeInsets.all(16), this.tint, this.border});
  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: tint ?? Colors.white.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(radius),
            border: border ?? Border.all(color: Colors.white.withValues(alpha: .18)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Shrinks a touch on press, so every tap feels physical.
class Press extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;
  const Press({super.key, required this.child, this.onTap, this.onLongPress, this.scale = .96});
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool _down = false;
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap == null
          ? null
          : () {
              store.tap();
              widget.onTap!();
            },
      onLongPress: widget.onLongPress,
      child: AnimatedScale(scale: _down ? widget.scale : 1, duration: const Duration(milliseconds: 120), curve: Curves.easeOut, child: widget.child),
    );
  }
}

/// Main call to action: white pill on dark, forest-green pill on light.
class Pill extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool busy, outline, expand;
  final IconData? icon;
  final Color? color, textColor;
  final double height;
  const Pill(this.label, {super.key, this.onTap, this.busy = false, this.outline = false, this.expand = true, this.icon, this.color, this.textColor, this.height = 56});
  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final enabled = onTap != null && !busy;
    final bg = outline ? Colors.transparent : (color ?? (enabled ? p.pill : (p.dark ? Zc.surface2 : Zc.disabled)));
    final fg = outline ? p.text : (textColor ?? (enabled ? p.onPill : p.sub));
    return Press(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        height: height,
        width: expand ? double.infinity : null,
        padding: EdgeInsets.symmetric(horizontal: expand ? 16 : 24),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(height / 2), border: outline ? Border.all(color: p.line, width: 1.2) : null),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: busy
              ? [SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))]
              : [
                  if (icon != null) ...[Icon(icon, size: 20, color: fg), const SizedBox(width: 10)],
                  Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: .1))),
                ],
        ),
      ),
    );
  }
}

/// Round icon button used in headers.
class RoundBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool onImage;
  final double size;
  final Color? color;
  const RoundBtn(this.icon, {super.key, this.onTap, this.onImage = false, this.size = 44, this.color});
  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final child = Icon(icon, size: size * .45, color: color ?? (onImage ? Colors.white : p.text));
    return Press(
      onTap: onTap,
      child: onImage
          ? Glass(radius: size, padding: EdgeInsets.zero, tint: Colors.black.withValues(alpha: .22), child: SizedBox(width: size, height: size, child: child))
          : Container(width: size, height: size, decoration: BoxDecoration(color: p.card, shape: BoxShape.circle, border: Border.all(color: p.line)), child: child),
    );
  }
}

class NetImg extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  final double? width, height;
  final Color? placeholder;
  const NetImg(this.url, {super.key, this.fit = BoxFit.cover, this.width, this.height, this.placeholder});
  @override
  Widget build(BuildContext context) {
    final ph = Container(width: width, height: height, color: placeholder ?? (context.p.dark ? Zc.surface : const Color(0xFFE6EEE9)));
    if (url == null || url!.isEmpty) return ph;
    return CachedNetworkImage(
      imageUrl: url!,
      fit: fit,
      width: width,
      height: height,
      fadeInDuration: const Duration(milliseconds: 260),
      placeholder: (_, __) => ph,
      errorWidget: (_, __, ___) => Container(width: width, height: height, color: ph.color, child: Icon(Icons.landscape_outlined, color: context.p.sub)),
    );
  }
}

class Avatar extends StatelessWidget {
  final String? url;
  final String name;
  final double size;
  final bool ring;
  const Avatar(this.url, this.name, {super.key, this.size = 40, this.ring = false});
  @override
  Widget build(BuildContext context) {
    final letter = name.isNotEmpty ? name.characters.first.toUpperCase() : '?';
    final inner = ClipOval(
      child: url != null && url!.isNotEmpty
          ? NetImg(url, width: size, height: size)
          : Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [Zc.green, Zc.leaf], begin: Alignment.topLeft, end: Alignment.bottomRight)),
              child: Text(letter, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: size * .42)),
            ),
    );
    if (!ring) return inner;
    return Container(padding: const EdgeInsets.all(2), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Zc.lime, width: 2)), child: inner);
  }
}

/// "Discover new places / around the globe" — sans first line, italic serif second line.
class Headline extends StatelessWidget {
  final String a, b;
  final double size;
  final Color? color;
  final TextAlign align;
  const Headline(this.a, this.b, {super.key, this.size = 34, this.color, this.align = TextAlign.left});
  @override
  Widget build(BuildContext context) {
    final c = color ?? context.p.text;
    return Text.rich(
      TextSpan(children: [
        TextSpan(text: a, style: TextStyle(fontSize: size * .86, fontWeight: FontWeight.w600, height: 1.12, letterSpacing: -.6, color: c)),
        if (b.isNotEmpty) TextSpan(text: '\n$b', style: display(size, italic: true, color: c)),
      ]),
      textAlign: align,
    );
  }
}

class Chip2 extends StatelessWidget {
  final String label;
  final bool on;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool onImage;
  const Chip2(this.label, {super.key, this.on = false, this.onTap, this.icon, this.onImage = false});
  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final bg = on ? (onImage ? Colors.white : p.pill) : (onImage ? Colors.white.withValues(alpha: .16) : p.card);
    final fg = on ? (onImage ? Colors.black : p.onPill) : (onImage ? Colors.white : p.text);
    return Press(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(40), border: Border.all(color: on ? Colors.transparent : (onImage ? Colors.white30 : p.line))),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 6)],
          Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 14)),
        ]),
      ),
    );
  }
}

void toast(BuildContext context, Object msg) {
  final text = msg is ApiError ? msg.message : msg.toString();
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 3)));
}

class Loading extends StatelessWidget {
  final String? label;
  const Loading({super.key, this.label});
  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.6, color: context.p.dark ? Colors.white : Zc.green)),
          if (label != null) ...[const SizedBox(height: 12), Text(label!, style: TextStyle(color: context.p.sub))],
        ]),
      );
}

class ErrorView extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const ErrorView(this.error, this.onRetry, {super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.wifi_tethering_error_rounded, size: 40, color: context.p.sub),
            const SizedBox(height: 12),
            Text(error is ApiError ? (error as ApiError).message : 'Something went wrong.', textAlign: TextAlign.center, style: TextStyle(color: context.p.sub)),
            const SizedBox(height: 16),
            Pill('Try again', onTap: onRetry, expand: false, height: 46),
          ]),
        ),
      );
}

/// Section title with an optional "See all".
class SectionTitle extends StatelessWidget {
  final String text;
  final String? action;
  final VoidCallback? onAction;
  const SectionTitle(this.text, {super.key, this.action, this.onAction});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
        child: Row(children: [
          Expanded(child: Text(text, style: display(24, color: context.p.text))),
          if (action != null) Press(onTap: onAction, child: Text(action!, style: TextStyle(color: context.p.sub, fontWeight: FontWeight.w600))),
        ]),
      );
}

String ago(int ms) {
  final d = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ms));
  if (d.inMinutes < 1) return 'now';
  if (d.inHours < 1) return '${d.inMinutes}m';
  if (d.inDays < 1) return '${d.inHours}h';
  if (d.inDays < 7) return '${d.inDays}d';
  return '${(d.inDays / 7).floor()}w';
}

Route<T> fade<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 380),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, a, __, child) => FadeTransition(
        opacity: CurvedAnimation(parent: a, curve: Curves.easeOut),
        child: SlideTransition(position: Tween(begin: const Offset(0, .03), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)), child: child),
      ),
    );
