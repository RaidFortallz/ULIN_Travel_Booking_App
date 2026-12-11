import 'package:ulin/core/state/request_cubit.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';
import 'package:ulin/features/explore/destination/domain/repositories/destination_repository.dart';

class DestinationListCubit extends RequestCubit<List<Destination>> {
  final DestinationRepository _repository;

  DestinationListCubit(this._repository);

  Future<void> load({int limit = 10}) {
    return run(() => _repository.getDestinations(limit: limit));
  }
}