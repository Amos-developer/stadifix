import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../shared/localization/app_language.dart';

import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/language_button.dart';

/// The shared StadiFix authentication shell keeps both forms visually aligned.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.compact = false,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.brandGradient),
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, viewport) {
              final scale = MediaQuery.textScalerOf(context).scale(1);
              final preferredHeaderHeight =
                  math.max(
                    compact ? 170.0 : 188.0,
                    math.min(
                      compact ? 220.0 : 260.0,
                      viewport.maxHeight * 0.28,
                    ),
                  ) +
                  math.max(0.0, scale - 1) * 125;
              // Keep long translated recovery titles readable on narrow phones.
              final textWidth = math.max(
                1.0,
                math.min(480.0, viewport.maxWidth) - 48,
              );
              double measuredHeight(String value, TextStyle style) {
                final painter = TextPainter(
                  text: TextSpan(text: context.tr(value), style: style),
                  textDirection: Directionality.of(context),
                  textScaler: MediaQuery.textScalerOf(context),
                )..layout(maxWidth: textWidth);
                final height = painter.height;
                painter.dispose();
                return height;
              }

              final headerHeight = math.max(
                preferredHeaderHeight,
                100 +
                    measuredHeight(
                      title,
                      const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ) +
                    measuredHeight(
                      subtitle,
                      const TextStyle(fontSize: 14, height: 1.35),
                    ),
              );
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _AuthHeader(
                          height: headerHeight,
                          title: title,
                          subtitle: subtitle,
                        ),
                        Container(
                          constraints: BoxConstraints(
                            minHeight: math.max(
                              0,
                              viewport.maxHeight - headerHeight,
                            ),
                          ),
                          padding: EdgeInsets.fromLTRB(
                            24,
                            24,
                            24,
                            18 + safeBottom,
                          ),
                          decoration: const BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(AppRadii.panel),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x2203092A),
                                blurRadius: 26,
                                offset: Offset(0, -8),
                              ),
                            ],
                          ),
                          child: child,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _AuthHeader extends StatelessWidget {
  const _AuthHeader({
    required this.height,
    required this.title,
    required this.subtitle,
  });

  final double height;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Stack(
      fit: StackFit.expand,
      children: [
        const ClipRect(
          child: IgnorePointer(child: CustomPaint(painter: _HeaderArtwork())),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  if (Navigator.of(context).canPop())
                    IconButton(
                      tooltip: context.tr('Back'),
                      onPressed: () => Navigator.of(context).maybePop(),
                      color: Colors.white,
                      icon: const Icon(Icons.arrow_back_rounded, size: 23),
                    ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.small),
                    child: Image.asset(
                      'assets/images/app_icon.png',
                      width: 38,
                      height: 38,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text.rich(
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
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                      ),
                    ),
                  ),
                  const LanguageButton(color: Colors.white),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LocalizedText(
                    title,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.7,
                      height: 1.15,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  LocalizedText(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      color: Color(0xFFDAE9FF),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

InputDecoration authFieldDecoration(
  String label, {
  String? hint,
  Widget? suffix,
}) {
  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadii.control),
    borderSide: const BorderSide(color: AppColors.outline),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: const TextStyle(color: AppColors.muted),
    floatingLabelStyle: const TextStyle(color: AppColors.primary),
    suffixIcon: suffix,
    filled: true,
    fillColor: AppColors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    border: outline,
    enabledBorder: outline,
    focusedBorder: outline.copyWith(
      borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
    ),
  );
}

ButtonStyle authPrimaryButtonStyle() => FilledButton.styleFrom(
  backgroundColor: AppColors.primary,
  foregroundColor: Colors.white,
  minimumSize: const Size(double.infinity, 52),
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadii.control),
  ),
);

class AuthPageLink extends StatelessWidget {
  const AuthPageLink({
    super.key,
    required this.prompt,
    required this.action,
    required this.onPressed,
  });

  final String prompt;
  final String action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      LocalizedText(
        prompt,
        style: const TextStyle(fontSize: 13, color: AppColors.muted),
      ),
      TextButton(
        onPressed: onPressed,
        child: LocalizedText(
          action,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ),
    ],
  );
}

// A quiet, abstract shield motif reflects the existing StadiFix icon.
class _HeaderArtwork extends CustomPainter {
  const _HeaderArtwork();

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) * 1.15;
    final paint = Paint()
      ..color = const Color(0x3379C6FF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 23
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.translate(size.width * 0.70, -size.height * 0.24);
    canvas.rotate(-0.22);
    final shield = Path()
      ..moveTo(0, scale * -0.18)
      ..lineTo(scale * 0.43, 0)
      ..lineTo(scale * 0.43, scale * 0.38)
      ..quadraticBezierTo(scale * 0.36, scale * 0.65, 0, scale * 0.80)
      ..quadraticBezierTo(
        -scale * 0.36,
        scale * 0.65,
        -scale * 0.43,
        scale * 0.38,
      )
      ..lineTo(-scale * 0.43, 0)
      ..close();
    canvas.drawPath(shield, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _HeaderArtwork oldDelegate) => false;
}
