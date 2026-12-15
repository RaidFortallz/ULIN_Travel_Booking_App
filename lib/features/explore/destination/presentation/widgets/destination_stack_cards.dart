import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:material_ui/material_ui.dart';
import 'package:shimmer/shimmer.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/destination_card.dart';

const double _kPeek = 9;
const double _kShrink = 0.055;
const double _kRatio = 0.62;
const double _kMaxLift = 38;
const int _kVisibleDepth = 1;
const double _kGutter = 32;

double _lerp(double a, double b, double t) => a + (b - a) * t;

class _Pose {
  final double tx;
  final double ty;
  final double scale;
  final double rotation;
  final double dim;
  final double shadow;

  const _Pose({
    this.tx = 0,
    this.ty = 0,
    this.scale = 1,
    this.rotation = 0,
    this.dim = 0,
    this.shadow = 1,
  });

  static _Pose lerp(_Pose a, _Pose b, double t) {
    return _Pose(
      tx: _lerp(a.tx, b.tx, t),
      ty: _lerp(a.ty, b.ty, t),
      scale: _lerp(a.scale, b.scale, t),
      rotation: _lerp(a.rotation, b.rotation, t),
      dim: _lerp(a.dim, b.dim, t),
      shadow: _lerp(a.shadow, b.shadow, t),
    );
  }
}

enum _Mode { idle, dragging, settling, flying }

class DestinationStackCards extends StatefulWidget {
  final List<Destination> items;
  final ValueChanged<Destination> onTap;

  const DestinationStackCards({
    super.key,
    required this.items,
    required this.onTap,
  });

  @override
  State<DestinationStackCards> createState() => _DestinationStackCardsState();
}

