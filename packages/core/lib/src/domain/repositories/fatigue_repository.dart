import '../entities/fatigue_entry_entity.dart';

abstract class FatigueRepository {
  Future<void> append(FatigueEntryEntity entry);

  Future<List<FatigueEntryEntity>> readAll();
}
