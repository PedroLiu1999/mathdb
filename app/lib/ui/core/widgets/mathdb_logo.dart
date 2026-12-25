import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Official MathDB Bridge M SVG logo renderer.
/// Uses the vector master SVG paths, never live text for the wordmark.
class MathDbLogo extends StatelessWidget {
  const MathDbLogo.horizontal({
    super.key,
    this.width = 148,
    this.includeClearSpace = true,
  })  : _isSymbol = false,
        size = null;

  const MathDbLogo.symbol({
    super.key,
    this.size = 32,
    this.includeClearSpace = false,
  })  : _isSymbol = true,
        width = null;

  final bool _isSymbol;
  final double? width;
  final double? size;
  final bool includeClearSpace;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (_isSymbol) {
      final resolvedSize = (size ?? 32).clamp(16.0, 512.0);
      // Use the small-size cut at 16 to 32 px per BRAND-GUIDELINES.md.
      final asset = isDark
          ? 'assets/logo/mathdb-symbol-on-dark.svg'
          : (resolvedSize <= 32
              ? 'assets/logo/mathdb-symbol-small.svg'
              : 'assets/logo/mathdb-symbol-color.svg');
      // 1 × Q clear space: Q = 44 / 256 of symbol size.
      final pad = includeClearSpace ? resolvedSize * (44 / 256) : 0.0;
      return Padding(
        padding: EdgeInsets.all(pad),
        child: SvgPicture.asset(
          asset,
          width: resolvedSize,
          height: resolvedSize,
          semanticsLabel: 'MathDB',
        ),
      );
    }

    // Horizontal lockup minimum width is 96 px per BRAND-GUIDELINES.md.
    final resolvedWidth = (width ?? 148).clamp(96.0, 640.0);
    final resolvedHeight = resolvedWidth * (256 / 880);
    final asset = isDark
        ? 'assets/logo/mathdb-horizontal-on-dark.svg'
        : 'assets/logo/mathdb-horizontal-color.svg';
    final pad = includeClearSpace ? resolvedHeight * (33 / 256) : 0.0;

    return Padding(
      padding: EdgeInsets.all(pad),
      child: SvgPicture.asset(
        asset,
        width: resolvedWidth,
        height: resolvedHeight,
        semanticsLabel: 'MathDB',
      ),
    );
  }
}

/// Proof Vermilion Halmos Q.E.D. square (`■`).
class QedSquare extends StatelessWidget {
  const QedSquare({super.key, this.size = 8, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolved = color ??
        (isDark ? const Color(0xFFE05A3F) : const Color(0xFFC84B31));
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: resolved,
          borderRadius: BorderRadius.circular(1),
        ),
      ),
    );
  }
}
