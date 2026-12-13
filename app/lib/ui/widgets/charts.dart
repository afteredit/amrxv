import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// One horizontal/vertical bar.
class BarDatum {
  const BarDatum({required this.label, required this.value, this.color});
  final String label;
  final double value;
  final Color? color;
}

/// Vertical bar chart drawn with CustomPainter — no chart library.
class BarChart extends StatelessWidget {
  const BarChart({
    super.key,
    required this.data,
    this.height = 150,
    this.formatValue,
    this.showValues = true,
  });

  final List<BarDatum> data;
  final double height;
  final String Function(double)? formatValue;
  final bool showValues;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text('داده‌ای موجود نیست', style: AmosType.caption),
        ),
      );
    }
    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _BarPainter(
          data: data,
          formatValue: formatValue,
          showValues: showValues,
          textDirection: Directionality.of(context),
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.data,
    required this.formatValue,
    required this.showValues,
    required this.textDirection,
  });

  final List<BarDatum> data;
  final String? Function(double)? formatValue;
  final bool showValues;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    final maxV = data.fold<double>(0, (m, d) => d.value > m ? d.value : m);
    final safeMax = maxV <= 0 ? 1.0 : maxV;

    final labelStyle = TextStyle(
      fontSize: 9.5,
      color: AmosColors.textMuted,
      fontFamily: 'Vazirmatn',
    );
    final valueStyle = const TextStyle(
      fontSize: 9.5,
      color: AmosColors.textSecondary,
      fontFamily: 'Vazirmatn',
      fontWeight: FontWeight.w600,
    );

    const labelH = 18.0;
    final chartH = size.height - labelH - (showValues ? 14 : 0);
    final slot = size.width / data.length;
    final barW = (slot * 0.56).clamp(4.0, 34.0);

    // Baseline
    final baseline = Paint()
      ..color = AmosColors.border
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, chartH),
      Offset(size.width, chartH),
      baseline,
    );

    for (var i = 0; i < data.length; i++) {
      final d = data[i];
      final cx = slot * i + slot / 2;
      final h = (d.value / safeMax) * (chartH - 4);
      final rect = Rect.fromLTWH(cx - barW / 2, chartH - h, barW, h);

      final paint = Paint()
        ..color = d.color ?? AmosColors.primary
        ..style = PaintingStyle.fill;
      canvas.drawRect(rect, paint);

      if (showValues && d.value > 0) {
        final tp = TextPainter(
          text: TextSpan(
            text: formatValue?.call(d.value) ?? '${d.value.toStringAsFixed(0)}',
            style: valueStyle,
          ),
          textDirection: textDirection,
          textAlign: TextAlign.center,
        )..layout(maxWidth: slot);
        tp.paint(canvas, Offset(cx - tp.width / 2, chartH - h - tp.height - 3));
      }

      final lp = TextPainter(
        text: TextSpan(text: d.label, style: labelStyle),
        textDirection: textDirection,
        textAlign: TextAlign.center,
      )..layout(maxWidth: slot);
      lp.paint(canvas, Offset(cx - lp.width / 2, chartH + 4));
    }
  }

  @override
  bool shouldRepaint(_BarPainter old) =>
      old.data != data || old.showValues != showValues;
}

/// Donut chart for category breakdown.
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.segments,
    this.size = 132,
    this.centerLabel,
    this.centerValue,
  });

  final List<({String label, double value, Color color})> segments;
  final double size;
  final String? centerLabel;
  final String? centerValue;

  @override
  Widget build(BuildContext context) {
    if (segments.isEmpty) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(child: Text('—', style: AmosType.h1)),
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: Size(size, size), painter: _DonutPainter(segments)),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (centerValue != null)
                Text(
                  centerValue!,
                  style: AmosType.h3.copyWith(fontSize: 14),
                  textAlign: TextAlign.center,
                ),
              if (centerLabel != null)
                Text(centerLabel!, style: AmosType.caption),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.segments);
  final List<({String label, double value, Color color})> segments;

  @override
  void paint(Canvas canvas, Size size) {
    final total =
        segments.fold<double>(0, (s, e) => s + (e.value > 0 ? e.value : 0));
    if (total <= 0) return;
    final rect = Offset.zero & size;
    final stroke = size.width * 0.16;
    var start = -1.5707963267948966; // -pi/2
    for (final seg in segments) {
      if (seg.value <= 0) continue;
      final sweep = (seg.value / total) * 6.283185307179586;
      final paint = Paint()
        ..color = seg.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect.deflate(stroke / 2), start, sweep, false, paint);
      start += sweep;
    }
    // Track
    final track = Paint()
      ..color = AmosColors.surfaceRaised
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(
        rect.deflate(stroke / 2), start, 6.283185307179586 - (start + 1.5707963267948966), false, track);
  }

  @override
  bool shouldRepaint(_DonutPainter old) => old.segments != segments;
}

/// Compact legend under charts.
class ChartLegend extends StatelessWidget {
  const ChartLegend(this.items, {super.key});

  final List<({String label, Color color, String value})> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: AmosSpacing.lg,
      runSpacing: 6,
      children: [
        for (final it in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: it.color,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
              const SizedBox(width: 6),
              Text(it.label, style: AmosType.caption),
              const SizedBox(width: 5),
              Text(it.value,
                  style: AmosType.caption
                      .copyWith(color: AmosColors.textSecondary)),
            ],
          ),
      ],
    );
  }
}

/// A single progress bar (project progress, budget usage).
class ProgressBar extends StatelessWidget {
  const ProgressBar(this.value,
      {super.key, this.color = AmosColors.primary, this.height = 6});

  final double value; // 0..1
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(1),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Container(color: AmosColors.surfaceRaised),
            FractionallySizedBox(
              widthFactor: v,
              child: Container(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

/// Seven-day mini bar row used in reports/analytics.
class SparklineBars extends StatelessWidget {
  const SparklineBars({
    super.key,
    required this.values,
    this.labels = const [],
    this.height = 72,
    this.color = AmosColors.primary,
  });

  final List<double> values;
  final List<String> labels;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) {
      return SizedBox(
          height: height,
          child: Center(child: Text('—', style: AmosType.caption)));
    }
    final maxV =
        values.fold<double>(0, (m, v) => v > m ? v : m);
    final safeMax = maxV <= 0 ? 1.0 : maxV;
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      height: ((values[i] / safeMax) * (height - 20))
                          .clamp(2.0, height - 20),
                      decoration: BoxDecoration(
                        color: values[i] > 0 ? color : AmosColors.surfaceRaised,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (i < labels.length)
                      Text(labels[i], style: AmosType.caption.copyWith(fontSize: 9)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
