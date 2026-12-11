import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ulin/core/constants/colors_theme.dart';
import 'package:ulin/core/constants/custom_widgets/text_custom.dart';
import 'package:ulin/core/di/injection.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';
import 'package:ulin/features/explore/destination/presentation/cubit/saved_destinations_cubit.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/destination_card.dart';
import 'package:ulin/features/explore/destination/presentation/widgets/destination_preview_sheet.dart';

class SavedPage extends StatelessWidget {
  const SavedPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextCustom("Saved", fontSize: 24, fontWeight: FontWeight.w600),

              SizedBox(height: 16),

              Expanded(
                child: BlocBuilder<SavedDestinationsCubit, List<Destination>>(
                  bloc: getIt<SavedDestinationsCubit>(),
                  builder: (context, saved) {
                    if (saved.isEmpty) {
                      return Center(
                        child: TextCustom(
                          "No saved destinations yet",
                          fontSize: 13,
                          color: WarnaApp.wrBlack.withValues(alpha: 0.4),
                        ),
                      );
                    }

                    return GridView.builder(
                      padding: const EdgeInsets.only(bottom: 16),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 1,
                          ),
                      itemCount: saved.length,
                      itemBuilder: (context, index) {
                        final destination = saved[index];

                        return DestinationCard(
                          destination: destination,
                          onTap: () => showDestinationPreview(
                            context,
                            destination: destination,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
