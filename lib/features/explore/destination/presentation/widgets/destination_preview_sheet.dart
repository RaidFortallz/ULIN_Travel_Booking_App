import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smooth_sheets/smooth_sheets.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/core/constants/custom_widgets/text_custom.dart';

Future<void> showDestinationPreview(
  BuildContext context, {
  required String id,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    ModalSheetRoute<void>(
      swipeDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (context) => DestinationPreviewSheet(id: id),
    ),
  );
}

class DestinationPreviewSheet extends StatelessWidget {
  final String id;
  const DestinationPreviewSheet({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    final topGap = MediaQuery.viewPaddingOf(context).top + 60;
    final sheetHeight = MediaQuery.sizeOf(context).height - topGap;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Sheet(
      decoration: MaterialSheetDecoration(
        size: SheetSize.fit,
        color: WarnaApp.wrWhite,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        clipBehavior: Clip.antiAlias,
      ),
      child: SizedBox(
        height: sheetHeight,
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: sheetHeight * 0.42,
              child: Image.asset(
                "assets/images/places/gunung.jpeg",
                fit: BoxFit.cover,
              ),
            ),

            Positioned(
              top: sheetHeight * 0.36,
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottomInset),
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(26),
                  ),
                  color: WarnaApp.wrWhite,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextCustom(
                          "The Nautilus \nMaldives",
                          fontSize: 26,
                          fontWeight: FontWeight.w500,
                        ),
                        TextCustom("rp85/Day"),
                      ],
                    ),
                    SizedBox(height: 16),

                    TextCustom(
                      "Overview",
                      fontSize: 18,
                      color: WarnaApp.wrBlue,
                    ),

                    SizedBox(height: 13),

                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Image.asset(
                          "assets/images/time.png",
                          width: 26.h,
                          height: 26.h,
                        ),

                        SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextCustom("DURATION"),
                            TextCustom("3 Days"),
                          ],
                        ),

                        SizedBox(width: 18),

                        Image.asset(
                          "assets/images/star.png",
                          width: 26.h,
                          height: 26.h,
                        ),

                        SizedBox(width: 8),

                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextCustom("RATING"),
                            TextCustom("5.0   (2.9k Reviews)"),
                          ],
                        ),
                      ],
                    ),

                    SizedBox(height: 20),

                    TextCustom(
                      "The Nautilus is a privately-owned luxury resort in the Baa atoll UNESCO biosphere reserve, near Hanifaru Bay where you can swim with manta rays in season. This natural island has its own outstanding coral reef just metres from its beaches.",
                      color: WarnaApp.wrGrey,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                    ),

                    const Spacer(),

                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 156.w,
                            height: 48.h,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(30),
                              color: WarnaApp.wrBlue,
                            ),
                            child: Center(
                              child: TextCustom(
                                "Book Now",
                                fontSize: 16,
                                color: WarnaApp.wrWhite,
                              ),
                            ),
                          ),

                          SizedBox(height: 15),

                          GestureDetector(
                            onTap: () {
                              final router = GoRouter.of(context);
                              Navigator.of(context).pop();
                              router.push('/destination/$id');
                            },
                            child: Container(
                              width: 156.w,
                              height: 48.h,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(color: WarnaApp.wrBlue),
                                color: WarnaApp.wrWhite,
                              ),
                              child: Center(
                                child: TextCustom(
                                  "More Details",
                                  fontSize: 16,
                                  color: WarnaApp.wrBlue,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Positioned(
              top: 16,
              left: 16,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: WarnaApp.wrWhite.withValues(alpha: 0.85),
                  ),
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 18,
                    color: WarnaApp.wrBlack,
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
