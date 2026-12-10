import 'package:flutter_bloc/flutter_bloc.dart';

import 'dart:math' as math;
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/core/constants/custom_widgets/text_custom.dart';
import 'package:ulin/core/di/injection.dart';
import 'package:ulin/features/explore/destination/data/sample_destinations.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';
import 'package:ulin/features/explore/destination/presentation/cubit/saved_destinations_cubit.dart';

const String _description =
    "Each of the 26 houses is a suite with separate living and bedrooms, as well as personal butler, private pool and ocean views. In every house guests can enjoy free wifi, complimentary water, tea, coffee and soft drinks, bottle of champagne on arrival.";

const List<String> _photos = [
  "assets/images/places/gunung.jpeg",
  "assets/images/places/gunung.jpeg",
  "assets/images/places/gunung.jpeg",
  "assets/images/places/gunung.jpeg",
  "assets/images/places/gunung.jpeg",
  "assets/images/places/gunung.jpeg",
];

class DestinationDetailPage extends StatefulWidget {
  final String id;

  const DestinationDetailPage({super.key, required this.id});

  @override
  State<DestinationDetailPage> createState() => _DestinationDetailPageState();
}

class _DestinationDetailPageState extends State<DestinationDetailPage> {
  final SavedDestinationsCubit _saved = getIt<SavedDestinationsCubit>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: WarnaApp.wrBody,
        centerTitle: true,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
        ),
        title: TextCustom("Details", fontSize: 18),
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 3, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                height: 290.h,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: BorderRadiusGeometry.circular(30),
                        child: Image.asset(
                          "assets/images/places/gunung.jpeg",
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 14,
                      right: 14,
                      child:
                          BlocBuilder<
                            SavedDestinationsCubit,
                            List<Destination>
                          >(
                            bloc: _saved,
                            builder: (context, saved) => _LoveButton(
                              isSaved: saved.any(
                                (d) => d.id == kSampleDestination.id,
                              ),
                              onTap: () => _saved.toggle(kSampleDestination),
                            ),
                          ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 18),

              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: _IconLabel(
                        icon: Icons.wifi_rounded,
                        iconSize: 20,
                        iconColor: WarnaApp.wrBlack,
                        label: "Free Wifi",
                        fontSize: 12,
                      ),
                    ),
                  ),

                  _IconLabel(
                    icon: Icons.coffee_rounded,
                    iconSize: 20,
                    iconColor: WarnaApp.wrBlack,
                    label: "Free Breakfast",
                    fontSize: 12,
                  ),

                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: _IconLabel(
                        icon: Icons.star_rate_rounded,
                        iconSize: 20,
                        iconColor: WarnaApp.wrYellow,
                        label: "5.0",
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),

              SizedBox(height: 12),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextCustom(
                    "The Nautilus Maldives",
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                  TextCustom(
                    "Rp85/Day",
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ],
              ),

              SizedBox(height: 5),

              _IconLabel(
                icon: Icons.location_on_outlined,
                iconSize: 18,
                iconColor: WarnaApp.wrBlue,
                label: "The Nautilus Maldives, Baa Atoll",
                fontSize: 10,
                textColor: WarnaApp.wrBlack.withValues(alpha: 0.4),
                gap: 0,
              ),

              SizedBox(height: 12),

              TextCustom(
                "Description",
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: WarnaApp.wrBlue,
              ),

              SizedBox(height: 5),

              _ExpandableText(
                text: _description,
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: WarnaApp.wrBlack.withValues(alpha: 0.4),
              ),

              SizedBox(height: 10),

              TextCustom(
                "Photos",
                fontSize: 16.sp,
                fontWeight: FontWeight.w500,
                color: WarnaApp.wrBlue,
              ),

              SizedBox(height: 10),

              const _PhotoGallery(photos: _photos),

              SizedBox(height: 18),

              Center(
                child: Container(
                  width: 156,
                  height: 48,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    color: WarnaApp.wrGreen2,
                  ),
                  child: Center(
                    child: TextCustom(
                      "Book Now",
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: WarnaApp.wrWhite,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LoveButton extends StatelessWidget {
  final bool isSaved;
  final VoidCallback onTap;

  const _LoveButton({required this.isSaved, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: WarnaApp.wrWhite,
          border: Border.all(color: WarnaApp.wrRed, width: 1.5),
        ),
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Icon(
              Icons.favorite_rounded,
              key: ValueKey(isSaved),
              size: 20,
              color: isSaved ? WarnaApp.wrRed : WarnaApp.wrGrey,
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpandableText extends StatefulWidget {
  final String text;
  final double fontSize;
  final FontWeight fontWeight;
  final Color color;
  final int collapsedMaxLines;

  const _ExpandableText({
    required this.text,
    required this.fontSize,
    required this.fontWeight,
    required this.color,
  }) : collapsedMaxLines = 3;

  @override
  State<_ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<_ExpandableText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final style = DefaultTextStyle.of(context).style.copyWith(
          fontSize: widget.fontSize,
          fontWeight: widget.fontWeight,
        );

        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: style),
          maxLines: widget.collapsedMaxLines,
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: constraints.maxWidth);

        final overflows = painter.didExceedMaxLines;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              alignment: Alignment.topCenter,
              child: TextCustom(
                widget.text,
                fontSize: widget.fontSize,
                fontWeight: widget.fontWeight,
                color: widget.color,
                maxLines: _expanded ? null : widget.collapsedMaxLines,
                overflow: _expanded
                    ? TextOverflow.visible
                    : TextOverflow.ellipsis,
              ),
            ),
            if (overflows) ...[
              SizedBox(height: 4),
              GestureDetector(
                onTap: () => setState(() => _expanded = !_expanded),
                child: TextCustom(
                  _expanded ? "Read less" : "Read more",
                  fontSize: widget.fontSize + 1,
                  fontWeight: FontWeight.w500,
                  color: WarnaApp.wrBlue,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _PhotoGallery extends StatefulWidget {
  final List<String> photos;

  const _PhotoGallery({required this.photos});

  @override
  State<_PhotoGallery> createState() => __PhotoGalleryState();
}

class __PhotoGalleryState extends State<_PhotoGallery> {
  static const double _itemWidth = 80;
  static const double _itemHeight = 95;
  static const double _gap = 8;

  final PageController _controller = PageController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openPhoto(String path) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.75),
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(20),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(path, fit: BoxFit.contain),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: GestureDetector(
                onTap: () => Navigator.of(dialogContext).pop(),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: WarnaApp.wrBlack.withValues(alpha: 0.55),
                  ),
                  child: Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: WarnaApp.wrWhite,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _thumbnail(String path) {
    return GestureDetector(
      onTap: () => _openPhoto(path),
      child: SizedBox(
        width: _itemWidth,
        height: _itemHeight,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(25),
          child: Image.asset(path, fit: BoxFit.cover),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.photos.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final perPage = ((constraints.maxWidth + _gap) / (_itemWidth + _gap))
            .floor()
            .clamp(1, widget.photos.length)
            .toInt();
        final pageCount = (widget.photos.length / perPage).ceil();

        return Column(
          children: [
            SizedBox(
              height: _itemHeight,
              child: PageView.builder(
                controller: _controller,
                itemCount: pageCount,
                itemBuilder: (context, page) {
                  final start = page * perPage;
                  final end = math.min(start + perPage, widget.photos.length);

                  return Row(
                    children: [
                      for (var i = start; i < end; i++) ...[
                        if (i > start) const SizedBox(width: _gap),
                        _thumbnail(widget.photos[i]),
                      ],
                    ],
                  );
                },
              ),
            ),

            if (pageCount > 1) ...[
              const SizedBox(height: 10),
              SmoothPageIndicator(
                controller: _controller,
                count: pageCount,
                effect: ExpandingDotsEffect(
                  dotHeight: 3,
                  dotWidth: 8,
                  expansionFactor: 3,
                  spacing: 6,
                  activeDotColor: WarnaApp.wrGreen3,
                  dotColor: WarnaApp.wrGreen3.withValues(alpha: 0.25),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _IconLabel extends StatelessWidget {
  final IconData icon;
  final double iconSize;
  final Color iconColor;
  final String label;
  final double fontSize;
  final Color textColor;
  final double gap;

  const _IconLabel({
    required this.icon,
    required this.iconSize,
    required this.iconColor,
    required this.label,
    required this.fontSize,
    this.textColor = WarnaApp.wrBlack,
    this.gap = 6,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: iconSize, color: iconColor),
        SizedBox(width: gap),
        TextCustom(label, fontSize: fontSize, color: textColor),
      ],
    );
  }
}
