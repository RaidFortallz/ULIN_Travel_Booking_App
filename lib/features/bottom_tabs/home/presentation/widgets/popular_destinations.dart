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
import 'package:ulin/features/explore/destination/presentation/widgets/destination_card.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/destination_preview_sheet.dart';

class PopularDestinations extends StatefulWidget {
  const PopularDestinations({super.key});

  @override
  State<PopularDestinations> createState() => _PopularDestinationsState();
}

class _PopularDestinationsState extends State<PopularDestinations> {
  final DestinationListCubit _cubit = getIt<DestinationListCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load(limit: 10);
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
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
              onTap: () => context.push('/places'),
              child: TextCustom(
                "See All",
                fontSize: 13,
                color: WarnaApp.wrBlue,
              ),
            ),
          ],
        ),

        SizedBox(height: 12),

        BlocBuilder<DestinationListCubit, RequestState<List<Destination>>>(
          bloc: _cubit,
          builder: (context, state) {
            if (state.status == RequestStatus.failure) {
              return SizedBox(
                height: 200.h,
                child: ErrorRetry(
                  message: state.message ?? 'Failed to load destinations.',
                  onRetry: () => _cubit.load(limit: 10),
                ),
              );
            }

            final items = state.data;

            if (items == null) {
              return SizedBox(
                height: 200.h,
                child: const Center(child: CircularProgressIndicator()),
              );
            }

            if (items.isEmpty) {
              return SizedBox(
                height: 200.h,
                child: Center(
                  child: TextCustom(
                    "No destinations yet",
                    fontSize: 13,
                    color: WarnaApp.wrBlack.withValues(alpha: 0.4),
                  ),
                ),
              );
            }

            return SizedBox(
              height: 200.h,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (context, index) => SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final destination = items[index];

                  return DestinationCard(
                    destination: destination,
                    width: 200.w,
                    height: 200.h,
                    onTap: () => showDestinationPreview(
                      context,
                      destination: destination,
                    ),
                  );
                },
              ),
            );
          },
        ),
      ],
    );
  }
}