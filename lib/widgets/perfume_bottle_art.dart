import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../models/perfume.dart';
import '../theme/app_theme.dart';
import 'platform_image_stub.dart'
    if (dart.library.io) 'platform_image_io.dart' as platform_img;

class PerfumeBottleArt extends StatelessWidget {
  final Perfume perfume;
  final double height;
  final double width;
  final double borderRadius;

  const PerfumeBottleArt({
    super.key,
    required this.perfume,
    this.height = 130,
    this.width = 100,
    this.borderRadius = 16,
  });

  @override
  Widget build(BuildContext context) {
    final path = perfume.imagePath;
    if (path != null && path.isNotEmpty) {
      if (kIsWeb || path.startsWith('http') || path.startsWith('data:') || path.startsWith('blob:')) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Image.network(
            path,
            width: width,
            height: height,
            fit: BoxFit.cover,
            headers: kIsWeb ? null : const {'User-Agent': 'Mozilla/5.0'},
            errorBuilder: (_, __, ___) => _buildSilhouette(context),
          ),
        );
      }
      final fileWidget = platform_img.buildLocalFileImage(
        path,
        width: width,
        height: height,
        borderRadius: borderRadius,
      );
      if (fileWidget != null) return fileWidget;
    }

    return _buildSilhouette(context);
  }

  Widget _buildSilhouette(BuildContext context) {
    final primaryColor = AppColors.accordColor(perfume.primaryAccord);
    final secondaryColor = perfume.accords.length > 1
        ? AppColors.accordColor(perfume.accords[1].name)
        : AppColors.gold;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            primaryColor.withValues(alpha: isDark ? 0.24 : 0.16),
            secondaryColor.withValues(alpha: isDark ? 0.14 : 0.08),
          ],
        ),
      ),
      child: Center(
        child: CustomPaint(
          size: Size(width * 0.62, height * 0.80),
          painter: _BottleSilhouettePainter(
            liquidColor: primaryColor,
            accentColor: AppColors.gold,
            isDark: isDark,
            fillLevel: perfume.fillLevel,
            monogram: perfume.brand.isNotEmpty
                ? perfume.brand.trim().substring(0, 1).toUpperCase()
                : 'S',
          ),
        ),
      ),
    );
  }
}

class _BottleSilhouettePainter extends CustomPainter {
  final Color liquidColor;
  final Color accentColor;
  final bool isDark;
  final double fillLevel;
  final String monogram;

  _BottleSilhouettePainter({
    required this.liquidColor,
    required this.accentColor,
    required this.isDark,
    required this.fillLevel,
    required this.monogram,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final capRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.34, h * 0.02, w * 0.32, h * 0.17),
      const Radius.circular(4),
    );
    final capPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          accentColor.withValues(alpha: 0.78),
          const Color(0xFFF3DFB3),
          accentColor,
        ],
      ).createShader(capRect.outerRect);
    canvas.drawRRect(capRect, capPaint);

    final neckRect = Rect.fromLTWH(w * 0.40, h * 0.19, w * 0.20, h * 0.07);
    canvas.drawRect(neckRect, Paint()..color = accentColor.withValues(alpha: 0.92));

    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.10, h * 0.26, w * 0.80, h * 0.70),
      const Radius.circular(10),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..color = isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.72),
    );

    final clampedFill = fillLevel.clamp(0.05, 1.0);
    final maxLiquidH = h * 0.54;
    final actualLiquidH = maxLiquidH * clampedFill;
    final liquidBottom = h * 0.90;
    final liquidTop = liquidBottom - actualLiquidH;
    final liquidRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.15, liquidTop, w * 0.70, actualLiquidH),
      const Radius.circular(6),
    );
    final liquidPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          liquidColor.withValues(alpha: 0.65),
          liquidColor.withValues(alpha: 0.92),
        ],
      ).createShader(liquidRect.outerRect);
    canvas.drawRRect(liquidRect, liquidPaint);

    final labelRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.24, h * 0.46, w * 0.52, h * 0.32),
      const Radius.circular(3),
    );
    canvas.drawRRect(
      labelRect,
      Paint()..color = isDark ? const Color(0xFF1F1A17) : const Color(0xFFFFFCF7),
    );
    canvas.drawRRect(
      labelRect,
      Paint()
        ..color = accentColor.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9,
    );

    final textPainter = TextPainter(
      text: TextSpan(
        text: monogram,
        style: TextStyle(
          color: isDark ? const Color(0xFFEBD9B7) : const Color(0xFF231B15),
          fontSize: w * 0.24,
          fontWeight: FontWeight.w700,
          fontFamily: 'serif',
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(
      canvas,
      Offset(w * 0.5 - textPainter.width / 2, h * 0.62 - textPainter.height / 2),
    );

    final shineRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.16, h * 0.30, w * 0.06, h * 0.58),
      const Radius.circular(4),
    );
    canvas.drawRRect(
      shineRect,
      Paint()..color = Colors.white.withValues(alpha: isDark ? 0.16 : 0.45),
    );

    canvas.drawRRect(
      bodyRect,
      Paint()
        ..color = isDark
            ? Colors.white.withValues(alpha: 0.22)
            : const Color(0xFF231B15).withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _BottleSilhouettePainter oldDelegate) =>
      oldDelegate.liquidColor != liquidColor ||
      oldDelegate.isDark != isDark ||
      oldDelegate.fillLevel != fillLevel ||
      oldDelegate.monogram != monogram;
}