class _DestinationStackCardsState extends State<DestinationStackCards>
    with SingleTickerProviderStateMixin {
  static const double _split = 0.42;

  late final AnimationController _controller;
  late List<int> _order;

  _Mode _mode = _Mode.idle;
  double _dx = 0;
  double _startDx = 0;
  double _startP = 0;
  double _dir = 1;

  double _cardWidth = 300;
  double _flyDistance = 420;

  bool get _canSwipe => widget.items.length > 1;

  double get _commitDistance => _cardWidth * 0.28;

  @override
  void initState() {
    super.initState();
    _order = List<int>.generate(widget.items.length, (i) => i);
    _controller = AnimationController(vsync: this)
      ..addStatusListener(_onStatus);
  }

  @override
  void didUpdateWidget(covariant DestinationStackCards oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!listEquals(oldWidget.items, widget.items)) {
      _controller.stop();
      _mode = _Mode.idle;
      _dx = 0;
      _order = List<int>.generate(widget.items.length, (i) => i);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;

    setState(() {
      if (_mode == _Mode.flying) {
        _order = [..._order.skip(1), _order.first];
      }
      _mode = _Mode.idle;
      _dx = 0;
    });
  }

  void _onDragStart(DragStartDetails details) {
    if (!_canSwipe || _mode != _Mode.idle) return;

    setState(() {
      _mode = _Mode.dragging;
      _dx = 0;
    });
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_mode != _Mode.dragging) return;

    setState(() => _dx += details.delta.dx);
  }

  void _finishDrag(double velocity) {
    if (_mode != _Mode.dragging) return;

    final sameDirection = velocity == 0 || velocity.sign == _dx.sign;
    final commits =
        _dx.abs() > _commitDistance ||
        (velocity.abs() > 700 && _dx.abs() > 24 && sameDirection);

    _startDx = _dx;
    _startP = (_dx.abs() / _commitDistance).clamp(0.0, 1.0).toDouble();

    if (commits) {
      _dir = _dx != 0 ? _dx.sign : (velocity >= 0 ? 1 : -1);
      _mode = _Mode.flying;
      _controller.duration = const Duration(milliseconds: 640);
    } else {
      _mode = _Mode.settling;
      _controller.duration = const Duration(milliseconds: 320);
    }

    setState(() {});
    _controller.forward(from: 0);
  }

  void _flyOut(double direction) {
    if (!_canSwipe || _mode != _Mode.idle) return;

    _startDx = 0;
    _startP = 0;
    _dir = direction;
    _mode = _Mode.flying;
    _controller.duration = const Duration(milliseconds: 640);

    setState(() {});
    _controller.forward(from: 0);
  }

  _Pose _slotPose(double slot, double height) {
    final raw = math.max(0.0, slot);
    final s = math.min(raw, _kVisibleDepth.toDouble());

    return _Pose(
      ty: s * (_kPeek + height * _kShrink),
      scale: 1 - _kShrink * s,
      dim: math.min(0.10 * s, 0.45),
      shadow: (_kVisibleDepth + 1 - raw).clamp(0.0, 1.0).toDouble(),
    );
  }

  _Pose _dragPose(double dx) {
    final lift = math.min(dx.abs() * 0.2, _kMaxLift);
    final rotation = ((dx / _cardWidth) * 0.32).clamp(-0.4, 0.4).toDouble();

    return _Pose(tx: dx, ty: -lift, rotation: rotation);
  }

  Widget _buildStack(double cardWidth, double cardHeight, double gutter) {
    final n = widget.items.length;

    double dx = 0;
    double p = 0;
    double u = 0;
    bool phaseB = false;

    switch (_mode) {
      case _Mode.idle:
        break;
      case _Mode.dragging:
        dx = _dx;
        p = (_dx.abs() / _commitDistance).clamp(0.0, 1.0).toDouble();
        break;
      case _Mode.settling:
        final t = Curves.easeOutBack.transform(_controller.value);
        dx = _startDx * (1 - t);
        p = (dx.abs() / _commitDistance).clamp(0.0, 1.0).toDouble();
        break;
      case _Mode.flying:
        final v = _controller.value;

        if (v < _split) {
          final a = Curves.easeOut.transform(v / _split);
          dx = _lerp(_startDx, _dir * _flyDistance, a);
          p = _lerp(_startP, 1, a);
        } else {
          phaseB = true;
          u = Curves.easeOutCubic.transform((v - _split) / (1 - _split));
        }
        break;
    }

    final order = phaseB ? [..._order.skip(1), _order.first] : _order;
    final children = <Widget>[];

    for (var i = n - 1; i >= 0; i--) {
      final item = widget.items[order[i]];
      final _Pose pose;

      if (phaseB && i == n - 1) {
        pose = _Pose.lerp(
          _dragPose(_dir * _flyDistance),
          _slotPose(i.toDouble(), cardHeight),
          u,
        );
      } else if (!phaseB && i == 0) {
        pose = _dragPose(dx);
      } else {
        pose = _slotPose(phaseB ? i.toDouble() : i - p, cardHeight);
      }

      children.add(
        Positioned(
          key: ValueKey(item.id),
          left: gutter,
          top: 0,
          width: cardWidth,
          height: cardHeight,
          child: _Layer(
            item: item,
            pose: pose,
            onTap: (i == 0 && _mode == _Mode.idle)
                ? () => widget.onTap(item)
                : null,
          ),
        ),
      );
    }

    if (_canSwipe) {
      final hintsVisible = _mode == _Mode.idle;

      children.add(
        Positioned(
          left: 0,
          top: cardHeight / 2 - 20,
          width: _kGutter,
          height: 40,
          child: _ArrowHint(
            icon: Icons.arrow_back_ios_new_rounded,
            label: 'Swipe card to the left',
            visible: hintsVisible,
            onTap: () => _flyOut(-1),
          ),
        ),
      );

      children.add(
        Positioned(
          right: 0,
          top: cardHeight / 2 - 20,
          width: _kGutter,
          height: 40,
          child: _ArrowHint(
            icon: Icons.arrow_forward_ios_rounded,
            label: 'Swipe card to the right',
            visible: hintsVisible,
            onTap: () => _flyOut(1),
          ),
        ),
      );
    }

    return Stack(clipBehavior: Clip.none, children: children);
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.items.length;
    _flyDistance = MediaQuery.sizeOf(context).width + 40;

    return LayoutBuilder(
      builder: (context, constraints) {
        final fullWidth = constraints.maxWidth;
        final gutter = _canSwipe ? _kGutter : 0.0;
        final cardWidth = fullWidth - gutter * 2;
        final cardHeight = cardWidth * _kRatio;
        final visibleLayers = math.min(math.max(0, n - 1), _kVisibleDepth);
        final totalHeight = cardHeight + _kPeek * visibleLayers;

        _cardWidth = cardWidth;

        return Semantics(
          container: true,
          label: 'Popular destinations. Swipe left or right to change.',
          child: SizedBox(
            width: fullWidth,
            height: totalHeight,
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragStart: _onDragStart,
              onHorizontalDragUpdate: _onDragUpdate,
              onHorizontalDragEnd: (details) =>
                  _finishDrag(details.primaryVelocity ?? 0),
              onHorizontalDragCancel: () => _finishDrag(0),
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) =>
                    _buildStack(cardWidth, cardHeight, gutter),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ArrowHint extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool visible;
  final VoidCallback onTap;

  const _ArrowHint({
    required this.icon,
    required this.label,
    required this.visible,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: const Duration(milliseconds: 150),
      child: IgnorePointer(
        ignoring: !visible,
        child: Semantics(
          button: true,
          label: label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Center(
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.30),
                ),
                child: Icon(icon, size: 13, color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Layer extends StatelessWidget {
  final Destination item;
  final _Pose pose;
  final VoidCallback? onTap;

  const _Layer({required this.item, required this.pose, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(pose.tx, pose.ty),
      child: Transform.rotate(
        angle: pose.rotation,
        alignment: Alignment.bottomCenter,
        child: Transform.scale(
          scale: pose.scale,
          alignment: Alignment.topCenter,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(30),
              boxShadow: pose.shadow > 0
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: 0.16 * pose.shadow,
                        ),
                        blurRadius: 18,
                        offset: const Offset(0, 10),
                      ),
                    ]
                  : null,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: DestinationCard(destination: item, onTap: onTap),
                  ),
                  if (pose.dim > 0)
                    IgnorePointer(
                      child: ColoredBox(
                        color: Colors.black.withValues(alpha: pose.dim),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DestinationStackSkeleton extends StatelessWidget {
  const DestinationStackSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final fullWidth = constraints.maxWidth;
        final cardWidth = fullWidth - _kGutter * 2;
        final cardHeight = cardWidth * _kRatio;

        return Shimmer.fromColors(
          baseColor: const Color(0xFFE2E2E2),
          highlightColor: const Color(0xFFF7F7F7),
          child: SizedBox(
            width: fullWidth,
            height: cardHeight + _kPeek * _kVisibleDepth,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var s = _kVisibleDepth; s >= 0; s--)
                  Positioned(
                    left: _kGutter,
                    top: s * (_kPeek + cardHeight * _kShrink),
                    width: cardWidth,
                    height: cardHeight,
                    child: Transform.scale(
                      scale: 1 - _kShrink * s,
                      alignment: Alignment.topCenter,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}