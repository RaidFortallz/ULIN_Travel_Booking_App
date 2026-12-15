import 'dart:async';
import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shimmer/shimmer.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/core/constants/custom_widgets/error_retry.dart';
import 'package:ulin/core/constants/custom_widgets/text_custom.dart';
import 'package:ulin/core/di/injection.dart';
import 'package:ulin/core/state/request_cubit.dart';
import 'package:ulin/core/utils/formatters.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination_detail.dart';
import 'package:ulin/features/explore/destination/presentation/cubit/destination_list_cubit.dart';
import 'package:ulin/features/explore/destination/presentation/cubit/popular_details_cubit.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/destination_image.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/roulette_wheel.dart';

const double _kInfoHeight = 206;
const double _kBarHeight = 56;

const SystemUiOverlayStyle _lightIcons = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
);

const SystemUiOverlayStyle _darkIcons = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
);

class PopularPage extends StatefulWidget {
  const PopularPage({super.key});

  @override
  State<PopularPage> createState() => _PopularPageState();
}

class _PopularPageState extends State<PopularPage> {
  static const int _limit = 7;

  final DestinationListCubit _list = getIt<DestinationListCubit>();
  final PopularDetailsCubit _details = getIt<PopularDetailsCubit>();

  @override
  void initState() {
    super.initState();
    _list.load(limit: _limit);
  }

  @override
  void dispose() {
    _list.close();
    _details.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<DestinationListCubit, RequestState<List<Destination>>>(
      bloc: _list,
      builder: (context, state) {
        final items = state.data;
        final loaded = items != null && items.isNotEmpty;

        Widget body;

        if (state.status == RequestStatus.failure) {
          body = _LightFrame(
            child: ErrorRetry(
              message: state.message ?? 'Failed to load destinations.',
              onRetry: () => _list.load(limit: _limit),
            ),
          );
        } else if (items == null) {
          body = const _LightFrame(child: _PopularSkeleton());
        } else if (items.isEmpty) {
          body = _LightFrame(
            child: Center(
              child: TextCustom(
                "No destinations yet",
                fontSize: 13,
                color: WarnaApp.wrBlack.withValues(alpha: 0.4),
              ),
            ),
          );
        } else {
          body = _PopularContent(
            items: items.take(_limit).toList(),
            details: _details,
          );
        }

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: loaded ? _lightIcons : _darkIcons,
          child: Scaffold(backgroundColor: WarnaApp.wrBody, body: body),
        );
      },
    );
  }
}

class _LightFrame extends StatelessWidget {
  final Widget child;

