import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_theme.dart';
import 'helpers.dart';

const _cardGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.card, AppColors.card],
);

/// Slides a widget up a few pixels while fading it in (runs once).
class FadeSlide extends StatelessWidget {
  const FadeSlide({super.key, required this.child, this.delayMs = 0, this.dy = 8});
  final Widget child;
  final int delayMs;
  final double dy;

  @override
  Widget build(BuildContext context) {
    final total = 300 + delayMs;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delayMs / total, 1.0, curve: Curves.easeOutCubic),
      builder: (context, v, c) => Opacity(
        opacity: v.clamp(0.0, 1.0).toDouble(),
        child: Transform.translate(offset: Offset(0, (1 - v) * dy), child: c),
      ),
      child: child,
    );
  }
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.borderColor,
    this.margin,
    this.gradient,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final EdgeInsetsGeometry? margin;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: Material(
        color: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor ?? AppColors.border),
        ),
        child: Ink(
          decoration: BoxDecoration(
            color: color,
            gradient: color == null ? (gradient ?? _cardGradient) : null,
          ),
          child: InkWell(
            onTap: onTap,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.outlined = false,
    this.danger = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final bool outlined;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final child = loading
        ? SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: outlined ? AppColors.lime : AppColors.bg,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 19), const SizedBox(width: 8)],
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          );
    final cb = (loading || onPressed == null)
        ? null
        : () {
            HapticFeedback.lightImpact();
            onPressed!();
          };
    const glow = false; // flat, no shadow: calmer and cheaper to draw
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: (danger ? AppColors.danger : AppColors.lime).o(0.28),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: outlined
            ? OutlinedButton(onPressed: cb, child: child)
            : FilledButton(
                onPressed: cb,
                style: danger
                    ? FilledButton.styleFrom(
                        backgroundColor: AppColors.danger, foregroundColor: Colors.white)
                    : null,
                child: child,
              ),
      ),
    );
  }
}

/// The FitConnect lightning bolt, drawn as a vector so it stays sharp at any size.
class BoltPainter extends CustomPainter {
  const BoltPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Path()
      ..moveTo(w * 0.60, h * 0.02)
      ..lineTo(w * 0.10, h * 0.57)
      ..lineTo(w * 0.45, h * 0.57)
      ..lineTo(w * 0.34, h * 0.98)
      ..lineTo(w * 0.90, h * 0.38)
      ..lineTo(w * 0.55, h * 0.38)
      ..close();
    canvas.drawPath(p, Paint()
      ..color = color
      ..isAntiAlias = true);
  }

  @override
  bool shouldRepaint(BoltPainter old) => old.color != color;
}

/// App logo: lime bolt in a softly glowing dark tile.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72});
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.25),
      decoration: BoxDecoration(
        color: AppColors.lime.o(0.10),
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.lime.o(0.45), width: size > 60 ? 1.5 : 1),
        boxShadow: [BoxShadow(color: AppColors.lime.o(0.10), blurRadius: size * 0.3)],
      ),
      child: SizedBox.expand(child: CustomPaint(painter: BoltPainter(AppColors.lime))),
    );
  }
}

/// "FitConnect" with "Fit" in lime and "Connect" in white.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 24});
  final double size;

  @override
  Widget build(BuildContext context) {
    final st = GoogleFonts.inter(
        fontSize: size, fontWeight: FontWeight.w700, letterSpacing: -0.5);
    return Text.rich(TextSpan(children: [
      TextSpan(text: 'Fit', style: st.copyWith(color: AppColors.lime)),
      TextSpan(text: 'Connect', style: st.copyWith(color: Colors.white)),
    ]));
  }
}

/// Soft lime glow behind a screen (used on the welcome and sign-in pages).
class GlowBackground extends StatelessWidget {
  const GlowBackground({
    super.key,
    required this.child,
    this.alignment = const Alignment(0, -1.15),
  });
  final Widget child;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      Positioned.fill(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: alignment,
              radius: 1.0,
              colors: [AppColors.lime.o(0.08), Colors.transparent],
            ),
          ),
        ),
      ),
      Positioned.fill(child: child),
    ]);
  }
}

class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    required this.color,
    this.size = 92,
    this.stroke = 9,
    this.child,
  });

  final double value;
  final Color color;
  final double size;
  final double stroke;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0).toDouble();
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: v),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, val, _) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _RingPainter(val, color, stroke),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.color, this.stroke);
  final double value;
  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = AppColors.border.o(0.7);
    canvas.drawArc(rect, 0, math.pi * 2, false, track);
    if (value > 0) {
      final glow = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke + 5
        ..strokeCap = StrokeCap.round
        ..color = color.o(0.16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, glow);
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color;
      canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * value, false, p);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.value != value || old.color != color;
}

/// Initials in a circle with a soft gradient ring.
class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 44, this.color = AppColors.lime});
  final String name;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(1.6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color, color.o(0.25)],
        ),
      ),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Color.alphaBlend(color.o(0.14), AppColors.card),
        ),
        child: Text(
          initials(name),
          style: GoogleFonts.inter(
            color: color,
            fontWeight: FontWeight.w700,
            fontSize: size * 0.34,
          ),
        ),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = AppColors.lime, this.icon});
  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.o(0.13),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.o(0.28)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 13, color: color), const SizedBox(width: 4)],
        Text(text,
            style: GoogleFonts.inter(color: color, fontSize: 11.5, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

/// Big screen title with an optional one-line subtitle.
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key, this.subtitle});
  final String text;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, style: AppText.h1),
        if (subtitle != null) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: AppText.caption.copyWith(fontSize: 13)),
        ],
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 24, 0, 12),
      child: Row(children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: AppColors.lime,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: AppText.h3)),
        if (trailing != null) trailing!,
      ]),
    );
  }
}

