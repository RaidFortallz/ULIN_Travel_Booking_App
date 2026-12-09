import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/core/constants/custom_widgets/text_custom.dart';

class DestinationDetailPage extends StatelessWidget {
  final String id;

  const DestinationDetailPage({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: WarnaApp.wrBody,
        title: Center(child: TextCustom("Details", fontSize: 18)),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              height: 290.h,
              child: ClipRRect(
                borderRadius: BorderRadiusGeometry.circular(30),
                child: Image.asset(
                  "assets/images/places/gunung.jpeg",
                  fit: BoxFit.cover,
                ),
              ),
            ),

            SizedBox(height: 18),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(Icons.wifi_rounded, size: 20, color: WarnaApp.wrBlack),
                SizedBox(width: 6),
                TextCustom("Free Wifi", fontSize: 12),

                Icon(Icons.coffee_rounded, size: 20, color: WarnaApp.wrBlack),
                SizedBox(width: 6),
                TextCustom("Free Breakfast", fontSize: 12),

                Icon(
                  Icons.star_rate_rounded,
                  size: 20,
                  color: WarnaApp.wrYellow,
                ),
                SizedBox(width: 6),
                TextCustom("5.0", fontSize: 12),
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

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 18,
                  color: WarnaApp.wrBlue,
                ),
                TextCustom(
                  "The Nautilus Maldives, Baa Atoll",
                  fontSize: 10,
                  color: WarnaApp.wrBlack.withValues(alpha: 0.4),
                ),
              ],
            ),

            SizedBox(height: 12),

            TextCustom(
              "Description",
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: WarnaApp.wrBlue,
            ),

            SizedBox(height: 5),

            TextCustom(
              "Each of the 26 houses is a suite with separate living and bedrooms, as well as personal butler, private pool and ocean views. In every house guests can enjoy free wifi, complimentary water, tea, coffee and soft drinks, bottle of champagne on arrival Read more",
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: WarnaApp.wrBlack.withValues(alpha: 0.4),
            ),

            SizedBox(height: 10,),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextCustom("Photos", fontSize: 16.sp, fontWeight: FontWeight.w500, color: WarnaApp.wrBlue,),
                TextCustom("See All", fontSize: 14.sp, color: WarnaApp.wrBlue,),
              ],
            ),

            SizedBox(height: 10,),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                  SizedBox(
                    width: 80,
                    height: 95,
                    child: ClipRRect(
                      borderRadius: BorderRadiusGeometry.circular(25),
                      child: Image.asset("assets/images/places/gunung.jpeg", fit: BoxFit.cover,))),

                      SizedBox(width: 8,),

                  SizedBox(
                    width: 80,
                    height: 95,
                    child: ClipRRect(
                      borderRadius: BorderRadiusGeometry.circular(25),
                      child: Image.asset("assets/images/places/gunung.jpeg", fit: BoxFit.cover,)))
              ],
            ),

            SizedBox(height: 14,),

            Center(
              child: Container(
                width: 156,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(30),
                  color: WarnaApp.wrGreen2,
                  
                ), child: Center(
                  child: TextCustom("Book Now", fontSize: 16, fontWeight: FontWeight.w500, color: WarnaApp.wrWhite,),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
