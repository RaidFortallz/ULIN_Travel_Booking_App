import 'package:ulin/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:ulin/features/admin/domain/entities/admin_summary.dart';
import 'package:ulin/features/admin/domain/entities/destination_draft.dart';
import 'package:ulin/features/admin/domain/repositories/admin_repository.dart';

class AdminRepositoryImpl implements AdminRepository {
  final AdminRemoteDataSource _remote;

  AdminRepositoryImpl(this._remote);

  @override
  Future<AdminSummary> getSummary() => _remote.getSummary();

  @override
  Future<void> createDestination(DestinationDraft draft) {
    return _remote.createDestination(draft);
  }
}