class StatTile extends StatelessWidget {
  const StatTile(this.label, this.value, {super.key, this.icon, this.color = AppColors.lime});
  final String label;
  final String value;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (icon != null)
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: color.o(0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
        if (icon != null) const SizedBox(height: 12),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: AppText.number.copyWith(fontSize: 18)),
        ),
        const SizedBox(height: 3),
        Text(label, style: AppText.caption),
      ]),
    );
  }
}

/// Branded loading indicator: the bolt gently pulses.
class LoadingView extends StatefulWidget {
  const LoadingView({super.key});
  @override
  State<LoadingView> createState() => _LoadingViewState();
}

class _LoadingViewState extends State<LoadingView> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: FadeTransition(
          opacity: Tween<double>(begin: 0.4, end: 1).animate(
            CurvedAnimation(parent: _c, curve: Curves.easeInOut),
          ),
          child: const AppLogo(size: 52),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action});
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.lime.o(0.07),
              border: Border.all(color: AppColors.lime.o(0.18)),
            ),
            child: Icon(icon, size: 34, color: AppColors.lime.o(0.9)),
          ),
          const SizedBox(height: 18),
          Text(title, textAlign: TextAlign.center, style: AppText.h2.copyWith(fontSize: 16)),
          if (message != null) ...[
            const SizedBox(height: 8),
            Text(message!,
                textAlign: TextAlign.center,
                style: AppText.caption.copyWith(fontSize: 13.5, height: 1.45)),
          ],
          if (action != null) ...[const SizedBox(height: 20), action!],
        ]),
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error});
  final Object error;
  @override
  Widget build(BuildContext context) => EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Could not load data',
        message: friendlyError(error),
      );
}

extension AsyncUi<T> on AsyncValue<T> {
  /// Renders loading / error states automatically.
  Widget ui(Widget Function(T data) builder) => when(
        data: builder,
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(error: e),
      );
}

/// Standard scrollable page body with consistent padding. Children fade in one
/// after another.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.bottom = 28});
  final List<Widget> children;
  final double bottom;

  @override
  Widget build(BuildContext context) => ListView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, bottom),
        children: [
          for (var i = 0; i < children.length; i++)
            if (i < 6) FadeSlide(delayMs: i * 30, child: children[i]) else children[i],
        ],
      );
}

/// A tappable settings-style row: tinted icon chip, title, subtitle and chevron.
class MenuTile extends StatelessWidget {
  const MenuTile(this.icon, this.title, this.subtitle, this.onTap, {super.key, this.color});
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.lime;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: c.o(0.12), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, size: 20, color: c),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: AppText.h3.copyWith(fontSize: 14.5, color: color ?? AppColors.text)),
            const SizedBox(height: 2),
            Text(subtitle, style: AppText.caption),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
      ]),
    );
  }
}

/// Strike flicker for the lightning intro. [s] runs 0..1; returns the bolt
/// opacity and the strength of the screen flash at that moment.
(double, double) lightningFlicker(double s) {
  if (s <= 0) return (0.0, 0.0);
  if (s >= 1) return (1.0, 0.0);
  const on = [0.0, 1.0, 0.2, 1.0, 0.35, 1.0];
  const flash = [0.0, 0.3, 0.0, 0.2, 0.0, 0.1];
  final x = s * 6;
  final i = x.floor().clamp(0, 5);
  final frac = x - i;
  return (on[i], flash[i] * (1 - frac));
}

double seg(double t, double a, double b) => ((t - a) / (b - a)).clamp(0.0, 1.0).toDouble();

/// The FitConnect bolt. [strike] flashes the bolt on (0..1), then [settle]
/// (0..1) shrinks it into its glowing logo tile.
class LightningMark extends StatelessWidget {
  const LightningMark({super.key, this.size = 110, this.strike = 1, this.settle = 1});
  final double size, strike, settle;

  @override
  Widget build(BuildContext context) {
    final o = lightningFlicker(strike).$1;
    final boltSize = size * 0.52;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(alignment: Alignment.center, children: [
        Opacity(
          opacity: settle,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: AppColors.lime.o(0.10),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.lime.o(0.45), width: 1.5),
              boxShadow: [BoxShadow(color: AppColors.lime.o(0.12), blurRadius: size * 0.3)],
            ),
          ),
        ),
        Opacity(
          opacity: o * (1 - settle),
          child: Container(
            width: boltSize,
            height: boltSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: AppColors.lime.o(0.45), blurRadius: size * 0.4)],
            ),
          ),
        ),
        Opacity(
          opacity: o,
          child: Transform.scale(
            scale: 1.35 - 0.35 * settle,
            child: SizedBox(
              width: boltSize,
              height: boltSize,
              child: CustomPaint(painter: BoltPainter(AppColors.lime)),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Like [IndexedStack] but only builds a tab the first time it is opened,
/// so the app starts faster and idle tabs do no work.
class LazyIndexedStack extends StatefulWidget {
  const LazyIndexedStack({super.key, required this.index, required this.children});
  final int index;
  final List<Widget> children;
  @override
  State<LazyIndexedStack> createState() => _LazyIndexedStackState();
}

class _LazyIndexedStackState extends State<LazyIndexedStack> {
  final _seen = <int>{};

  @override
  Widget build(BuildContext context) {
    _seen.add(widget.index);
    return IndexedStack(index: widget.index, children: [
      for (var i = 0; i < widget.children.length; i++)
        _seen.contains(i) ? widget.children[i] : const SizedBox.shrink(),
    ]);
  }
}
