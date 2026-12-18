import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/core/constants/custom_widgets/error_retry.dart';
import 'package:ulin/core/constants/custom_widgets/text_custom.dart';
import 'package:ulin/core/di/injection.dart';
import 'package:ulin/core/state/request_cubit.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';
import 'package:ulin/features/explore/destination/presentation/cubit/destination_list_cubit.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/destination_preview_sheet.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/places/places_bubble_field.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/places/places_filter.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/places/places_filter_widgets.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/places/places_globe_view.dart';

const SystemUiOverlayStyle _darkIcons = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
);

class PlacesPage extends StatefulWidget {
  const PlacesPage({super.key});

  @override
  State<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState extends State<PlacesPage>
    with SingleTickerProviderStateMixin {
  final DestinationListCubit _cubit = getIt<DestinationListCubit>();

  late final AnimationController _panel;
  late final CurvedAnimation _panelCurve;

  PlacesFilter _filter = const PlacesFilter();
  bool _panelOpen = false;
  bool _globe = false;
  bool _globeBuilt = false;

  @override
  void initState() {
    super.initState();

    _panel = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
      reverseDuration: const Duration(milliseconds: 320),
    );
    _panelCurve = CurvedAnimation(
      parent: _panel,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    _cubit.load(limit: 50);
  }

  @override
  void dispose() {
    _panelCurve.dispose();
    _panel.dispose();
    _cubit.close();
    super.dispose();
  }

  void _openPanel() {
    HapticFeedback.lightImpact();
    setState(() => _panelOpen = true);
    _panel.forward();
  }

  void _closePanel() {
    setState(() => _panelOpen = false);
    _panel.reverse();
  }

  void _setFilter(PlacesFilter filter) => setState(() => _filter = filter);

  void _reset() {
    HapticFeedback.lightImpact();
    setState(() => _filter = const PlacesFilter());
  }

  void _setGlobe(bool value) {
    HapticFeedback.selectionClick();

    setState(() {
      _globe = value;
      if (value) _globeBuilt = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_panelOpen,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _closePanel();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: _darkIcons,
        child: Scaffold(
          backgroundColor: WarnaApp.wrBody,
          body:
              BlocBuilder<
                DestinationListCubit,
                RequestState<List<Destination>>
              >(
                bloc: _cubit,
                builder: (context, state) {
                  if (state.status == RequestStatus.failure) {
                    return _Frame(
                      child: ErrorRetry(
                        message:
                            state.message ?? 'Failed to load destinations.',
                        onRetry: () => _cubit.load(limit: 50),
                      ),
                    );
                  }

                  final items = state.data;

                  if (items == null) {
                    return const _Frame(child: PlacesBubbleSkeleton());
                  }

                  if (items.isEmpty) {
                    return _Frame(
                      child: Center(
                        child: TextCustom(
                          "No destinations yet",
                          fontSize: 13.sp,
                          color: WarnaApp.wrBlack.withValues(alpha: 0.4),
                        ),
                      ),
                    );
                  }

                  return _content(context, items);
                },
              ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, List<Destination> items) {
    final facets = PlacesFacets.from(items);
    final matches = items.where(_filter.matches).length;

    final media = MediaQuery.of(context);
    final topPad = media.padding.top;
    final dockBottom = media.padding.bottom + 12.h;
    final dockHeight = 46.h;
    final captionBottom = dockBottom + dockHeight + 12.h;
    final headerTop = topPad + 4.h;
    final headerHeight = 56.h;
    final bodyTop = headerTop + headerHeight + 4.h;

    void openPreview(Destination destination) {
      showDestinationPreview(context, destination: destination);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(child: _Backdrop()),

        AnimatedBuilder(
          animation: _panelCurve,
          builder: (context, child) {
            return Transform.scale(
              scale: 1 - 0.05 * _panelCurve.value,
              child: child,
            );
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                top: bodyTop,
                left: 0,
                right: 0,
                bottom: 0,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedOpacity(
                      opacity: _globe ? 0 : 1,
                      duration: const Duration(milliseconds: 350),
                      child: IgnorePointer(
                        ignoring: _globe,
                        child: TickerMode(
                          enabled: !_globe,
                          child: PlacesBubbleField(
                            items: items,
                            filter: _filter,
                            bottomPadding: captionBottom,
                            onTap: openPreview,
                          ),
                        ),
                      ),
                    ),

                    if (_globeBuilt)
                      AnimatedOpacity(
                        opacity: _globe ? 1 : 0,
                        duration: const Duration(milliseconds: 350),
                        child: IgnorePointer(
                          ignoring: !_globe,
                          child: PlacesGlobeView(
                            items: items,
                            filter: _filter,
                            active: _globe,
                            bottomPadding: captionBottom,
                            onOpen: openPreview,
                            onUnsupported: () => _setGlobe(false),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              if (matches == 0) Center(child: _EmptyState(onClear: _reset)),

              Positioned(
                top: headerTop,
                left: 16.w,
                right: 16.w,
                height: headerHeight,
                child: _Header(
                  matches: matches,
                  globe: _globe,
                  onToggle: _setGlobe,
                ),
              ),

              Positioned(
                left: 16.w,
                right: 12.w,
                bottom: dockBottom,
                height: dockHeight,
                child: Row(
                  children: [
                    _FilterButton(
                      count: _filter.activeCount,
                      onTap: _openPanel,
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: PlacesCategoryBar(
                        counts: facets.categories,
                        total: items.length,
                        selected: _filter.category,
                        onChanged: (category) =>
                            _setFilter(_filter.withCategory(category)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        Positioned.fill(
          child: AnimatedBuilder(
            animation: _panelCurve,
            builder: (context, _) {
              return IgnorePointer(
                ignoring: _panel.isDismissed,
                child: GestureDetector(
                  onTap: _closePanel,
                  child: ColoredBox(
                    color: Colors.black.withValues(
                      alpha: 0.38 * _panelCurve.value,
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AnimatedBuilder(
            animation: _panelCurve,
            builder: (context, child) {
              return IgnorePointer(
                ignoring: _panel.isDismissed,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 1),
                    end: Offset.zero,
                  ).animate(_panelCurve),
                  child: child,
                ),
              );
            },
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: media.size.height * 0.74),
              child: PlacesFilterPanel(
                filter: _filter,
                facets: facets,
                resultCount: matches,
                onChanged: _setFilter,
                onReset: _reset,
                onClose: _closePanel,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Frame extends StatelessWidget {
  final Widget child;

  const _Frame({required this.child});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          SizedBox(
            height: 56.h,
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

class _Backdrop extends StatelessWidget {
  const _Backdrop();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [WarnaApp.wrBody, const Color(0xFFDCEEF1)],
              ),
            ),
          ),
        ),
        Positioned(
          top: -80.r,
          right: -70.r,
          child: _Glow(
            size: 260.r,
            color: WarnaApp.wrGreen3.withValues(alpha: 0.16),
          ),
        ),
        Positioned(
          bottom: 120.h,
          left: -90.r,
          child: _Glow(
            size: 280.r,
            color: const Color(0xFF38A3D8).withValues(alpha: 0.14),
          ),
        ),
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  final double size;
  final Color color;

  const _Glow({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final int matches;
  final bool globe;
  final ValueChanged<bool> onToggle;

  const _Header({
    required this.matches,
    required this.globe,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => context.pop(),
          child: Container(
            width: 44.r,
            height: 44.r,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 12.r,
                  offset: Offset(0, 4.h),
                ),
              ],
            ),
            child: Icon(Icons.arrow_back_ios_new_rounded, size: 18.r),
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextCustom(
                    'Drag to explore',
                    fontSize: 11.sp,
                    color: WarnaApp.wrBlack.withValues(alpha: 0.45),
                  ),
                  TextCustom(
                    'Places',
                    fontSize: 22.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ],
              ),
            ),
          ),
        ),
        _ViewToggle(globe: globe, onChanged: onToggle),
        SizedBox(width: 8.w),
        Container(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 7.h),
          decoration: BoxDecoration(
            color: WarnaApp.wrGreen3.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16.r),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.6),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              );
            },
            child: TextCustom(
              '$matches',
              key: ValueKey(matches),
              fontSize: 13.sp,
              fontWeight: FontWeight.w700,
              color: WarnaApp.wrGreen3,
            ),
          ),
        ),
      ],
    );
  }
}

class _ViewToggle extends StatelessWidget {
  final bool globe;
  final ValueChanged<bool> onChanged;

  const _ViewToggle({required this.globe, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!globe),
      child: Container(
        width: 84.w,
        height: 40.h,
        padding: EdgeInsets.all(4.r),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22.r),
          border: Border.all(color: WarnaApp.wrGreen3.withValues(alpha: 0.25)),
        ),
        child: Stack(
          children: [
            AnimatedAlign(
              alignment: globe ? Alignment.centerRight : Alignment.centerLeft,
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              child: Container(
                width: 36.w,
                height: 32.h,
                decoration: BoxDecoration(
                  color: WarnaApp.wrGreen3,
                  borderRadius: BorderRadius.circular(18.r),
                  boxShadow: [
                    BoxShadow(
                      color: WarnaApp.wrGreen3.withValues(alpha: 0.35),
                      blurRadius: 8.r,
                      offset: Offset(0, 3.h),
                    ),
                  ],
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Center(
                    child: Icon(
                      Icons.bubble_chart_rounded,
                      size: 20.r,
                      color: globe ? WarnaApp.wrGreen3 : Colors.white,
                    ),
                  ),
                ),
                Expanded(
                  child: Center(
                    child: Icon(
                      Icons.public_rounded,
                      size: 20.r,
                      color: globe ? Colors.white : WarnaApp.wrGreen3,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  final int count;
  final VoidCallback onTap;

  const _FilterButton({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 46.r,
        height: 46.r,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: WarnaApp.wrGreen3,
                  boxShadow: [
                    BoxShadow(
                      color: WarnaApp.wrGreen3.withValues(alpha: 0.4),
                      blurRadius: 12.r,
                      offset: Offset(0, 4.h),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.tune_rounded,
                  color: Colors.white,
                  size: 24.r,
                ),
              ),
            ),
            Positioned(
              top: -4.r,
              right: -4.r,
              child: AnimatedScale(
                scale: count > 0 ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutBack,
                child: Container(
                  width: 20.r,
                  height: 20.r,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(color: WarnaApp.wrGreen3, width: 1.5),
                  ),
                  child: Center(
                    child: TextCustom(
                      '$count',
                      fontSize: 10.sp,
                      fontWeight: FontWeight.w700,
                      color: WarnaApp.wrGreen3,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onClear;

  const _EmptyState({required this.onClear});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.travel_explore_rounded,
          size: 54.r,
          color: WarnaApp.wrGreen3.withValues(alpha: 0.5),
        ),
        SizedBox(height: 10.h),
        TextCustom(
          'No places match',
          fontSize: 15.sp,
          fontWeight: FontWeight.w600,
        ),
        SizedBox(height: 4.h),
        TextCustom(
          'Try loosening your filters.',
          fontSize: 12.sp,
          color: WarnaApp.wrBlack.withValues(alpha: 0.5),
        ),
        SizedBox(height: 14.h),
        GestureDetector(
          onTap: onClear,
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
            decoration: BoxDecoration(
              color: WarnaApp.wrGreen3,
              borderRadius: BorderRadius.circular(18.r),
            ),
            child: TextCustom(
              'Clear filters',
              fontSize: 13.sp,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
