import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'storage_service.g.dart';

class Sessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get homeserver => text()();
  TextColumn get userId => text()();
  TextColumn get accessToken => text()();
  TextColumn get deviceId => text()();
}

@DriftDatabase(tables: [Sessions])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => 1;

  Future<int> saveSession(String homeserver, String userId, String accessToken, String deviceId) {
    return into(sessions).insert(SessionsCompanion.insert(
      homeserver: homeserver,
      userId: userId,
      accessToken: accessToken,
      deviceId: deviceId,
    ));
  }

  Future<Session?> getSession() => select(sessions).getSingleOrNull();

  Future<void> deleteSession() => delete(sessions).go();
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationSupportDirectory();
    final file = File(p.join(dbFolder.path, 'db.sqlite'));
    return NativeDatabase(file);
  });
}
