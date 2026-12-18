import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/core/constants/custom_widgets/text_custom.dart';
import 'package:ulin/core/utils/formatters.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/places/places_filter.dart';

class PlacesCategoryBar extends StatefulWidget {
  final Map<String, int> counts;
  final int total;
  final String? selected;
  final ValueChanged<String?> onChanged;

  const PlacesCategoryBar({
    super.key,
    required this.counts,
    required this.total,
    required this.selected,
    required this.onChanged,
  });

  @override
  State<PlacesCategoryBar> createState() => _PlacesCategoryBarState();
}

class _PlacesCategoryBarState extends State<PlacesCategoryBar> {
  final GlobalKey _stackKey = GlobalKey();
  late List<GlobalKey> _keys;
  Rect? _indicator;

  List<String?> get _options => [null, ...widget.counts.keys];

  int get _selectedIndex {
    final index = _options.indexOf(widget.selected);
    return index < 0 ? 0 : index;
  }

  @override
  void initState() {
    super.initState();
    _keys = List.generate(_options.length, (_) => GlobalKey());
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(covariant PlacesCategoryBar oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (_keys.length != _options.length) {
      _keys = List.generate(_options.length, (_) => GlobalKey());
    }

    _scheduleMeasure();
  }

  void _scheduleMeasure() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  void _measure() {
    if (!mounted) return;

    final stackBox = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    final chipContext = _keys[_selectedIndex].currentContext;
    final chipBox = chipContext?.findRenderObject() as RenderBox?;

    if (stackBox == null ||
        chipBox == null ||
        !stackBox.hasSize ||
        !chipBox.hasSize) {
      return;
    }

    final offset = chipBox.localToGlobal(Offset.zero, ancestor: stackBox);
    final rect = offset & chipBox.size;

    if (rect != _indicator) {
      setState(() => _indicator = rect);
    }

    Scrollable.ensureVisible(
      chipContext!,
      alignment: 0.5,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final options = _options;
    final indicator = _indicator;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: 4.w),
      child: Stack(
        key: _stackKey,
        children: [
          if (indicator != null)
            AnimatedPositioned(
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutBack,
              left: indicator.left,
              top: indicator.top,
              width: indicator.width,
              height: indicator.height,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: WarnaApp.wrGreen3,
                  borderRadius: BorderRadius.circular(22.r),
                  boxShadow: [
                    BoxShadow(
                      color: WarnaApp.wrGreen3.withValues(alpha: 0.4),
                      blurRadius: 12.r,
                      offset: Offset(0, 4.h),
                    ),
                  ],
                ),
              ),
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < options.length; i++)
                Padding(
                  padding: EdgeInsets.only(right: 8.w),
                  child: _CategoryChip(
                    key: _keys[i],
                    label: options[i] == null ? 'All' : capitalize(options[i]!),
                    count: options[i] == null
                        ? widget.total
                        : widget.counts[options[i]] ?? 0,
                    selected: i == _selectedIndex,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      widget.onChanged(options[i]);
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
        decoration: BoxDecoration(
          color: selected ? Colors.transparent : Colors.white,
          borderRadius: BorderRadius.circular(22.r),
          border: Border.all(
            color: selected
                ? Colors.transparent
                : WarnaApp.wrGreen3.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(
                fontSize: 13.sp,
                fontWeight: FontWeight.w600,
                color: selected ? Colors.white : WarnaApp.wrGreen3,
              ),
              child: Text(label),
            ),
            SizedBox(width: 6.w),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(
                fontSize: 11.sp,
                color: selected
                    ? Colors.white.withValues(alpha: 0.8)
                    : WarnaApp.wrBlack.withValues(alpha: 0.4),
              ),
              child: Text('$count'),
            ),
          ],
        ),
      ),
    );
  }
}

class PlacesFilterPanel extends StatelessWidget {
  final PlacesFilter filter;
  final PlacesFacets facets;
  final int resultCount;
  final ValueChanged<PlacesFilter> onChanged;
  final VoidCallback onReset;
  final VoidCallback onClose;

