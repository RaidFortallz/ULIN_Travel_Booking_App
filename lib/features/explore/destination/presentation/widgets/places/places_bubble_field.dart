import 'dart:math' as math;
import 'dart:ui' show PointMode;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shimmer/shimmer.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/core/constants/custom_widgets/text_custom.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/destination_image.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/places/places_caption_card.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/places/places_filter.dart';

double get _kBubble => 88.w;
double get _kSpacing => _kBubble * 1.3;

double _lerp(double a, double b, double t) => a + (b - a) * t;

List<Offset> _hexSpiral(int count, double spacing) {
  if (count <= 0) return const [];

  final size = spacing / math.sqrt(3);
  const dirs = [(1, 0), (1, -1), (0, -1), (-1, 0), (-1, 1), (0, 1)];
  final cells = <(int, int)>[(0, 0)];
  var ring = 1;

  while (cells.length < count) {
    var q = dirs[4].$1 * ring;
    var r = dirs[4].$2 * ring;

    for (var side = 0; side < 6; side++) {
      for (var step = 0; step < ring; step++) {
        cells.add((q, r));
        q += dirs[side].$1;
        r += dirs[side].$2;
      }
    }

    ring++;
  }

  return [
    for (final cell in cells.take(count))
      Offset(
        size * math.sqrt(3) * (cell.$1 + cell.$2 / 2),
        size * 1.5 * cell.$2,
      ),
  ];
}

class _Frame {
  final Destination destination;
  final Offset pos;
  final double scale;
  final double wash;
  final double focus;

  const _Frame({
    required this.destination,
    required this.pos,
    required this.scale,
    required this.wash,
    required this.focus,
  });
}

class PlacesBubbleField extends StatefulWidget {
  final List<Destination> items;
  final PlacesFilter filter;
  final ValueChanged<Destination> onTap;
  final double bottomPadding;

  const PlacesBubbleField({
    super.key,
    required this.items,
    required this.filter,
    required this.onTap,
    this.bottomPadding = 80,
  });

  @override
  State<PlacesBubbleField> createState() => _PlacesBubbleFieldState();
}

