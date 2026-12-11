import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smooth_sheets/smooth_sheets.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/core/constants/custom_widgets/text_custom.dart';
import 'package:ulin/core/di/injection.dart';
import 'package:ulin/core/state/request_cubit.dart';
import 'package:ulin/core/utils/formatters.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination_detail.dart';
import 'package:ulin/features/explore/destination/presentation/cubit/destination_detail_cubit.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/destination_image.dart';

Future<void> showDestinationPreview(
  BuildContext context, {
  required Destination destination,
}) {
  return Navigator.of(context, rootNavigator: true).push(
    ModalSheetRoute<void>(
      swipeDismissible: true,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      builder: (context) => DestinationPreviewSheet(destination: destination),
    ),
  );
}

class DestinationPreviewSheet extends StatefulWidget {
  final Destination destination;

  const DestinationPreviewSheet({super.key, required this.destination});

  @override
  State<DestinationPreviewSheet> createState() =>
      _DestinationPreviewSheetState();
}

class _DestinationPreviewSheetState extends State<DestinationPreviewSheet> {
  final DestinationDetailCubit _cubit = getIt<DestinationDetailCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load(widget.destination.id);
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final destination = widget.destination;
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
              child: DestinationImage(source: destination.image),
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
                child:
                    BlocBuilder<
                      DestinationDetailCubit,
                      RequestState<DestinationDetail>
                    >(
                      bloc: _cubit,
                      builder: (context, state) {
                        final detail = state.data;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: TextCustom(
                                    destination.name,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w500,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                SizedBox(width: 12),
                                TextCustom(
                                  detail == null
                                      ? ''
                                      : formatRupiah(detail.ticketPrice),
                                ),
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
                                Icon(
                                  Icons.category_outlined,
                                  size: 26.h,
                                  color: WarnaApp.wrBlue,
                                ),

                                SizedBox(width: 8),

                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    TextCustom("CATEGORY"),
                                    TextCustom(
                                      capitalize(destination.category),
                                    ),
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
                                    TextCustom(
                                      "${destination.rating.toStringAsFixed(1)}   (${formatCompact(destination.reviewsCount)} Reviews)",
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            SizedBox(height: 20),

                            if (state.status == RequestStatus.failure)
                              GestureDetector(
                                onTap: () => _cubit.load(destination.id),
                                child: TextCustom(
                                  "Failed to load. Tap to try again.",
                                  fontSize: 12,
                                  color: WarnaApp.wrBlue,
                                ),
                              )
                            else if (detail == null)
                              const SizedBox(
                                height: 40,
                                child: Center(
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                              )
                            else
                              TextCustom(
                                detail.description,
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
                                      color: WarnaApp.wrGreen2,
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
                                      router.push(
                                        '/destination/${destination.id}',
                                      );
                                    },
                                    child: Container(
                                      width: 156.w,
                                      height: 48.h,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(30),
                                        border: Border.all(
                                          color: WarnaApp.wrGreen2,
                                        ),
                                        color: WarnaApp.wrWhite,
                                      ),
                                      child: Center(
                                        child: TextCustom(
                                          "More Details",
                                          fontSize: 16,
                                          color: WarnaApp.wrGreen2,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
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
