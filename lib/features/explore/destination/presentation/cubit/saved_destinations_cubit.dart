import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:ulin/features/explore/destination/domain/entities/destination.dart';

class SavedDestinationsCubit extends Cubit<List<Destination>> {
  SavedDestinationsCubit() : super(const []);

  bool isSaved(String id) => state.any((d) => d.id == id,);

  void toggle(Destination destination) {
    if (isSaved(destination.id)) {
      emit(state.where((d) => d.id != destination.id).toList());
    } else {
      emit([destination, ...state]);
    }
  }

  void clear() => emit(const []);
}