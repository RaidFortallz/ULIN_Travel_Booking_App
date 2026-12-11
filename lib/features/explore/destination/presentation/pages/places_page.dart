import 'package:flutter_bloc/flutter_bloc.dart';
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

class PlacesPage extends StatefulWidget {
  const PlacesPage({super.key});

  @override
  State<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState extends State<PlacesPage> {
  final DestinationListCubit _cubit = getIt<DestinationListCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load(limit: 50);
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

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
        title: TextCustom("Places", fontSize: 18),
      ),
      body: BlocBuilder<DestinationListCubit, RequestState<List<Destination>>>(
        bloc: _cubit,
        builder: (context, state) {
          if (state.status == RequestStatus.failure) {
            return ErrorRetry(
              message: state.message ?? 'Failed to load destinations.',
              onRetry: () => _cubit.load(limit: 50),
            );
          }

          final items = state.data;

          if (items == null) {
            return const Center(child: CircularProgressIndicator());
          }

          if (items.isEmpty) {
            return Center(
              child: TextCustom(
                "No destinations yet",
                fontSize: 13,
                color: WarnaApp.wrBlack.withValues(alpha: 0.4),
              ),
            );
          }

          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1,
            ),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final destination = items[index];

              return DestinationCard(
                destination: destination,
                onTap: () =>
                    showDestinationPreview(context, destination: destination),
              );
            },
          );
        },
      ),
    );
  }
}