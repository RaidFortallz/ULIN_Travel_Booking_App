import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination_detail.dart';
import 'package:ulin/features/explore/destination/domain/repositories/destination_repository.dart';

class PopularDetailsState extends Equatable {
  final Map<String, DestinationDetail> details;
  final Set<String> failed;

  const PopularDetailsState({this.details = const {}, this.failed = const {}});

  PopularDetailsState copyWith({
    Map<String, DestinationDetail>? details,
    Set<String>? failed,
  }) {
    return PopularDetailsState(
      details: details ?? this.details,
      failed: failed ?? this.failed,
    );
  }

  @override
  List<Object?> get props => [details, failed];
}

class PopularDetailsCubit extends Cubit<PopularDetailsState> {
  final DestinationRepository _repository;
  final Set<String> _inFlight = {};

  PopularDetailsCubit(this._repository) : super(const PopularDetailsState());

  Future<void> ensure(String id) async {
    if (state.details.containsKey(id) || _inFlight.contains(id)) return;

    _inFlight.add(id);

    if (state.failed.contains(id)) {
      emit(state.copyWith(failed: {...state.failed}..remove(id)));
    }

    try {
      final detail = await _repository.getDetail(id);
      if (isClosed) return;
      emit(state.copyWith(details: {...state.details, id: detail}));
    } catch (_) {
      if (isClosed) return;
      emit(state.copyWith(failed: {...state.failed, id}));
    } finally {
      _inFlight.remove(id);
    }
  }
}