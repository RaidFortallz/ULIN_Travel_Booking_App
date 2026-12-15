import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

const double kWheelRadiusFactor = 0.52;
const double kWheelCenterShift = 0.5;
const double kWheelLabelGap = 20;

const double _kLabelTilt = 0.35;
const double _kVisibleAngle = 1.45;

class _Geo {
  final double radius;
  final double cx;
  final double cy;
  final double gap;

  const _Geo({
    required this.radius,
    required this.cx,
    required this.cy,
    required this.gap,
  });

  double get rim => cx + radius;
}

class RouletteWheel extends StatefulWidget {
  final List<String> labels;
  final ValueChanged<int> onIndexChanged;
  final int initialIndex;
  final double radiusFactor;
  final double centerShift;
  final double labelGap;

  const RouletteWheel({
    super.key,
    required this.labels,
    required this.onIndexChanged,
    this.initialIndex = 0,
    this.radiusFactor = kWheelRadiusFactor,
    this.centerShift = kWheelCenterShift,
    this.labelGap = kWheelLabelGap,
  });

  @override
  State<RouletteWheel> createState() => _RouletteWheelState();
}

class _RouletteWheelState extends State<RouletteWheel>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _pulse;
  late double _pos;
  late int _lastIndex;

  bool _silent = false;
  double _from = 0;
  double _distance = 0;
  double _slope = 0;
  double _radius = 200;

  int get _n => widget.labels.length;

  double get _step => (math.pi * 1.15 / _n).clamp(0.42, 0.9).toDouble();

  @override
  void initState() {
    super.initState();

    _lastIndex = widget.initialIndex;
    _pos = widget.initialIndex.toDouble();

    _controller = AnimationController(vsync: this)
      ..addListener(_onTick)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) _silent = false;
      });

    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    if (_n > 1) {
      _silent = true;
      _pos = widget.initialIndex + 2.4;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_silent) return;

        _animateTo(
          widget.initialIndex.toDouble(),
          velocity: -3,
          durationMs: 1200,
        );
      });
    }
  }

  @override
  void didUpdateWidget(covariant RouletteWheel oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.labels.length != widget.labels.length) {
      _controller.stop();
      _silent = false;
      _pos = 0;
      _lastIndex = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _onTick() {
    final s = _controller.value;
    final h01 = s * s * (3 - 2 * s);
    final h10 = s * (1 - s) * (1 - s);

    setState(() => _pos = _from + _distance * h01 + _slope * h10);
    _notify();
  }

  void _notify() {
    if (_silent) return;

    final index = ((_pos.round() % _n) + _n) % _n;

    if (index != _lastIndex) {
      _lastIndex = index;
      HapticFeedback.selectionClick();
      widget.onIndexChanged(index);
    }
  }

  double _delta(int i) {
    var d = (i - _pos) % _n;
    if (d > _n / 2) d -= _n;
    return d;
  }

  void _animateTo(double target, {double velocity = 0, int? durationMs}) {
    final distance = target - _pos;

    if (distance.abs() < 0.001) {
      setState(() => _pos = target);
      _notify();
      return;
    }

    final ms =
        durationMs ??
        (280 + 150 * math.sqrt(distance.abs())).clamp(320.0, 1100.0).round();

    final seconds = ms / 1000;
    final limit = 3 * distance.abs();
    final raw = velocity * seconds;
    final slope = distance >= 0
        ? raw.clamp(0.0, limit)
        : raw.clamp(-limit, 0.0);

    _from = _pos;
    _distance = distance;
    _slope = slope.toDouble();

    _controller.duration = Duration(milliseconds: ms);
    _controller.forward(from: 0);
  }

  void _selectItem(int index) {
    _silent = false;
    _animateTo((_pos + _delta(index)).roundToDouble());
  }

  void _onDragStart(DragStartDetails details) {
    _silent = false;
    _controller.stop();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    setState(() => _pos -= details.delta.dy / (_radius * _step));
    _notify();
  }

  void _onDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final itemsPerSecond = (-velocity / (_radius * _step))
        .clamp(-14.0, 14.0)
        .toDouble();

    var target = (_pos + itemsPerSecond * 0.28).roundToDouble();

    if (itemsPerSecond.abs() > 1.2 && target == _pos.roundToDouble()) {
      target += itemsPerSecond.sign;
    }

    _animateTo(target, velocity: itemsPerSecond);
  }

  Widget _label(int i, double width, _Geo geo) {
    final theta = _delta(i) * _step;
    final t = (theta.abs() / _kVisibleAngle).clamp(0.0, 1.0);
    final emphasis = 1 - (theta.abs() / (_step * 0.6)).clamp(0.0, 1.0);
    final scale = 0.78 + 0.22 * (1 - t) + 0.14 * emphasis;

    final x = geo.cx + geo.radius * math.cos(theta) + geo.gap;
    final y = geo.cy + geo.radius * math.sin(theta);
    final edgeFade = ((x + 24) / 70).clamp(0.0, 1.0);
    final alpha = math.pow(1 - t, 1.3).toDouble() * edgeFade;
    final boxWidth = math.max(80.0, width - x - 16);

    return Positioned(
      key: ValueKey(i),
      left: x,
      top: y - 24,
      width: boxWidth,
      height: 48,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => _selectItem(i),
        child: Transform.rotate(
          angle: theta * _kLabelTilt,
          alignment: Alignment.centerLeft,
          child: Transform.scale(
            scale: scale,
            alignment: Alignment.centerLeft,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                widget.labels[i],
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: alpha),
                  fontSize: 15,
                  height: 1.15,
                  fontWeight: emphasis > 0.5
                      ? FontWeight.w700
                      : FontWeight.w500,
                  shadows: [
                    Shadow(
                      color: Colors.black.withValues(alpha: 0.55 * alpha),
                      blurRadius: 8,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final radius = math.min(width * widget.radiusFactor, height * 0.47);

        final geo = _Geo(
          radius: radius,
          cx: -radius * widget.centerShift,
          cy: height / 2,
          gap: widget.labelGap,
        );

        _radius = radius;

        final children = <Widget>[
          Positioned.fill(
            child: CustomPaint(
              painter: _WheelPainter(
                pos: _pos,
                count: _n,
                step: _step,
                geo: geo,
                pulse: _pulse,
              ),
            ),
          ),
          Positioned(
            left: geo.rim + 10,
            right: 14,
            top: geo.cy - 25,
            height: 50,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.26),
                    Colors.white.withValues(alpha: 0.08),
                  ],
                ),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
              ),
            ),
          ),
          for (var i = 0; i < _n; i++)
            if ((_delta(i) * _step).abs() <= _kVisibleAngle)
              _label(i, width, geo),
        ];

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: _n > 1 ? _onDragStart : null,
          onVerticalDragUpdate: _n > 1 ? _onDragUpdate : null,
          onVerticalDragEnd: _n > 1 ? _onDragEnd : null,
          child: Stack(children: children),
        );
      },
    );
  }
}

