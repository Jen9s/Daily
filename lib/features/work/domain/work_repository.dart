import 'work_break.dart';
import 'work_day.dart';

/// Work-time records, one live row per 'YYYY-MM-DD'. Implementations soft-delete.
/// All instants are passed and stored in UTC.
abstract class WorkRepository {
  /// Live record for [dateKey], or null. Re-emits on every change.
  Stream<WorkDay?> watchDay(String dateKey);

  /// Live records of all days.
  Stream<List<WorkDay>> watchAll();

  /// Live breaks of [dateKey], oldest first. Re-emits on every change.
  Stream<List<WorkBreak>> watchBreaks(String dateKey);

  /// Sets the arrival, creating the day's record if needed.
  Future<void> setArrival(String dateKey, DateTime at);

  /// Sets the departure, creating the day's record if needed.
  /// Closes an open break at [at].
  Future<void> setDeparture(String dateKey, DateTime at);

  /// Clears the departure. No-op if there is no live record.
  Future<void> clearDeparture(String dateKey);

  /// Opens a break at [at]. No-op if a break is already open, the day has no
  /// arrival, or the day already has a departure.
  Future<void> startBreak(String dateKey, DateTime at);

  /// Closes the open break of [dateKey] at [at]. No-op if none is open.
  Future<void> endBreak(String dateKey, DateTime at);

  /// Soft-deletes one break.
  Future<void> removeBreak(String id);

  /// Soft-deletes the day's record and its breaks. No-op if there is none.
  Future<void> clearDay(String dateKey);
}
