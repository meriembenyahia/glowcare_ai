import 'dart:math' as math;
import 'dart:ui' show ParagraphBuilder, ParagraphConstraints;

import 'package:flutter/material.dart';

/// Lightweight, dependency-free charts for the admin dashboard.
///
/// Every chart only draws the values it is given — no sample or placeholder
/// data is generated here.

class LineSeries {
  final String label;
  final List<double> values;
  final Color color;

  const LineSeries({
    required this.label,
    required this.values,
    required this.color,
  });
}

class SmoothLineChart extends StatelessWidget {
  final List<LineSeries> series;
  final List<String> xLabels;
  final double height;
  final String Function(double value)? formatValue;

  const SmoothLineChart({
    super.key,
    required this.series,
    required this.xLabels,
    this.height = 240,
    this.formatValue,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _LinePainter(
          series: series,
          xLabels: xLabels,
          gridColor: colors.outline.withValues(alpha: 0.14),
          labelColor: colors.onSurface.withValues(alpha: 0.5),
          lineColors: series.map((s) => s.color).toList(),
          formatValue: formatValue,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<LineSeries> series;
  final List<String> xLabels;
  final Color gridColor;
  final Color labelColor;
  final List<Color> lineColors;
  final String Function(double value)? formatValue;

  _LinePainter({
    required this.series,
    required this.xLabels,
    required this.gridColor,
    required this.labelColor,
    required this.lineColors,
    this.formatValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const left = 52.0;
    const right = 14.0;
    const top = 12.0;
    const bottom = 30.0;
    final chartW = math.max(1.0, size.width - left - right);
    final chartH = math.max(1.0, size.height - top - bottom);

    final allValues = series.expand((s) => s.values).toList();
    final rawMax = allValues.isEmpty ? 0.0 : allValues.reduce(math.max);
    final maxValue = rawMax <= 0 ? 1.0 : rawMax * 1.12;
    final count = xLabels.isEmpty
        ? 0
        : xLabels.length;

    // Horizontal grid + value labels.
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    final labelStyle = TextStyle(
      color: labelColor,
      fontSize: 9,
      fontFamily: 'Roboto',
    );
    for (var i = 0; i <= 4; i++) {
      final y = top + chartH * i / 4;
      canvas.drawLine(Offset(left, y), Offset(left + chartW, y), gridPaint);
      final value = maxValue * (1 - i / 4);
      final text = formatValue?.call(value) ?? value.toStringAsFixed(0);
      _drawText(canvas, text, Offset(4, y - 6), labelStyle);
    }

    if (count == 0) return;

    // Month labels (every other one when space is tight).
    final step = chartW / math.max(1, count - 1);
    final labelEvery = chartW / count < 46 ? 2 : 1;
    for (var i = 0; i < count; i += labelEvery) {
      final x = left + step * i;
      _drawText(
        canvas,
        xLabels[i],
        Offset(x - 10, top + chartH + 10),
        labelStyle,
      );
    }

    for (var s = 0; s < series.length; s++) {
      final values = series[s].values;
      if (values.isEmpty) continue;
      final points = <Offset>[];
      for (var i = 0; i < values.length; i++) {
        final x = left + step * i;
        final y = top + chartH * (1 - (values[i] / maxValue).clamp(0.0, 1.0));
        points.add(Offset(x, y));
      }

      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 0; i < points.length - 1; i++) {
        final p1 = points[i];
        final p2 = points[i + 1];
        final dx = (p2.dx - p1.dx) / 3;
        path.cubicTo(p1.dx + dx, p1.dy, p2.dx - dx, p2.dy, p2.dx, p2.dy);
      }

      final color = lineColors[s % lineColors.length];
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );

      final dotPaint = Paint()..color = color;
      final dotInner = Paint()..color = Colors.white;
      for (final point in points) {
        canvas.drawCircle(point, 3.6, dotPaint);
        canvas.drawCircle(point, 1.6, dotInner);
      }
    }
  }

  @override
  bool shouldRepaint(_LinePainter oldDelegate) =>
      oldDelegate.series != series ||
      oldDelegate.xLabels != xLabels ||
      oldDelegate.lineColors != lineColors;
}

class BarDatum {
  final String label;
  final double value;
  final Color color;

  const BarDatum({required this.label, required this.value, required this.color});
}

class VerticalBarChart extends StatelessWidget {
  final List<BarDatum> data;
  final double height;
  final String Function(double value)? formatValue;

  const VerticalBarChart({
    super.key,
    required this.data,
    this.height = 220,
    this.formatValue,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _BarPainter(
          data: data,
          gridColor: colors.outline.withValues(alpha: 0.14),
          labelColor: colors.onSurface.withValues(alpha: 0.55),
          formatValue: formatValue,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  final List<BarDatum> data;
  final Color gridColor;
  final Color labelColor;
  final String Function(double value)? formatValue;

  _BarPainter({
    required this.data,
    required this.gridColor,
    required this.labelColor,
    this.formatValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const left = 8.0;
    const right = 8.0;
    const top = 16.0;
    const bottom = 32.0;
    final chartW = math.max(1.0, size.width - left - right);
    final chartH = math.max(1.0, size.height - top - bottom);
    final maxValue = data.isEmpty
        ? 1.0
        : ((data.map((d) => d.value).reduce(math.max) * 1.15)
            .clamp(1.0, double.infinity)
            .toDouble());

    final gridPaint = Paint()..color = gridColor..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = top + chartH * i / 3;
      canvas.drawLine(Offset(left, y), Offset(left + chartW, y), gridPaint);
    }

    if (data.isEmpty) return;

    final slot = chartW / data.length;
    final barWidth = math.min(34.0, slot * 0.58);
    final labelStyle = TextStyle(color: labelColor, fontSize: 9);

    for (var i = 0; i < data.length; i++) {
      final item = data[i];
      final barH = chartH * (item.value / maxValue).clamp(0.0, 1.0);
      final x = left + slot * i + (slot - barWidth) / 2;
      final y = top + chartH - barH;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, barH),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [item.color.withValues(alpha: 0.55), item.color],
          ).createShader(rect.outerRect),
      );
      _drawText(
        canvas,
        item.label.length > 9 ? '${item.label.substring(0, 8)}…' : item.label,
        Offset(x - 4, top + chartH + 9),
        labelStyle,
      );
      if (item.value > 0) {
        _drawText(
          canvas,
          formatValue?.call(item.value) ?? item.value.toStringAsFixed(0),
          Offset(x - 2, math.max(2, y - 13)),
          labelStyle,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BarPainter oldDelegate) => oldDelegate.data != data;
}

class SliceDatum {
  final String label;
  final double value;
  final Color color;

  const SliceDatum({required this.label, required this.value, required this.color});
}

class DoughnutChart extends StatelessWidget {
  final List<SliceDatum> data;
  final double height;
  final String centerLabel;
  final String Function(double value)? formatValue;

  const DoughnutChart({
    super.key,
    required this.data,
    this.height = 190,
    required this.centerLabel,
    this.formatValue,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _DoughnutPainter(
          data: data,
          trackColor: colors.outline.withValues(alpha: 0.12),
          labelColor: colors.onSurface.withValues(alpha: 0.55),
          centerLabel: centerLabel,
          formatValue: formatValue,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _DoughnutPainter extends CustomPainter {
  final List<SliceDatum> data;
  final Color trackColor;
  final Color labelColor;
  final String centerLabel;
  final String Function(double value)? formatValue;

  _DoughnutPainter({
    required this.data,
    required this.trackColor,
    required this.labelColor,
    required this.centerLabel,
    this.formatValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.min(size.width, size.height) / 2 - 16;
    if (radius <= 0) return;
    final center = Offset(size.width / 2, size.height / 2);
    final stroke = math.max(12.0, radius * 0.42);
    final rect = Rect.fromCircle(center: center, radius: radius - stroke / 2);

    canvas.drawCircle(
      center,
      radius - stroke / 2,
      Paint()..color = trackColor..style = PaintingStyle.stroke..strokeWidth = stroke,
    );

    final total = data.fold<double>(0, (sum, d) => sum + d.value);
    if (total <= 0) {
      _drawText(
        canvas,
        centerLabel,
        Offset(center.dx - 22, center.dy - 6),
        TextStyle(color: labelColor, fontSize: 10),
      );
      return;
    }

    var start = -math.pi / 2;
    for (final slice in data) {
      if (slice.value <= 0) continue;
      final sweep = (slice.value / total) * math.pi * 2;
      canvas.drawArc(
        rect,
        start,
        math.max(0.0, sweep - 0.012),
        false,
        Paint()
          ..color = slice.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt,
      );
      start += sweep;
    }

    _drawText(
      canvas,
      centerLabel,
      Offset(center.dx - 24, center.dy - 6),
      TextStyle(color: labelColor, fontSize: 11, fontWeight: FontWeight.w700),
    );
  }

  @override
  bool shouldRepaint(_DoughnutPainter oldDelegate) =>
      oldDelegate.data != data || oldDelegate.centerLabel != centerLabel;
}

/// A restrained world silhouette with markers only for regions that actually
/// appear in the order data. No marker is drawn for invented locations.
class RegionMap extends StatelessWidget {
  final List<MapMarker> markers;
  final Color landColor;
  final Color markerColor;
  final double height;

  const RegionMap({
    super.key,
    required this.markers,
    required this.landColor,
    required this.markerColor,
    this.height = 190,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _MapPainter(
          markers: markers,
          landColor: landColor,
          markerColor: markerColor,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class MapMarker {
  final String label;
  final double x;
  final double y;

  const MapMarker({required this.label, required this.x, required this.y});
}

class _MapPainter extends CustomPainter {
  final List<MapMarker> markers;
  final Color landColor;
  final Color markerColor;

  _MapPainter({
    required this.markers,
    required this.landColor,
    required this.markerColor,
  });

  static final _landShapes = <List<Offset>>[
    // North America
    [
      Offset(.06, .16), Offset(.13, .12), Offset(.22, .14), Offset(.26, .22),
      Offset(.23, .30), Offset(.19, .34), Offset(.17, .44), Offset(.13, .38),
      Offset(.10, .29), Offset(.06, .24),
    ],
    // South America
    [
      Offset(.20, .48), Offset(.26, .46), Offset(.29, .55), Offset(.26, .68),
      Offset(.23, .82), Offset(.19, .73), Offset(.18, .60),
    ],
    // Europe
    [
      Offset(.44, .18), Offset(.52, .15), Offset(.56, .21), Offset(.53, .28),
      Offset(.46, .29), Offset(.42, .24),
    ],
    // Africa
    [
      Offset(.45, .33), Offset(.55, .31), Offset(.58, .42), Offset(.54, .58),
      Offset(.50, .70), Offset(.46, .60), Offset(.43, .45),
    ],
    // Asia
    [
      Offset(.57, .15), Offset(.70, .12), Offset(.84, .18), Offset(.90, .28),
      Offset(.83, .38), Offset(.72, .40), Offset(.63, .34), Offset(.58, .26),
    ],
    // Australia
    [
      Offset(.80, .60), Offset(.88, .58), Offset(.91, .66), Offset(.86, .74),
      Offset(.79, .70),
    ],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final landPaint = Paint()..color = landColor..style = PaintingStyle.fill;
    for (final shape in _landShapes) {
      final path = Path();
      for (var i = 0; i < shape.length; i++) {
        final point = Offset(shape[i].dx * size.width, shape[i].dy * size.height);
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }
      path.close();
      canvas.drawPath(path, landPaint);
    }

    final haloPaint = Paint()..color = markerColor.withValues(alpha: 0.18);
    final dotPaint = Paint()..color = markerColor;
    for (final marker in markers) {
      final center = Offset(marker.x * size.width, marker.y * size.height);
      canvas.drawCircle(center, 11, haloPaint);
      canvas.drawCircle(center, 4.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_MapPainter oldDelegate) =>
      oldDelegate.markers != markers ||
      oldDelegate.landColor != landColor ||
      oldDelegate.markerColor != markerColor;
}

void _drawText(Canvas canvas, String text, Offset offset, TextStyle style) {
  final builder = ParagraphBuilder(style.getParagraphStyle(textAlign: TextAlign.left))
    ..pushStyle(style.getTextStyle());
  builder.addText(text);
  final paragraph = builder.build();
  paragraph.layout(const ParagraphConstraints(width: 200));
  canvas.drawParagraph(paragraph, offset);
}
