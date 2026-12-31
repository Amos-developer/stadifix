import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../shared/localization/app_language.dart';

import '../../../../shared/theme/app_theme.dart';

/// Social sign-in affordances. OAuth is deliberately not connected in preview.
class SocialAuthButtons extends StatelessWidget {
  const SocialAuthButtons({
    super.key,
    this.enabled = true,
    this.keepAppearanceWhileDisabled = false,
  });

  final bool enabled;

  /// Password submission blocks social sign-in without implying either provider
  /// is loading. During a real lockout, retain the normal disabled treatment.
  final bool keepAppearanceWhileDisabled;

  void _showPreview(BuildContext context, String provider) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: LocalizedText(
            '$provider authentication is not connected yet.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadii.control),
    );
    final google = OutlinedButton.icon(
      key: const ValueKey('social-google'),
      onPressed: enabled ? () => _showPreview(context, 'Google') : null,
      icon: const SizedBox.square(
        dimension: 20,
        child: CustomPaint(painter: _GoogleMark()),
      ),
      label: const LocalizedText('Google'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.navy,
        backgroundColor: Colors.white,
        disabledBackgroundColor: keepAppearanceWhileDisabled
            ? Colors.white
            : null,
        disabledForegroundColor: keepAppearanceWhileDisabled
            ? AppColors.navy
            : null,
        side: const BorderSide(color: AppColors.outline),
        minimumSize: const Size(0, 50),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        shape: shape,
      ),
    );
    final apple = FilledButton.icon(
      key: const ValueKey('social-apple'),
      onPressed: enabled ? () => _showPreview(context, 'Apple') : null,
      icon: const Icon(Icons.apple, size: 24),
      label: const LocalizedText('Apple'),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.navy,
        disabledBackgroundColor: keepAppearanceWhileDisabled
            ? AppColors.navy
            : null,
        disabledForegroundColor: keepAppearanceWhileDisabled
            ? Colors.white
            : null,
        disabledIconColor: keepAppearanceWhileDisabled ? Colors.white : null,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 50),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        shape: shape,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Expanded(child: Divider(color: AppColors.outline)),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: LocalizedText(
                'Or continue with',
                style: TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ),
            Expanded(child: Divider(color: AppColors.outline)),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final scaled = MediaQuery.textScalerOf(context).scale(14);
            if (constraints.maxWidth < 240 || scaled > 19) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [google, const SizedBox(height: 8), apple],
              );
            }
            return Row(
              children: [
                Expanded(child: google),
                const SizedBox(width: 12),
                Expanded(child: apple),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// A compact four-color G mark, drawn locally without another package.
class _GoogleMark extends CustomPainter {
  const _GoogleMark();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final ring = Rect.fromCircle(center: const Offset(12, 12), radius: 8.7);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.3
      ..strokeCap = StrokeCap.butt;
    void arc(double start, double sweep, Color color) {
      canvas.drawArc(
        ring,
        start * math.pi / 180,
        sweep * math.pi / 180,
        false,
        paint..color = color,
      );
    }

    arc(194, 126, const Color(0xFFEA4335));
    arc(129, 65, const Color(0xFFFBBC05));
    arc(45, 84, const Color(0xFF34A853));
    arc(0, 45, const Color(0xFF4285F4));
    canvas.drawRect(
      const Rect.fromLTRB(12, 10.1, 22.85, 14.2),
      Paint()..color = const Color(0xFF4285F4),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GoogleMark oldDelegate) => false;
}