  const PlacesFilterPanel({
    super.key,
    required this.filter,
    required this.facets,
    required this.resultCount,
    required this.onChanged,
    required this.onReset,
    required this.onClose,
  });

  String get _priceLabel {
    final from = kPriceLabels[filter.priceFrom];
    final to = kPriceLabels[filter.priceTo];

    if (filter.priceFrom == filter.priceTo) return from;
    return '$from  –  $to';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30.r)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 30.r,
            offset: Offset(0, -8.h),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 10.h, 20.w, 16.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: WarnaApp.wrBlack.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              SizedBox(height: 14.h),
              Row(
                children: [
                  TextCustom(
                    'Filters',
                    fontSize: 20.sp,
                    fontWeight: FontWeight.w600,
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: onClose,
                    child: Container(
                      width: 36.r,
                      height: 36.r,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: WarnaApp.wrBlack.withValues(alpha: 0.06),
                      ),
                      child: Icon(Icons.close_rounded, size: 20.r),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 6.h),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Section(
                        title: 'Region',
                        child: Wrap(
                          spacing: 8.w,
                          runSpacing: 8.h,
                          children: [
                            for (final entry in facets.provinces.entries)
                              _RegionChip(
                                label: entry.key,
                                count: entry.value,
                                selected: filter.provinces.contains(entry.key),
                                onTap: () {
                                  HapticFeedback.selectionClick();

                                  final next = {...filter.provinces};
                                  if (!next.add(entry.key)) {
                                    next.remove(entry.key);
                                  }

                                  onChanged(filter.withProvinces(next));
                                },
                              ),
                          ],
                        ),
                      ),
                      _Section(
                        title: 'Ticket price',
                        trailing: _PricePill(label: _priceLabel),
                        child: _PriceSelector(
                          histogram: facets.histogram,
                          from: filter.priceFrom,
                          to: filter.priceTo,
                          onChanged: (from, to) {
                            if (from == filter.priceFrom &&
                                to == filter.priceTo) {
                              return;
                            }

                            HapticFeedback.selectionClick();
                            onChanged(filter.withPrice(from, to));
                          },
                        ),
                      ),
                      _Section(
                        title: 'Minimum rating',
                        trailing: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: TextCustom(
                            filter.minRating == 0
                                ? 'Any'
                                : '${filter.minRating}+ stars',
                            key: ValueKey(filter.minRating),
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: WarnaApp.wrGreen3,
                          ),
                        ),
                        child: Row(
                          children: [
                            for (var star = 1; star <= 5; star++)
                              _StarButton(
                                filled: star <= filter.minRating,
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  onChanged(
                                    filter.withMinRating(
                                      filter.minRating == star ? 0 : star,
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 14.h),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: _PanelButton(
                      label: 'Reset',
                      filled: false,
                      onTap: onReset,
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    flex: 3,
                    child: _PanelButton(
                      label: resultCount == 1
                          ? 'Show 1 place'
                          : 'Show $resultCount places',
                      filled: true,
                      onTap: onClose,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Widget child;

  const _Section({required this.title, this.trailing, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TextCustom(title, fontSize: 14.sp, fontWeight: FontWeight.w600),
              const Spacer(),
              if (trailing != null) trailing!,
            ],
          ),
          SizedBox(height: 10.h),
          child,
        ],
      ),
    );
  }
}

class _RegionChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _RegionChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: selected
              ? WarnaApp.wrGreen3.withValues(alpha: 0.12)
              : Colors.white,
          borderRadius: BorderRadius.circular(18.r),
          border: Border.all(
            color: selected
                ? WarnaApp.wrGreen3
                : WarnaApp.wrBlack.withValues(alpha: 0.12),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              child: selected
                  ? Padding(
                      padding: EdgeInsets.only(right: 6.w),
                      child: Icon(
                        Icons.check_rounded,
                        size: 14.r,
                        color: WarnaApp.wrGreen3,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            TextCustom(
              label,
              fontSize: 12.sp,
              fontWeight: FontWeight.w500,
              color: selected ? WarnaApp.wrGreen3 : WarnaApp.wrBlack,
            ),
            SizedBox(width: 6.w),
            TextCustom(
              '$count',
              fontSize: 11.sp,
              color: WarnaApp.wrBlack.withValues(alpha: 0.4),
            ),
          ],
        ),
      ),
    );
  }
}

class _PricePill extends StatelessWidget {
  final String label;