class _PlacesBubbleFieldState extends State<PlacesBubbleField>
    with TickerProviderStateMixin {
  final TransformationController _tc = TransformationController();

  late final AnimationController _layout;
  late final AnimationController _intro;
  late final AnimationController _recenterCtl;
  late final AnimationController _float;

  late List<Destination> _ranked;
  late Map<String, int> _rank;
  late Map<String, Offset> _from;
  late Map<String, Offset> _to;
  late Map<String, double> _fromVis;
  late Map<String, double> _toVis;
  late double _sceneW;
  late double _sceneH;

  Size _viewport = Size.zero;
  bool _centered = false;
  Offset _recenterFrom = Offset.zero;
  Offset _recenterTarget = Offset.zero;

  Offset get _restTranslation => Offset(
    _viewport.width / 2 - _sceneW / 2,
    _viewport.height / 2 - _sceneH / 2,
  );

  @override
  void initState() {
    super.initState();

    _layout = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
      value: 1,
    );

    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();

    _recenterCtl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    )..addListener(_onRecenterTick);

    _float = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();

    _init();
  }

  @override
  void didUpdateWidget(covariant PlacesBubbleField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!listEquals(oldWidget.items, widget.items)) {
      _layout.value = 1;
      _init();
      _intro.forward(from: 0);
      WidgetsBinding.instance.addPostFrameCallback((_) => _recenter());
    } else if (oldWidget.filter != widget.filter) {
      _relayout();
      WidgetsBinding.instance.addPostFrameCallback((_) => _recenter());
    }
  }

  @override
  void dispose() {
    _layout.dispose();
    _intro.dispose();
    _recenterCtl.dispose();
    _float.dispose();
    _tc.dispose();
    super.dispose();
  }

  void _init() {
    _ranked = [...widget.items]
      ..sort((a, b) {
        final byRating = b.rating.compareTo(a.rating);
        if (byRating != 0) return byRating;

        final byReviews = b.reviewsCount.compareTo(a.reviewsCount);
        if (byReviews != 0) return byReviews;

        return a.name.compareTo(b.name);
      });

    _rank = {for (var i = 0; i < _ranked.length; i++) _ranked[i].id: i};

    final all = _hexSpiral(_ranked.length, _kSpacing);
    var maxX = 0.0;
    var maxY = 0.0;

    for (final point in all) {
      maxX = math.max(maxX, point.dx.abs());
      maxY = math.max(maxY, point.dy.abs());
    }

    _sceneW = math.max(360.w, 2 * (maxX + _kBubble) + 160.w);
    _sceneH = math.max(360.w, 2 * (maxY + _kBubble) + 160.w);

    _from = {for (final d in _ranked) d.id: Offset.zero};
    _computeTargets();
    _from = Map<String, Offset>.of(_to);
    _fromVis = Map<String, double>.of(_toVis);
  }

  void _computeTargets() {
    final visible = _ranked.where(widget.filter.matches).toList();
    final spots = _hexSpiral(visible.length, _kSpacing);

    _to = {for (final d in _ranked) d.id: _from[d.id] ?? Offset.zero};
    _toVis = {for (final d in _ranked) d.id: 0.0};

    for (var i = 0; i < visible.length; i++) {
      _to[visible[i].id] = spots[i];
      _toVis[visible[i].id] = 1.0;
    }
  }

  void _relayout() {
    final e = Curves.easeInOutCubicEmphasized.transform(_layout.value);

    _from = {
      for (final d in _ranked) d.id: Offset.lerp(_from[d.id]!, _to[d.id]!, e)!,
    };
    _fromVis = {
      for (final d in _ranked) d.id: _lerp(_fromVis[d.id]!, _toVis[d.id]!, e),
    };

    _computeTargets();
    _layout.forward(from: 0);
  }

  void _recenter() {
    if (!mounted || _viewport == Size.zero) return;

    final t = _tc.value.getTranslation();

    _recenterFrom = Offset(t.x, t.y);
    _recenterTarget = _restTranslation;

    _recenterCtl.forward(from: 0);
  }

  void _onRecenterTick() {
    final e = Curves.easeOutCubic.transform(_recenterCtl.value);
    final p = Offset.lerp(_recenterFrom, _recenterTarget, e)!;

    _tc.value = Matrix4.translationValues(p.dx, p.dy, 0);
  }

  List<_Frame> _frames(Size viewport, Offset translation) {
    final bubble = _kBubble;
    final e = Curves.easeInOutCubicEmphasized.transform(_layout.value);
    final sceneCenter = Offset(_sceneW / 2, _sceneH / 2);
    final viewCenter = Offset(
      viewport.width / 2 - translation.dx,
      viewport.height / 2 - translation.dy,
    );
    final focusRadius = math.min(viewport.width, viewport.height) * 0.62;
    final total = math.max(1, _ranked.length);
    final t = _float.value;
    final frames = <_Frame>[];

    for (final d in _ranked) {
      var vis = _lerp(_fromVis[d.id]!, _toVis[d.id]!, e);

      final delay = (_rank[d.id]! / total) * 0.55;
      final intro = Curves.easeOutBack.transform(
        ((_intro.value - delay) / 0.45).clamp(0.0, 1.0).toDouble(),
      );
      vis *= intro;

      if (vis < 0.02) continue;

      final phase = (_rank[d.id]! * 0.37) % 1.0;
      final bob = Offset(
        math.sin(2 * math.pi * (t + phase)) * 2.5.w,
        math.cos(2 * math.pi * (t * 2 + phase)) * 3.5.w,
      );
      final pos = Offset.lerp(_from[d.id]!, _to[d.id]!, e)! + sceneCenter + bob;

      final screen = pos + translation;
      if (screen.dx < -bubble ||
          screen.dx > viewport.width + bubble ||
          screen.dy < -bubble ||
          screen.dy > viewport.height + bubble) {
        continue;
      }

      final fall = Curves.easeOut.transform(
        ((pos - viewCenter).distance / focusRadius).clamp(0.0, 1.0).toDouble(),
      );

      frames.add(
        _Frame(
          destination: d,
          pos: pos,
          scale: _lerp(1.22, 0.5, fall) * vis,
          wash: 0.5 * fall,
          focus: math.pow(1 - fall, 2).toDouble() * vis,
        ),
      );
    }

    return frames;
  }

  Destination? _nearest(Size viewport, Offset translation) {
    final e = Curves.easeInOutCubicEmphasized.transform(_layout.value);
    final sceneCenter = Offset(_sceneW / 2, _sceneH / 2);
    final viewCenter = Offset(
      viewport.width / 2 - translation.dx,
      viewport.height / 2 - translation.dy,
    );

    Destination? best;
    var bestDistance = double.infinity;

    for (final d in _ranked) {
      if (_toVis[d.id]! < 0.5) continue;

      final pos = Offset.lerp(_from[d.id]!, _to[d.id]!, e)! + sceneCenter;
      final distance = (pos - viewCenter).distance;

      if (distance < bestDistance) {
        bestDistance = distance;
        best = d;
      }
    }

    return best;
  }

  Offset _translationOf(Matrix4 matrix) {
    final t = matrix.getTranslation();
    return Offset(t.x, t.y);
  }

  Widget _scene(Size viewport) {
    final bubble = _kBubble;
    final frames = _frames(viewport, _translationOf(_tc.value))
      ..sort((a, b) => a.scale.compareTo(b.scale));

    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final frame in frames)
          Positioned(
            key: ValueKey(frame.destination.id),
            left: frame.pos.dx - bubble / 2,
            top: frame.pos.dy - bubble / 2,
            width: bubble,
            height: bubble,
            child: Transform.scale(
              scale: frame.scale,
              child: _Bubble(
                destination: frame.destination,
                wash: frame.wash,
                focus: frame.focus,
                pulse: _float,
                onTap: () => widget.onTap(frame.destination),
              ),
            ),
          ),
        for (final frame in frames)
          if (frame.scale >= 0.9)
            Positioned(
              key: ValueKey('label-${frame.destination.id}'),
              left: frame.pos.dx - 80.w,
              top: frame.pos.dy + bubble * frame.scale / 2 + 8.h,
              width: 160.w,
              child: IgnorePointer(
                child: _Label(
                  name: frame.destination.name,
                  alpha: ((frame.scale - 0.9) / 0.25)
                      .clamp(0.0, 1.0)
                      .toDouble(),
                ),
              ),
            ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = constraints.biggest;
        _viewport = viewport;

        if (!_centered) {
          _tc.value = Matrix4.translationValues(
            _restTranslation.dx,
            _restTranslation.dy,
            0,
          );
          _centered = true;
        }

        final marginX = viewport.width * 0.55;
        final marginTop = viewport.height * 0.55;
        final marginBottom =
            viewport.height * 0.55 + widget.bottomPadding + 140.h;

        return Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _RadarPainter(
                    repaint: _tc,
                    shift: () => _translationOf(_tc.value) - _restTranslation,
                    unit: 120.w,
                  ),
                ),
              ),
            ),

            InteractiveViewer(
              transformationController: _tc,
              constrained: false,
              scaleEnabled: false,
              boundaryMargin: EdgeInsets.fromLTRB(
                marginX,
                marginTop,
                marginX,
                marginBottom,
              ),
              child: SizedBox(
                width: _sceneW,
                height: _sceneH,
                child: AnimatedBuilder(
                  animation: Listenable.merge([_tc, _layout, _intro, _float]),
                  builder: (context, _) => _scene(viewport),
                ),
              ),
            ),

            Positioned(
              left: 16.w,
              right: 16.w,
              bottom: widget.bottomPadding,
              child: AnimatedBuilder(
                animation: Listenable.merge([_tc, _layout]),
                builder: (context, _) {
                  final nearest = _nearest(viewport, _translationOf(_tc.value));

                  return AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    transitionBuilder: (child, animation) {
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.25),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    layoutBuilder: (current, previous) {
                      return Stack(
                        alignment: Alignment.bottomCenter,
                        children: [...previous, if (current != null) current],
                      );
                    },
                    child: nearest == null
                        ? const SizedBox.shrink(key: ValueKey('none'))
                        : PlacesCaptionCard(
                            key: ValueKey(nearest.id),
                            destination: nearest,
                            onTap: () => widget.onTap(nearest),
                          ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _RadarPainter extends CustomPainter {
  final Offset Function() shift;
  final double unit;

  _RadarPainter({
    required Listenable repaint,
    required this.shift,
    required this.unit,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    final s = shift() * 0.28;
    final center = Offset(size.width / 2, size.height / 2) + s;

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (var k = 1; k <= 7; k++) {
      ring.color = WarnaApp.wrGreen3.withValues(
        alpha: math.max(0.03, 0.11 - k * 0.012),
      );
      canvas.drawCircle(center, k * unit, ring);
    }

    final spacing = unit * 0.3;
    final ox = s.dx % spacing;
    final oy = s.dy % spacing;
    final dots = <Offset>[];

    for (var x = ox - spacing; x < size.width + spacing; x += spacing) {
      for (var y = oy - spacing; y < size.height + spacing; y += spacing) {
        dots.add(Offset(x, y));
      }
    }

    canvas.drawPoints(
      PointMode.points,
      dots,
      Paint()
        ..color = WarnaApp.wrGreen3.withValues(alpha: 0.13)
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) => old.unit != unit;
}

class _PulsePainter extends CustomPainter {
  final Color color;
  final double focus;
  final double phase;

  const _PulsePainter({
    required this.color,
    required this.focus,
    required this.phase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2 * (1.05 + 0.4 * phase);

    canvas.drawCircle(
      size.center(Offset.zero),
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = color.withValues(alpha: 0.5 * (1 - phase) * focus),
    );
  }

  @override
  bool shouldRepaint(covariant _PulsePainter old) {
    return old.phase != phase || old.focus != focus || old.color != color;
  }
}

class _Bubble extends StatelessWidget {
  final Destination destination;
  final double wash;
  final double focus;
  final Animation<double> pulse;
  final VoidCallback onTap;

  const _Bubble({
    required this.destination,
    required this.wash,
    required this.focus,
    required this.pulse,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ring = categoryColor(destination.category);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (focus > 0.05)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: pulse,
                builder: (context, _) => CustomPaint(
                  painter: _PulsePainter(
                    color: ring,
                    focus: focus,
                    phase: (pulse.value * 3) % 1,
                  ),
                ),
              ),
            ),
          ),

        Positioned.fill(
          child: GestureDetector(
            onTap: onTap,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                  colors: [
                    ring,
                    ring.withValues(alpha: 0.55),
                    ring,
                    ring.withValues(alpha: 0.55),
                    ring,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: ring.withValues(alpha: 0.30 + 0.2 * focus),
                    blurRadius: 14.r + 8.r * focus,
                    offset: Offset(0, 6.h),
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.all(3.5.r),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(2.r),
                    child: ClipOval(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          RepaintBoundary(
                            child: DestinationImage(
                              source: destination.image,
                              cacheWidth: 260,
                            ),
                          ),
                          if (wash > 0.01)
                            IgnorePointer(
                              child: ColoredBox(
                                color: Colors.white.withValues(alpha: wash),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),

        if (focus > 0.4)
          Positioned(
            right: -4.w,
            bottom: -2.h,
            child: IgnorePointer(
              child: Opacity(
                opacity: ((focus - 0.4) / 0.4).clamp(0.0, 1.0).toDouble(),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 6.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10.r),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.15),
                        blurRadius: 6.r,
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: 11.r,
                        color: WarnaApp.wrYellow,
                      ),
                      SizedBox(width: 2.w),
                      TextCustom(
                        destination.rating.toStringAsFixed(1),
                        fontSize: 10.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  final String name;
  final double alpha;

  const _Label({required this.name, required this.alpha});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.92 * alpha),
          borderRadius: BorderRadius.circular(12.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.10 * alpha),
              blurRadius: 8.r,
              offset: Offset(0, 3.h),
            ),
          ],
        ),
        child: TextCustom(
          name,
          fontSize: 11.sp,
          fontWeight: FontWeight.w600,
          color: WarnaApp.wrBlack.withValues(alpha: alpha),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class PlacesBubbleSkeleton extends StatelessWidget {
  const PlacesBubbleSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bubble = _kBubble;
        final center = Offset(
          constraints.maxWidth / 2,
          constraints.maxHeight / 2,
        );
        final focusRadius =
            math.min(constraints.maxWidth, constraints.maxHeight) * 0.62;
        final spots = _hexSpiral(19, _kSpacing);

        return Shimmer.fromColors(
          baseColor: const Color(0xFFE2E2E2),
          highlightColor: const Color(0xFFF7F7F7),
          child: Stack(
            children: [
              for (final spot in spots)
                Builder(
                  builder: (context) {
                    final fall = Curves.easeOut.transform(
                      (spot.distance / focusRadius).clamp(0.0, 1.0).toDouble(),
                    );
                    final scale = _lerp(1.22, 0.5, fall);

                    return Positioned(
                      left: center.dx + spot.dx - bubble / 2,
                      top: center.dy + spot.dy - bubble / 2,
                      width: bubble,
                      height: bubble,
                      child: Transform.scale(
                        scale: scale,
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
