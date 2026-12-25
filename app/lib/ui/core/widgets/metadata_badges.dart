import 'package:material_ui/material_ui.dart';

import '../theme/mathdb_theme.dart';
import 'mathdb_logo.dart';

/// Compact 2-letter MSC2020 domain code badge (`lo`, `nt`, `ag`, ...).
class FieldCodeBadge extends StatelessWidget {
  const FieldCodeBadge({
    super.key,
    required this.code,
    this.highlighted = false,
  });

  final String code;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final bg = highlighted
        ? context.brandAccent
        : (context.isDark ? MathDbColors.darkElevated : MathDbColors.scholarlyInk);
    final fg = MathDbColors.pureWhite;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        code.toLowerCase(),
        style: mathDbMonoStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: fg,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

/// Flat pill badge for status, entry type, education level, or origin.
class MetadataPill extends StatelessWidget {
  const MetadataPill({
    super.key,
    required this.label,
    this.accent = false,
    this.mono = false,
    this.leadingQed = false,
  });

  final String label;
  final bool accent;
  final bool mono;
  final bool leadingQed;

  @override
  Widget build(BuildContext context) {
    final fg = accent ? context.brandAccent : context.secondaryTextColor;
    final bg = accent
        ? context.brandAccent.withValues(alpha: context.isDark ? 0.16 : 0.09)
        : context.subtleSurfaceColor;
    final border = accent
        ? context.brandAccent.withValues(alpha: 0.35)
        : context.borderColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leadingQed) ...[
            const QedSquare(size: 6),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: mono
                  ? mathDbMonoStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w500,
                      color: fg,
                    )
                  : Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: fg,
                        fontWeight: accent ? FontWeight.w600 : FontWeight.w500,
                        letterSpacing: 0.2,
                      ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Formats snake_case enum tokens into readable labels.
String humanizeToken(String token) {
  if (token.isEmpty) return token;
  return token
      .split('_')
      .where((p) => p.isNotEmpty)
      .map((p) => '${p[0].toUpperCase()}${p.substring(1)}')
      .join(' ');
}