  const _LightFrame({required this.child});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          SizedBox(
            height: _kBarHeight,
            child: Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded),
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _PopularSkeleton extends StatelessWidget {
  const _PopularSkeleton();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final areaHeight = height - _kInfoHeight - 30;
        final radius = math.min(width * kWheelRadiusFactor, areaHeight * 0.47);
        final centerX = -radius * kWheelCenterShift;
        final centerY = areaHeight / 2;

        Widget bar(double barWidth) => DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
          ),
          child: SizedBox(width: barWidth, height: 20),
        );

        return Shimmer.fromColors(
          baseColor: const Color(0xFFE2E2E2),
          highlightColor: const Color(0xFFF7F7F7),
          child: Stack(
            children: [
              Positioned(
                left: centerX - radius,
                top: centerY - radius,
                width: radius * 2,
                height: radius * 2,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                ),
              ),
              for (final k in [-2, -1, 0, 1, 2])
                Positioned(
                  left: centerX + radius * math.cos(k * 0.5) + kWheelLabelGap,
                  top: centerY + radius * math.sin(k * 0.5) - 10,
                  child: bar(130.0 - k.abs() * 24),
                ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                height: _kInfoHeight,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PopularContent extends StatefulWidget {
  final List<Destination> items;
  final PopularDetailsCubit details;

  const _PopularContent({required this.items, required this.details});

  @override
  State<_PopularContent> createState() => _PopularContentState();
}

class _PopularContentState extends State<_PopularContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro;
  late final CurvedAnimation _backgroundAnim;
  late final CurvedAnimation _wheelAnim;
  late final CurvedAnimation _cardAnim;

  int _active = 0;
  int _direction = 1;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();

    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..forward();

    _backgroundAnim = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0, 0.5, curve: Curves.easeOut),
    );
    _wheelAnim = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.1, 0.65, curve: Curves.easeOutCubic),
    );
    _cardAnim = CurvedAnimation(
      parent: _intro,
      curve: const Interval(0.35, 1, curve: Curves.easeOutQuart),
    );

    _prefetch(0);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      for (final destination in widget.items) {
        if (destination.image.startsWith('http')) {
          precacheImage(
            CachedNetworkImageProvider(
              destination.image,
              headers: const {'ngrok-skip-browser-warning': 'true'},
            ),
            context,
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _backgroundAnim.dispose();
    _wheelAnim.dispose();
    _cardAnim.dispose();
    _intro.dispose();
    super.dispose();
  }

  void _prefetch(int index) {
    final items = widget.items;
    final n = items.length;

    for (final i in {index, (index + 1) % n, (index - 1 + n) % n}) {
      widget.details.ensure(items[i].id);
    }
  }

  void _onIndexChanged(int index) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 90), () {
      if (!mounted) return;

      final n = widget.items.length;
      var diff = (index - _active) % n;
      if (diff > n / 2) diff -= n;

      setState(() {
        _direction = diff >= 0 ? 1 : -1;
        _active = index;
      });

      _prefetch(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final index = _active.clamp(0, items.length - 1).toInt();
    final destination = items[index];

    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    final cardBottom = 16 + bottomPad;

    return Stack(
      fit: StackFit.expand,
      children: [
        FadeTransition(
          opacity: _backgroundAnim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 1.12, end: 1).animate(_backgroundAnim),
            child: _Background(destination: destination, direction: _direction),
          ),
        ),

        Positioned(
          top: topPad + _kBarHeight,
          left: 0,
          right: 0,
          bottom: cardBottom + _kInfoHeight + 14,
          child: FadeTransition(
            opacity: _wheelAnim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(-0.35, 0),
                end: Offset.zero,
              ).animate(_wheelAnim),
              child: RouletteWheel(
                labels: [for (final item in items) item.name],
                onIndexChanged: _onIndexChanged,
              ),
            ),
          ),
        ),

        Positioned(
          left: 16,
          right: 16,
          bottom: cardBottom,
          height: _kInfoHeight,
          child: FadeTransition(
            opacity: _cardAnim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.45),
                end: Offset.zero,
              ).animate(_cardAnim),
              child: BlocBuilder<PopularDetailsCubit, PopularDetailsState>(
                bloc: widget.details,
                builder: (context, state) {
                  return _InfoCard(
                    destination: destination,
                    detail: state.details[destination.id],
                    failed: state.failed.contains(destination.id),
                    onRetry: () => widget.details.ensure(destination.id),
                    onOpen: () =>
                        context.push('/destination/${destination.id}'),
                  );
                },
              ),
            ),
          ),
        ),

        Positioned(
          top: topPad,
          left: 0,
          right: 0,
          height: _kBarHeight,
          child: FadeTransition(
            opacity: _backgroundAnim,
            child: const _TopBar(),
          ),
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Stack(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: GestureDetector(
              onTap: () => context.pop(),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.3),
                  ),
                ),
                child: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          Center(
            child: TextCustom(
              "Popular Destinations",
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _Background extends StatelessWidget {
  final Destination destination;
  final int direction;

  const _Background({required this.destination, required this.direction});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 650),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: Offset(0, 0.05 * direction),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            );
          },
          layoutBuilder: (current, previous) {
            return Stack(
              fit: StackFit.expand,
              children: [...previous, if (current != null) current],
            );
          },
          child: _KenBurns(
            key: ValueKey(destination.id),
            child: DestinationImage(source: destination.image),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.38),
                  Colors.black.withValues(alpha: 0.08),
                  Colors.black.withValues(alpha: 0.50),
                ],
                stops: const [0, 0.45, 1],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Colors.black.withValues(alpha: 0.42),
                  Colors.transparent,
                ],
                stops: const [0, 0.75],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _KenBurns extends StatefulWidget {
  final Widget child;

  const _KenBurns({super.key, required this.child});

  @override
  State<_KenBurns> createState() => _KenBurnsState();
}

class _KenBurnsState extends State<_KenBurns>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 14),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: AnimatedBuilder(
        animation: _controller,
        child: RepaintBoundary(child: widget.child),
        builder: (context, child) {
          final t = Curves.easeInOut.transform(_controller.value);

          return Transform.translate(
            offset: Offset(-10 * t, -8 * t),
            child: Transform.scale(scale: 1.06 + 0.06 * t, child: child),
          );
        },
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final Destination destination;
  final DestinationDetail? detail;
  final bool failed;
  final VoidCallback onRetry;
  final VoidCallback onOpen;

  const _InfoCard({
    required this.destination,
    required this.detail,
    required this.failed,
    required this.onRetry,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
            decoration: BoxDecoration(
              color: WarnaApp.wrWhite,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              transitionBuilder: (child, animation) {
                return FadeTransition(opacity: animation, child: child);
              },
              layoutBuilder: (current, previous) {
                return Stack(
                  alignment: Alignment.topLeft,
                  children: [...previous, if (current != null) current],
                );
              },
              child: _InfoBody(
                key: ValueKey(destination.id),
                destination: destination,
                detail: detail,
                failed: failed,
                onRetry: onRetry,
              ),
            ),
          ),
        ),
        Positioned(top: -26, right: 22, child: _GoButton(onPressed: onOpen)),
      ],
    );
  }
}