class _WheelPainter extends CustomPainter {
  final double pos;
  final int count;
  final double step;
  final _Geo geo;
  final Animation<double> pulse;

  _WheelPainter({
    required this.pos,
    required this.count,
    required this.step,
    required this.geo,
    required this.pulse,
  }) : super(repaint: pulse);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(geo.cx, geo.cy);
    final radius = geo.radius;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final fill = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.05),
          Colors.white.withValues(alpha: 0.24),
        ],
      ).createShader(rect);

    canvas.drawCircle(center, radius, fill);

    Paint ring(double alpha, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = Colors.white.withValues(alpha: alpha);

    canvas.drawCircle(center, radius, ring(0.42, 1.6));
    canvas.drawCircle(center, radius * 0.72, ring(0.14, 1));
    canvas.drawCircle(center, radius * 0.44, ring(0.10, 1));

    final minorStep = step / 4;
    final offset = (pos * step) % minorStep;
    final tickPaint = Paint()..strokeWidth = 1.2;

    for (var k = -16; k <= 16; k++) {
      final theta = k * minorStep - offset;
      if (theta.abs() > _kVisibleAngle) continue;

      final fade = 1 - (theta.abs() / _kVisibleAngle);
      tickPaint.color = Colors.white.withValues(alpha: 0.30 * fade);

      final dir = Offset(math.cos(theta), math.sin(theta));
      canvas.drawLine(
        center + dir * (radius - 9),
        center + dir * radius,
        tickPaint,
      );
    }

    final glow = pulse.value;

    for (var i = 0; i < count; i++) {
      var d = (i - pos) % count;
      if (d > count / 2) d -= count;

      final theta = d * step;
      if (theta.abs() > _kVisibleAngle) continue;

      final near = 1 - (theta.abs() / (step * 0.6)).clamp(0.0, 1.0);
      final fade = 1 - (theta.abs() / _kVisibleAngle);
      final point =
          center + Offset(radius * math.cos(theta), radius * math.sin(theta));

      if (near > 0) {
        canvas.drawCircle(
          point,
          (11 + 6 * glow) * near,
          Paint()
            ..color = Colors.white.withValues(
              alpha: (0.26 - 0.12 * glow) * near,
            ),
        );
      }

      canvas.drawCircle(
        point,
        3 + 3.2 * near,
        Paint()
          ..color = Colors.white.withValues(alpha: (0.35 + 0.65 * near) * fade),
      );
    }

    final rim = geo.rim;
    final pointer = Path()
      ..moveTo(rim - 20, geo.cy - 7)
      ..lineTo(rim - 20, geo.cy + 7)
      ..lineTo(rim - 7, geo.cy)
      ..close();

    canvas.drawPath(
      pointer,
      Paint()..color = Colors.white.withValues(alpha: 0.95),
    );
  }

  @override
  bool shouldRepaint(covariant _WheelPainter old) {
    return old.pos != pos ||
        old.count != count ||
        old.step != step ||
        old.geo.radius != geo.radius ||
        old.geo.cx != geo.cx ||
        old.geo.cy != geo.cy;
  }
}