  const _PricePill({required this.label});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: Container(
        key: ValueKey(label),
        padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
        decoration: BoxDecoration(
          color: WarnaApp.wrGreen3.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: TextCustom(
          label,
          fontSize: 11.sp,
          fontWeight: FontWeight.w600,
          color: WarnaApp.wrGreen3,
        ),
      ),
    );
  }
}

class _PriceSelector extends StatelessWidget {
  final List<int> histogram;
  final int from;
  final int to;
  final void Function(int from, int to) onChanged;

  const _PriceSelector({
    required this.histogram,
    required this.from,
    required this.to,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final padding = 14.w;
    final maxCount = math.max(1, histogram.reduce(math.max));

    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final track = constraints.maxWidth - padding * 2;

            return SizedBox(
              height: 72.h,
              child: Stack(
                children: [
                  for (var k = 0; k < kPriceBuckets; k++)
                    Positioned(
                      left: padding + k * track / (kPriceBuckets - 1) - 9.w,
                      bottom: 0,
                      width: 18.w,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 320),
                        curve: Curves.easeOutCubic,
                        height: 6.h + 60.h * histogram[k] / maxCount,
                        decoration: BoxDecoration(
                          color: (k >= from && k <= to)
                              ? WarnaApp.wrGreen3
                              : WarnaApp.wrGreen3.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3.r,
            activeTrackColor: WarnaApp.wrGreen3,
            inactiveTrackColor: WarnaApp.wrGreen3.withValues(alpha: 0.18),
            thumbColor: WarnaApp.wrGreen3,
            overlayColor: WarnaApp.wrGreen3.withValues(alpha: 0.12),
            activeTickMarkColor: Colors.white.withValues(alpha: 0.7),
            inactiveTickMarkColor: WarnaApp.wrGreen3.withValues(alpha: 0.3),
            rangeThumbShape: RoundRangeSliderThumbShape(
              enabledThumbRadius: 9.r,
              elevation: 2,
            ),
            overlayShape: RoundSliderOverlayShape(overlayRadius: 14.r),
          ),
          child: RangeSlider(
            values: RangeValues(from.toDouble(), to.toDouble()),
            min: 0,
            max: (kPriceBuckets - 1).toDouble(),
            divisions: kPriceBuckets - 1,
            onChanged: (values) =>
                onChanged(values.start.round(), values.end.round()),
          ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 6.w),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextCustom(
                kPriceLabels.first,
                fontSize: 10.sp,
                color: WarnaApp.wrBlack.withValues(alpha: 0.4),
              ),
              TextCustom(
                kPriceLabels.last,
                fontSize: 10.sp,
                color: WarnaApp.wrBlack.withValues(alpha: 0.4),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StarButton extends StatelessWidget {
  final bool filled;
  final VoidCallback onTap;

  const _StarButton({required this.filled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.only(right: 6.w),
        child: AnimatedScale(
          scale: filled ? 1.12 : 1,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          child: Icon(
            filled ? Icons.star_rounded : Icons.star_border_rounded,
            size: 34.r,
            color: filled
                ? WarnaApp.wrYellow
                : WarnaApp.wrBlack.withValues(alpha: 0.25),
          ),
        ),
      ),
    );
  }
}

class _PanelButton extends StatelessWidget {
  final String label;
  final bool filled;
  final VoidCallback onTap;

  const _PanelButton({
    required this.label,
    required this.filled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 50.h,
        decoration: BoxDecoration(
          color: filled ? WarnaApp.wrGreen3 : Colors.white,
          borderRadius: BorderRadius.circular(16.r),
          border: filled ? null : Border.all(color: WarnaApp.wrGreen3),
        ),
        child: Center(
          child: TextCustom(
            label,
            fontSize: 14.sp,
            fontWeight: FontWeight.w600,
            color: filled ? Colors.white : WarnaApp.wrGreen3,
          ),
        ),
      ),
    );
  }
}
