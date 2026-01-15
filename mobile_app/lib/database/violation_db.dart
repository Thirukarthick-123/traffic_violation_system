import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';


part 'violation_db.g.dart';

@collection
class Violation {
  Id id = Isar.autoIncrement;

  late String type; // 'NO_HELMET', 'TRIPLE_RIDING', 'SIGNAL_JUMP'
  late DateTime timestamp;
  double? latitude;
  double? longitude;
  late String imagePath;
  bool isSynced = false;
  DateTime? syncedTime; // New field for 24hr deletion logic
}

class ViolationDatabase {
  static late Isar isar;

  static Future<void> init() async {
    final dir = await getApplicationDocumentsDirectory();
    isar = await Isar.open(
      [ViolationSchema],
      directory: dir.path,
    );
  }

  static Future<void> addViolation(Violation v) async {
    await isar.writeTxn(() async {
      await isar.violations.put(v);
    });
  }

  static Future<List<Violation>> getUnsyncedViolations() async {
    return await isar.violations
        .filter()
        .isSyncedEqualTo(false)
        .findAll();
  }

  // New: Get ALL violations for History Screen
  static Future<List<Violation>> getAllViolations() async {
    return await isar.violations
        .where()
        .sortByTimestampDesc()
        .findAll();
  }

  // New: Delete violations older than 24 hours after sync
  static Future<void> cleanupOldViolations() async {
    final cutoff = DateTime.now().subtract(const Duration(hours: 24));
    
    await isar.writeTxn(() async {
      // Find old synced violations
      final oldViolations = await isar.violations
          .filter()
          .isSyncedEqualTo(true)
          .and()
          .syncedTimeLessThan(cutoff)
          .findAll();

      for (var v in oldViolations) {
        // Delete file
        final file = File(v.imagePath);
        if (await file.exists()) {
           await file.delete();
        }
        // Delete record
        await isar.violations.delete(v.id);
      }
    });
  }
}

