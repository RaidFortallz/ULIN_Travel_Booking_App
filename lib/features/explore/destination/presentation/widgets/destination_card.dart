import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/core/constants/custom_widgets/text_custom.dart';
import 'package:ulin/features/explore/destination/data/sample_destinations.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';

class DestinationCard extends StatelessWidget {
  final Destination destination;
  final VoidCallback? onTap;
  final double? width;
  final double? height;

  const DestinationCard({
    super.key,
    required this.destination,
    this.onTap,
    this.width,
    this.height,
  });

  Widget _image() {
    if (destination.hasNetworkImage) {
      return CachedNetworkImage(
        imageUrl: destination.image,
        httpHeaders: const {'ngrok-skip-browser-warning': 'true'},
        fit: BoxFit.cover,
        errorWidget: (context, url, error) =>
            Image.asset(kFallbackDestinationImage, fit: BoxFit.cover),
      );
    }

    return Image.asset(destination.image, fit: BoxFit.cover);
  }

  @override
  Widget build(BuildContext context) {
    final filledStars = destination.rating.round();

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        height: height,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _image(),

              Positioned(
                top: 12,
                right: 12,
                child: Image.asset(
                  "assets/images/arrow_north.png",
                  width: 30.w,
                  height: 30.h,
                ),
              ),

              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    color: WarnaApp.wrBlack.withValues(alpha: 0.5),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextCustom(
                        destination.name,
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w600,
                        color: WarnaApp.wrWhite,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),

                      SizedBox(height: 2),

                      Row(
                        children: [
                          Icon(
                            Icons.location_on_outlined,
                            size: 12.sp,
                            color: WarnaApp.wrWhite,
                          ),
                          SizedBox(width: 2),
                          Expanded(
                            child: TextCustom(
                              destination.location,
                              fontSize: 11.sp,
                              color: WarnaApp.wrWhite,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),

                      SizedBox(height: 4),

                      Row(
                        children: List.generate(
                          5,
                          (index) => Icon(
                            Icons.star_rounded,
                            size: 14.sp,
                            color: index < filledStars
                                ? WarnaApp.wrYellow
                                : WarnaApp.wrWhite.withValues(alpha: 0.4),
                          ),
                        ),
                      ),
                    ],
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