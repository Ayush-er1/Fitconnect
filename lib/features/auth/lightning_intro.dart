import 'package:flutter/material.dart';

import '../../core/core.dart';

/// First thing shown when the app opens: a brief dark beat, a lightning strike
/// that flickers on, settles into the round logo, then the name fades in.
class LightningIntro extends StatefulWidget {
  const LightningIntro({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<LightningIntro> createState() => _LightningIntroState();
}

class _LightningIntroState extends State<LightningIntro> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2000));

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final strike = seg(t, 0.05, 0.34);
          final settle = seg(t, 0.32, 0.52);
          final word = Curves.easeOutCubic.transform(seg(t, 0.46, 0.68));
          final tag = seg(t, 0.62, 0.82);
          final flash = lightningFlicker(strike).$2;
          return Stack(children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.1),
                    radius: 0.85,
                    colors: [AppColors.lime.o(0.05 * settle + flash * 0.3), Colors.transparent],
                  ),
                ),
              ),
            ),
            Positioned.fill(child: ColoredBox(color: AppColors.lime.o(flash * 0.12))),
            Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                LightningMark(size: 92, strike: strike, settle: settle),
                const SizedBox(height: 22),
                Opacity(
                  opacity: word,
                  child: Transform.translate(
                    offset: Offset(0, (1 - word) * 12),
                    child: const Wordmark(size: 28),
                  ),
                ),
                const SizedBox(height: 10),
                Opacity(
                  opacity: tag,
                  child: Text('TRAIN.  TRACK.  CONNECT.',
                      style: AppText.eyebrow.copyWith(letterSpacing: 2.2, fontSize: 10)),
                ),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}
