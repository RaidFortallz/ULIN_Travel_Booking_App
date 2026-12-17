import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';
import 'package:shimmer/shimmer.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/destination_image.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/places/places_caption_card.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/places/places_filter.dart';

const double _kBubble = 86;
const double _kSpacing = _kBubble * 1.26;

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

  const _Frame({
    required this.destination,
    required this.pos,
    required this.scale,
    required this.wash,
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

    _sceneW = math.max(360.0, 2 * (maxX + _kBubble) + 80);
    _sceneH = math.max(360.0, 2 * (maxY + _kBubble) + 80);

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
    _recenterTarget = Offset(
      _viewport.width / 2 - _sceneW / 2,
      _viewport.height / 2 - _sceneH / 2,
    );

    _recenterCtl.forward(from: 0);
  }

  void _onRecenterTick() {
    final e = Curves.easeOutCubic.transform(_recenterCtl.value);
    final p = Offset.lerp(_recenterFrom, _recenterTarget, e)!;

    _tc.value = Matrix4.translationValues(p.dx, p.dy, 0);
  }

  List<_Frame> _frames(Size viewport, Offset translation) {
    final e = Curves.easeInOutCubicEmphasized.transform(_layout.value);
    final sceneCenter = Offset(_sceneW / 2, _sceneH / 2);
    final viewCenter = Offset(
      viewport.width / 2 - translation.dx,
      viewport.height / 2 - translation.dy,
    );
    final focusRadius = math.min(viewport.width, viewport.height) * 0.62;
    final total = math.max(1, _ranked.length);
    final frames = <_Frame>[];

    for (final d in _ranked) {
      final pos = Offset.lerp(_from[d.id]!, _to[d.id]!, e)! + sceneCenter;
      var vis = _lerp(_fromVis[d.id]!, _toVis[d.id]!, e);

      final delay = (_rank[d.id]! / total) * 0.55;
      final intro = Curves.easeOutBack.transform(
        ((_intro.value - delay) / 0.45).clamp(0.0, 1.0).toDouble(),
      );
      vis *= intro;

      if (vis < 0.02) continue;

      final screen = pos + translation;
      if (screen.dx < -_kBubble ||
          screen.dx > viewport.width + _kBubble ||
          screen.dy < -_kBubble ||
          screen.dy > viewport.height + _kBubble) {
        continue;
      }

      final fall = Curves.easeOut.transform(
        ((pos - viewCenter).distance / focusRadius).clamp(0.0, 1.0).toDouble(),
      );

      frames.add(
        _Frame(
          destination: d,
          pos: pos,
          scale: _lerp(1.2, 0.5, fall) * vis,
          wash: 0.55 * fall,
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
    final frames = _frames(viewport, _translationOf(_tc.value))
      ..sort((a, b) => a.scale.compareTo(b.scale));

    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final frame in frames)
          Positioned(
            key: ValueKey(frame.destination.id),
            left: frame.pos.dx - _kBubble / 2,
            top: frame.pos.dy - _kBubble / 2,
            width: _kBubble,
            height: _kBubble,
            child: Transform.scale(
              scale: frame.scale,
              child: _Bubble(
                destination: frame.destination,
                wash: frame.wash,
                onTap: () => widget.onTap(frame.destination),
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
            viewport.width / 2 - _sceneW / 2,
            viewport.height / 2 - _sceneH / 2,
            0,
          );
          _centered = true;
        }

        return Stack(
          children: [
            InteractiveViewer(
              transformationController: _tc,
              constrained: false,
              scaleEnabled: false,
              boundaryMargin: const EdgeInsets.all(120),
              child: SizedBox(
                width: _sceneW,
                height: _sceneH,
                child: AnimatedBuilder(
                  animation: Listenable.merge([_tc, _layout, _intro]),
                  builder: (context, _) => _scene(viewport),
                ),
              ),
            ),

            Positioned(
              left: 16,
              right: 16,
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

class _Bubble extends StatelessWidget {
  final Destination destination;
  final double wash;
  final VoidCallback onTap;

  const _Bubble({
    required this.destination,
    required this.wash,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ring = categoryColor(destination.category);

    return GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white,
          border: Border.all(color: ring, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: ring.withValues(alpha: 0.35),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: ClipOval(
            child: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: DestinationImage(
                    source: destination.image,
                    cacheWidth: 240,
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
    );
  }
}

class PlacesBubbleSkeleton extends StatelessWidget {
  const PlacesBubbleSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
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
                    final scale = _lerp(1.2, 0.5, fall);

                    return Positioned(
                      left: center.dx + spot.dx - _kBubble / 2,
                      top: center.dy + spot.dy - _kBubble / 2,
                      width: _kBubble,
                      height: _kBubble,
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
