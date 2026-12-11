import 'package:ulin/features/admin/domain/entities/admin_summary.dart';
import 'package:ulin/features/admin/domain/entities/destination_draft.dart';

abstract class AdminRepository {
  Future<AdminSummary> getSummary();

  Future<void> createDestination(DestinationDraft draft);
}
