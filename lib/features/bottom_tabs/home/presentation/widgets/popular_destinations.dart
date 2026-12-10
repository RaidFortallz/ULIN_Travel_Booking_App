import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/core/constants/custom_widgets/text_custom.dart';
import 'package:ulin/features/explore/destination/data/sample_destinations.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/destination_card.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/destination_preview_sheet.dart';

class PopularDestinations extends StatelessWidget {
  const PopularDestinations({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextCustom(
              "Popular Destinations",
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
            GestureDetector(
              onTap: () {},
              child: TextCustom(
                "See All",
                fontSize: 13,
                color: WarnaApp.wrBlue,
              ),
            ),
          ],
        ),

        SizedBox(height: 12),

        DestinationCard(
          destination: kSampleDestination,
          width: 200.w,
          height: 200.h,
          onTap: () =>
              showDestinationPreview(context, id: kSampleDestination.id),
        ),
      ],
    );
  }
}
