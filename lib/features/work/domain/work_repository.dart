import 'work_day.dart';

/// Work-time records, one live row per 'YYYY-MM-DD'. Implementations soft-delete.
/// All instants are passed and stored in UTC.
abstract class WorkRepository {
  /// Live record for [dateKey], or null. Re-emits on every change.
  Stream<WorkDay?> watchDay(String dateKey);

  /// Live records of all days.
  Stream<List<WorkDay>> watchAll();

  /// Sets the arrival, creating the day's record if needed.
  Future<void> setArrival(String dateKey, DateTime at);

  /// Sets the departure, creating the day's record if needed.
  Future<void> setDeparture(String dateKey, DateTime at);

  /// Clears the departure. No-op if there is no live record.
  Future<void> clearDeparture(String dateKey);

  /// Soft-deletes the day's record. No-op if there is none.
  Future<void> clearDay(String dateKey);
}
