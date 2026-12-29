import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../shared/localization/app_language.dart';

import '../../../authentication/presentation/screens/login_screen.dart';
import '../../../../shared/theme/app_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const _blue = AppColors.primary;
  static const _navy = AppColors.navy;
  static const _introDuration = Duration(milliseconds: 3200);

  late final AnimationController _intro;
  bool _started = false;
  bool _openingLogin = false;

  @override
  void initState() {
    super.initState();
    _intro = AnimationController(vsync: this, duration: _introDuration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
      _started = true;
    } else if (!_started) {
      _started = true;
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  double _phase(double start, double end, {Curve curve = Curves.easeOutCubic}) {
    return Interval(start, end, curve: curve).transform(_intro.value);
  }

  void _continue() {
    if (!_intro.isCompleted || _openingLogin) return;
    _openingLogin = true;

    // Replace the splash route: Continue leads straight to sign in.
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      backgroundColor: _navy,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(gradient: AppColors.brandGradient),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, viewport) {
                final textScale = MediaQuery.textScalerOf(context).scale(1);
                final height = math.max(
                  viewport.maxHeight,
                  490.0 + math.max(0.0, textScale - 1) * 220,
                );

                return SingleChildScrollView(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: SizedBox(
                        height: height,
                        child: AnimatedBuilder(
                          animation: _intro,
                          builder: (context, _) {
                            final logo = _phase(0.02, 0.34);
                            final lettering = _phase(0.24, 0.58);
                            final position = _phase(
                              0.62,
                              1,
                              curve: Curves.easeInOutCubic,
                            );

                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                IgnorePointer(
                                  child: CustomPaint(
                                    painter: _LaunchGlow(
                                      progress: logo,
                                      lift: position,
                                    ),
                                  ),
                                ),
                                Align(
                                  alignment: Alignment(0, -0.22 * position),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 28,
                                    ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Opacity(
                                            opacity: logo,
                                            child: Transform.scale(
                                              scale: 0.68 + 0.32 * logo,
                                              child: const _BrandLogo(),
                                            ),
                                          ),
                                          const SizedBox(height: 20),
                                          Opacity(
                                            opacity: lettering,
                                            child: Transform.translate(
                                              offset: Offset(
                                                0,
                                                18 * (1 - lettering),
                                              ),
                                              child: const _Wordmark(),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 28,
                                  left: 28,
                                  right: 28,
                                  child: AnimatedSwitcher(
                                    duration: reduceMotion
                                        ? Duration.zero
                                        : const Duration(milliseconds: 340),
                                    switchInCurve: Curves.easeOutCubic,
                                    transitionBuilder: (child, animation) =>
                                        FadeTransition(
                                          opacity: animation,
                                          child: SlideTransition(
                                            position: Tween<Offset>(
                                              begin: const Offset(0, 0.25),
                                              end: Offset.zero,
                                            ).animate(animation),
                                            child: child,
                                          ),
                                        ),
                                    // There is no entry button until the
                                    // intro timeline has fully completed.
                                    child: _intro.isCompleted
                                        ? FilledButton(
                                            key: const ValueKey('continue'),
                                            onPressed: _continue,
                                            style: FilledButton.styleFrom(
                                              backgroundColor: Colors.white,
                                              foregroundColor: _blue,
                                              minimumSize: const Size(
                                                double.infinity,
                                                56,
                                              ),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 20,
                                                    vertical: 16,
                                                  ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      AppRadii.card,
                                                    ),
                                              ),
                                            ),
                                            child: const LocalizedText(
                                              'Continue with app',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          )
                                        : const SizedBox.shrink(
                                            key: ValueKey('intro-playing'),
                                          ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandLogo extends StatelessWidget {
  const _BrandLogo();

  @override
  Widget build(BuildContext context) => Container(
    width: 148,
    height: 148,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppRadii.panel),
      border: Border.all(color: const Color(0x5576DAFF)),
      boxShadow: const [
        BoxShadow(color: Color(0x4000BFFF), blurRadius: 42, spreadRadius: 4),
        BoxShadow(
          color: Color(0x6503092A),
          blurRadius: 28,
          offset: Offset(0, 11),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadii.panel),
      child: Image.asset(
        'assets/images/app_icon.png',
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
    ),
  );
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) => const Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: 'Stadi',
          style: TextStyle(color: Colors.white),
        ),
        TextSpan(
          text: 'Fix',
          style: TextStyle(color: AppColors.cyan),
        ),
      ],
    ),
    textAlign: TextAlign.center,
    style: TextStyle(
      fontSize: 40,
      fontWeight: FontWeight.w800,
      letterSpacing: -1.6,
    ),
  );
}

class _LaunchGlow extends CustomPainter {
  const _LaunchGlow({required this.progress, required this.lift});

  final double progress;
  final double lift;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * (0.5 - 0.11 * lift));
    final radius = math.min(size.width, size.height) * 0.26;
    final glowRadius = radius * (1.4 + 0.5 * progress);
    final glow = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x4000A3FF), Color(0x0000A3FF)],
      ).createShader(Rect.fromCircle(center: center, radius: glowRadius));
    canvas.drawCircle(center, glowRadius, glow);

    final ring = Paint()
      ..color = const Color(0x2479C6FF).withValues(alpha: 0.14 * progress)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final multiplier in [1.0, 1.45, 1.9]) {
      canvas.drawCircle(
        center,
        radius * multiplier * (0.72 + 0.28 * progress),
        ring,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LaunchGlow oldDelegate) =>
      progress != oldDelegate.progress || lift != oldDelegate.lift;
}