class _StaggerIn extends StatelessWidget {
  final int index;
  final Widget child;

  const _StaggerIn({required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    final total = 520 + index * 90;
    final start = (index * 90) / total;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) {
        final t = ((value - start) / (1 - start)).clamp(0.0, 1.0).toDouble();

        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }
}

class _InfoBody extends StatelessWidget {
  final Destination destination;
  final DestinationDetail? detail;
  final bool failed;
  final VoidCallback onRetry;

  const _InfoBody({
    super.key,
    required this.destination,
    required this.detail,
    required this.failed,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final description = detail?.description;

    return SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 56),
            child: _StaggerIn(
              index: 0,
              child: TextCustom(
                destination.name,
                fontSize: 22,
                fontWeight: FontWeight.w600,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),

          const SizedBox(height: 8),

          _StaggerIn(
            index: 1,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: WarnaApp.wrGreen3.withValues(alpha: 0.12),
                  ),
                  child: TextCustom(
                    capitalize(destination.category),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: WarnaApp.wrGreen3,
                  ),
                ),
                const SizedBox(width: 12),
                Icon(Icons.star_rounded, size: 18, color: WarnaApp.wrYellow),
                const SizedBox(width: 3),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: destination.rating),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => TextCustom(
                    value.toStringAsFixed(1),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                TextCustom(
                  "(${formatCompact(destination.reviewsCount)})",
                  fontSize: 11,
                  color: WarnaApp.wrBlack.withValues(alpha: 0.45),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          _StaggerIn(
            index: 2,
            child: SizedBox(
              height: 62,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: failed
                    ? Align(
                        key: const ValueKey('failed'),
                        alignment: Alignment.topLeft,
                        child: GestureDetector(
                          onTap: onRetry,
                          child: TextCustom(
                            "Could not load the description. Tap to retry.",
                            fontSize: 12,
                            color: WarnaApp.wrBlue,
                          ),
                        ),
                      )
                    : description == null
                    ? const _DescriptionShimmer(key: ValueKey('loading'))
                    : Align(
                        key: const ValueKey('text'),
                        alignment: Alignment.topLeft,
                        child: TextCustom(
                          description,
                          fontSize: 12,
                          color: WarnaApp.wrBlack.withValues(alpha: 0.6),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DescriptionShimmer extends StatelessWidget {
  const _DescriptionShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    Widget bar(double widthFactor) => FractionallySizedBox(
      alignment: Alignment.centerLeft,
      widthFactor: widthFactor,
      child: Container(
        height: 11,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );

    return Shimmer.fromColors(
      baseColor: const Color(0xFFE6E6E6),
      highlightColor: const Color(0xFFF6F6F6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(1),
          const SizedBox(height: 8),
          bar(0.92),
          const SizedBox(height: 8),
          bar(0.6),
        ],
      ),
    );
  }
}

class _GoButton extends StatefulWidget {
  final VoidCallback onPressed;

  const _GoButton({required this.onPressed});

  @override
  State<_GoButton> createState() => _GoButtonState();
}

class _GoButtonState extends State<_GoButton> with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _ripple;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );

    _ripple = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    _ripple.dispose();
    super.dispose();
  }

  Future<void> _onTap() async {
    if (_controller.isAnimating) return;

    await _controller.forward(from: 0);
    if (!mounted) return;

    widget.onPressed();
    _controller.reset();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 52,
      height: 52,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _ripple,
              builder: (context, _) {
                final r = Curves.easeOut.transform(_ripple.value);

                return Transform.scale(
                  scale: 1 + 0.6 * r,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: WarnaApp.wrGreen3.withValues(
                          alpha: 0.45 * (1 - r),
                        ),
                        width: 2,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          AnimatedScale(
            scale: _pressed ? 0.9 : 1,
            duration: const Duration(milliseconds: 120),
            child: GestureDetector(
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) => setState(() => _pressed = false),
              onTapCancel: () => setState(() => _pressed = false),
              onTap: _onTap,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final t = _controller.value;
                  final pulse = 1 + 0.18 * math.sin(t * math.pi);

                  double dx;
                  double opacity;

                  if (t < 0.5) {
                    final k = t / 0.5;
                    dx = 14 * k;
                    opacity = 1 - k;
                  } else {
                    final k = (t - 0.5) / 0.5;
                    dx = -14 * (1 - k);
                    opacity = k;
                  }

                  return Transform.scale(
                    scale: pulse,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: WarnaApp.wrGreen3,
                        boxShadow: [
                          BoxShadow(
                            color: WarnaApp.wrGreen3.withValues(alpha: 0.45),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Transform.translate(
                          offset: Offset(dx, 0),
                          child: Opacity(
                            opacity: opacity.clamp(0.0, 1.0).toDouble(),
                            child: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 24,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
