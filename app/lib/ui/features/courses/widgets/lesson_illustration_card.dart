import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/math_course.dart';
import '../../../core/theme/mathdb_theme.dart';
import '../../../core/widgets/math_text.dart';

/// Renders a declarative [LessonIllustration] using themed native vector painting.
class LessonIllustrationCard extends StatelessWidget {
  const LessonIllustrationCard({super.key, required this.illustration});

  final LessonIllustration illustration;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final accent = context.brandAccent;
    final secondary = isDark ? const Color(0xFF7DD3FC) : const Color(0xFF0369A1);
    final highlight = isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309);
    final lineColor = context.borderColor;
    final textColor = context.inkColor;
    final mutedColor = context.secondaryTextColor;
    final surfaceBg = isDark ? const Color(0xFF141820) : const Color(0xFFF8FAFC);

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        border: Border.all(color: context.borderColor),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Icon(Icons.auto_graph_outlined, size: 18, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    illustration.title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: isDark ? 0.18 : 0.08),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    illustration.diagramType.replaceAll('_', ' ').toUpperCase(),
                    style: mathDbMonoStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Container(
            width: double.infinity,
            height: 240,
            color: surfaceBg,
            padding: const EdgeInsets.all(12),
            child: CustomPaint(
              painter: _IllustrationPainter(
                illustration: illustration,
                accent: accent,
                secondary: secondary,
                highlight: highlight,
                lineColor: lineColor,
                textColor: textColor,
                mutedColor: mutedColor,
                cardBg: context.surfaceColor,
              ),
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MathText(
                  illustration.caption,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: mutedColor,
                        height: 1.45,
                      ),
                ),
                if (illustration.annotations.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final note in illustration.annotations)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            border: Border.all(color: context.borderColor),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: MathText(
                            note,
                            style: mathDbMonoStyle(
                              fontSize: 10.5,
                              color: textColor,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _IllustrationPainter extends CustomPainter {
  _IllustrationPainter({
    required this.illustration,
    required this.accent,
    required this.secondary,
    required this.highlight,
    required this.lineColor,
    required this.textColor,
    required this.mutedColor,
    required this.cardBg,
  });

  final LessonIllustration illustration;
  final Color accent;
  final Color secondary;
  final Color highlight;
  final Color lineColor;
  final Color textColor;
  final Color mutedColor;
  final Color cardBg;

  @override
  void paint(Canvas canvas, Size size) {
    switch (illustration.diagramType) {
      case 'number_line':
        _paintNumberLine(canvas, size);
      case 'function_plot':
        _paintFunctionPlot(canvas, size);
      case 'step_ladder':
        _paintStepLadder(canvas, size);
      case 'commutative_flow':
      case 'concept_graph':
      case 'geometric_sketch':
      default:
        if (illustration.nodes.isNotEmpty) {
          _paintNodeGraph(canvas, size);
        } else if (illustration.series.isNotEmpty) {
          _paintFunctionPlot(canvas, size);
        } else if (illustration.points.isNotEmpty) {
          _paintNumberLine(canvas, size);
        }
    }
  }

  void _paintNumberLine(Canvas canvas, Size size) {
    final pts = illustration.points;
    final y = size.height * 0.56;
    const padX = 36.0;
    final x0 = padX;
    final x1 = size.width - padX;

    final axisPaint = Paint()
      ..color = textColor.withValues(alpha: 0.7)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(x0, y), Offset(x1, y), axisPaint);

    // Arrowheads
    canvas.drawLine(Offset(x0, y), Offset(x0 + 8, y - 5), axisPaint);
    canvas.drawLine(Offset(x0, y), Offset(x0 + 8, y + 5), axisPaint);
    canvas.drawLine(Offset(x1, y), Offset(x1 - 8, y - 5), axisPaint);
    canvas.drawLine(Offset(x1, y), Offset(x1 - 8, y + 5), axisPaint);

    if (pts.isEmpty) return;
    double minX = pts.map((p) => p.x).reduce(math.min);
    double maxX = pts.map((p) => p.x).reduce(math.max);
    if ((maxX - minX).abs() < 1e-9) {
      minX -= 1;
      maxX += 1;
    }

    for (var i = 0; i < pts.length; i++) {
      final p = pts[i];
      final t = (p.x - minX) / (maxX - minX);
      final px = x0 + 20 + t * (x1 - x0 - 40);
      final color = p.highlight ? highlight : accent;
      canvas.drawLine(
        Offset(px, y - 10),
        Offset(px, y + 10),
        Paint()
          ..color = color
          ..strokeWidth = 2,
      );
      canvas.drawCircle(
        Offset(px, y),
        p.highlight ? 6.5 : 5,
        Paint()..color = color,
      );
      final above = i.isEven;
      _drawText(
        canvas,
        p.label,
        Offset(px, above ? y - 28 : y + 26),
        color: p.highlight ? highlight : textColor,
        fontSize: 11,
        bold: p.highlight,
        maxWidth: 110,
      );
      _drawText(
        canvas,
        _fmtNum(p.x),
        Offset(px, above ? y + 20 : y - 22),
        color: mutedColor,
        fontSize: 9.5,
      );
    }
  }

  void _paintFunctionPlot(Canvas canvas, Size size) {
    final series = illustration.series;
    final pts = illustration.points;
    final allX = <double>[];
    final allY = <double>[];
    for (final s in series) {
      for (final p in s.points) {
        allX.add(p.$1);
        allY.add(p.$2);
      }
    }
    for (final p in pts) {
      allX.add(p.x);
      if (p.y != null) allY.add(p.y!);
    }
    if (allX.isEmpty || allY.isEmpty) {
      _paintNodeGraph(canvas, size);
      return;
    }

    double minX = allX.reduce(math.min);
    double maxX = allX.reduce(math.max);
    double minY = allY.reduce(math.min);
    double maxY = allY.reduce(math.max);
    if ((maxX - minX).abs() < 1e-9) {
      minX -= 1;
      maxX += 1;
    }
    if ((maxY - minY).abs() < 1e-9) {
      minY -= 1;
      maxY += 1;
    }

    const left = 44.0;
    const top = 22.0;
    final right = size.width - 20.0;
    final bottom = size.height - 28.0;

    Offset mapPt(double x, double y) {
      final sx = left + ((x - minX) / (maxX - minX)) * (right - left);
      final sy = bottom - ((y - minY) / (maxY - minY)) * (bottom - top);
      return Offset(sx, sy);
    }

    // Subtle grid
    final gridPaint = Paint()
      ..color = lineColor.withValues(alpha: 0.5)
      ..strokeWidth = 1;
    for (var i = 0; i <= 4; i++) {
      final gy = top + (bottom - top) * (i / 4);
      canvas.drawLine(Offset(left, gy), Offset(right, gy), gridPaint);
      final gx = left + (right - left) * (i / 4);
      canvas.drawLine(Offset(gx, top), Offset(gx, bottom), gridPaint);
    }

    // Axes
    final axisPaint = Paint()
      ..color = textColor.withValues(alpha: 0.65)
      ..strokeWidth = 1.5;
    canvas.drawLine(Offset(left, bottom), Offset(right, bottom), axisPaint);
    canvas.drawLine(Offset(left, top), Offset(left, bottom), axisPaint);

    // Axis ticks
    _drawText(canvas, _fmtNum(minX), Offset(left, bottom + 12),
        color: mutedColor, fontSize: 9.5);
    _drawText(canvas, _fmtNum(maxX), Offset(right - 10, bottom + 12),
        color: mutedColor, fontSize: 9.5);
    _drawText(canvas, _fmtNum(maxY), Offset(left - 22, top + 2),
        color: mutedColor, fontSize: 9.5);
    _drawText(canvas, _fmtNum(minY), Offset(left - 22, bottom - 2),
        color: mutedColor, fontSize: 9.5);

    final palette = [accent, secondary, highlight];
    for (var si = 0; si < series.length; si++) {
      final s = series[si];
      if (s.points.length < 2) continue;
      final path = Path();
      final first = mapPt(s.points[0].$1, s.points[0].$2);
      path.moveTo(first.dx, first.dy);
      for (var i = 1; i < s.points.length; i++) {
        final pt = mapPt(s.points[i].$1, s.points[i].$2);
        path.lineTo(pt.dx, pt.dy);
      }
      final col = palette[si % palette.length];
      canvas.drawPath(
        path,
        Paint()
          ..color = col
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
      _drawText(
        canvas,
        s.label,
        Offset(left + 72.0 + si * 110.0, top - 10),
        color: col,
        fontSize: 10,
        bold: true,
        maxWidth: 110,
      );
    }

    for (final p in pts) {
      if (p.y == null) continue;
      final c = mapPt(p.x, p.y!);
      final col = p.highlight ? highlight : accent;
      canvas.drawCircle(c, p.highlight ? 5.5 : 4, Paint()..color = col);
      _drawText(
        canvas,
        p.label,
        Offset(c.dx, c.dy - 14),
        color: col,
        fontSize: 10,
        bold: p.highlight,
        maxWidth: 90,
      );
    }
  }

  void _paintStepLadder(Canvas canvas, Size size) {
    final nodes = illustration.nodes;
    if (nodes.isEmpty) return;
    final n = nodes.length;
    const padX = 24.0;
    const padY = 20.0;
    final stepW = (size.width - padX * 2) / n;
    final usableH = size.height - padY * 2 - 24;

    Offset? prevCenter;
    for (var i = 0; i < n; i++) {
      final node = nodes[i];
      final frac = n == 1 ? 0.5 : i / (n - 1);
      final cx = padX + stepW * i + stepW / 2;
      final cy = (size.height - padY - 26) - frac * usableH;
      final w = math.min(stepW - 10, 148.0);
      final h = 44.0;
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy), width: w, height: h),
        const Radius.circular(6),
      );

      if (prevCenter != null) {
        _drawArrow(
          canvas,
          Offset(prevCenter.dx + w * 0.25, prevCenter.dy - 12),
          Offset(cx - w * 0.25, cy + 12),
          accent.withValues(alpha: 0.65),
          dashed: false,
        );
      }

      canvas.drawRRect(rect, Paint()..color = cardBg);
      canvas.drawRRect(
        rect,
        Paint()
          ..color = node.highlight ? highlight : accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = node.highlight ? 2.2 : 1.4,
      );
      _drawText(
        canvas,
        node.label,
        Offset(cx, cy - (node.sublabel != null ? 6 : 0)),
        color: textColor,
        fontSize: 10.5,
        bold: true,
        maxWidth: w - 10,
      );
      if (node.sublabel != null) {
        _drawText(
          canvas,
          node.sublabel!,
          Offset(cx, cy + 10),
          color: mutedColor,
          fontSize: 9,
          maxWidth: w - 10,
        );
      }
      prevCenter = Offset(cx, cy);
    }
  }

  void _paintNodeGraph(Canvas canvas, Size size) {
    final nodes = illustration.nodes;
    if (nodes.isEmpty) return;

    final positions = <String, Offset>{};
    const padX = 56.0;
    const padY = 34.0;
    final usableW = math.max(10.0, size.width - padX * 2);
    final usableH = math.max(10.0, size.height - padY * 2);

    for (var i = 0; i < nodes.length; i++) {
      final node = nodes[i];
      double nx;
      double ny;
      if (node.x != null && node.y != null) {
        nx = node.x!.clamp(0.0, 1.0);
        ny = node.y!.clamp(0.0, 1.0);
      } else {
        nx = nodes.length == 1 ? 0.5 : i / (nodes.length - 1);
        ny = i.isEven ? 0.35 : 0.65;
      }
      positions[node.id] = Offset(padX + nx * usableW, padY + ny * usableH);
    }

    for (final edge in illustration.edges) {
      final p1 = positions[edge.from];
      final p2 = positions[edge.to];
      if (p1 == null || p2 == null) continue;
      final col = edge.style == 'dashed' ? mutedColor : accent.withValues(alpha: 0.72);
      _drawArrow(canvas, p1, p2, col, dashed: edge.style == 'dashed');
      if (edge.label != null && edge.label!.isNotEmpty) {
        final mid = Offset((p1.dx + p2.dx) / 2, (p1.dy + p2.dy) / 2 - 10);
        _drawText(canvas, edge.label!, mid,
            color: mutedColor, fontSize: 9.5, maxWidth: 100);
      }
    }

    for (final node in nodes) {
      final c = positions[node.id]!;
      final w = math.min(136.0, math.max(82.0, node.label.length * 6.8 + 18));
      final h = node.sublabel != null ? 44.0 : 32.0;
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: c, width: w, height: h),
        const Radius.circular(6),
      );
      canvas.drawRRect(rect, Paint()..color = cardBg);
      canvas.drawRRect(
        rect,
        Paint()
          ..color = node.highlight ? highlight : lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = node.highlight ? 2.2 : 1.3,
      );
      _drawText(
        canvas,
        node.label,
        Offset(c.dx, c.dy - (node.sublabel != null ? 7 : 0)),
        color: node.highlight ? highlight : textColor,
        fontSize: 10.5,
        bold: true,
        maxWidth: w - 10,
      );
      if (node.sublabel != null) {
        _drawText(
          canvas,
          node.sublabel!,
          Offset(c.dx, c.dy + 9),
          color: mutedColor,
          fontSize: 8.8,
          maxWidth: w - 10,
        );
      }
    }
  }

  void _drawArrow(
    Canvas canvas,
    Offset from,
    Offset to,
    Color color, {
    required bool dashed,
  }) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final dx = to.dx - from.dx;
    final dy = to.dy - from.dy;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 12) return;
    final ux = dx / len;
    final uy = dy / len;
    final start = Offset(from.dx + ux * 16, from.dy + uy * 12);
    final end = Offset(to.dx - ux * 18, to.dy - uy * 14);

    if (dashed) {
      const dashLen = 5.0;
      const gapLen = 4.0;
      final total = (end - start).distance;
      var d = 0.0;
      while (d < total) {
        final d2 = math.min(d + dashLen, total);
        canvas.drawLine(
          Offset(start.dx + ux * d, start.dy + uy * d),
          Offset(start.dx + ux * d2, start.dy + uy * d2),
          paint,
        );
        d += dashLen + gapLen;
      }
    } else {
      canvas.drawLine(start, end, paint);
    }

    // Arrowhead
    final angle = math.atan2(dy, dx);
    const arrowSize = 6.5;
    final pA = Offset(
      end.dx - arrowSize * math.cos(angle - 0.5),
      end.dy - arrowSize * math.sin(angle - 0.5),
    );
    final pB = Offset(
      end.dx - arrowSize * math.cos(angle + 0.5),
      end.dy - arrowSize * math.sin(angle + 0.5),
    );
    canvas.drawLine(end, pA, paint);
    canvas.drawLine(end, pB, paint);
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset center, {
    required Color color,
    required double fontSize,
    bool bold = false,
    double maxWidth = 140,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          height: 1.15,
        ),
      ),
      textAlign: TextAlign.center,
      maxLines: 2,
      ellipsis: '…',
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    tp.paint(canvas, Offset(center.dx - tp.width / 2, center.dy - tp.height / 2));
  }

  String _fmtNum(double v) {
    if ((v - v.roundToDouble()).abs() < 1e-6) return v.round().toString();
    return v.toStringAsFixed(1);
  }

  @override
  bool shouldRepaint(covariant _IllustrationPainter oldDelegate) =>
      oldDelegate.illustration != illustration ||
      oldDelegate.accent != accent ||
      oldDelegate.textColor != textColor;
}
