import 'package:material_ui/material_ui.dart';

import '../../../core/theme/mathdb_theme.dart';
import '../../../core/widgets/math_text.dart';

/// Renders course/lesson prose supporting `**bold**`, `*italic*`, `` `code` ``,
/// paragraph breaks, and inline/display math via [MathText].
class LessonRichText extends StatelessWidget {
  const LessonRichText(
    this.text, {
    super.key,
    this.style,
  });

  final String text;
  final TextStyle? style;

  static final _inlinePattern = RegExp(
    r'(\$\$[\s\S]+?\$\$|\$[^$]+?\$|\*\*[^*]+?\*\*|\*[^*\n]+?\*|`[^`\n]+?`)',
  );

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? DefaultTextStyle.of(context).style;
    final normalized = text.replaceAll(r'\gcd', 'gcd').replaceAll(r'\lcm', 'lcm');
    final paragraphs = normalized.split(RegExp(r'\n\s*\n'));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < paragraphs.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildParagraph(context, paragraphs[i].trim(), baseStyle),
        ],
      ],
    );
  }

  Widget _buildParagraph(
    BuildContext context,
    String paragraph,
    TextStyle baseStyle,
  ) {
    if (paragraph.startsWith(r'$$') &&
        paragraph.endsWith(r'$$') &&
        paragraph.length > 4) {
      return MathText(paragraph, style: baseStyle);
    }

    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final match in _inlinePattern.allMatches(paragraph)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: paragraph.substring(cursor, match.start)));
      }
      final token = match.group(0)!;
      if (token.startsWith(r'$$') || token.startsWith(r'$')) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: MathText(token, style: baseStyle),
          ),
        );
      } else if (token.startsWith('**') && token.endsWith('**')) {
        spans.add(
          TextSpan(
            text: token.substring(2, token.length - 2),
            style: baseStyle.copyWith(fontWeight: FontWeight.w700),
          ),
        );
      } else if (token.startsWith('*') && token.endsWith('*')) {
        spans.add(
          TextSpan(
            text: token.substring(1, token.length - 1),
            style: baseStyle.copyWith(fontStyle: FontStyle.italic),
          ),
        );
      } else if (token.startsWith('`') && token.endsWith('`')) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: context.subtleSurfaceColor,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: context.borderColor),
              ),
              child: Text(
                token.substring(1, token.length - 1),
                style: mathDbMonoStyle(
                  fontSize: (baseStyle.fontSize ?? 14) * 0.85,
                  color: context.inkColor,
                ),
              ),
            ),
          ),
        );
      }
      cursor = match.end;
    }

    if (cursor < paragraph.length) {
      spans.add(TextSpan(text: paragraph.substring(cursor)));
    }

    return Text.rich(
      TextSpan(style: baseStyle, children: spans),
    );
  }
}
