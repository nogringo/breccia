import 'package:sembast/sembast.dart';

class EventStore {
  final Database _db;
  final _store = stringMapStoreFactory.store('events');

  EventStore(this._db);

  Future<void> saveEvent(Map<String, dynamic> event) async {
    final id = event['id'] as String;
    await _store.record(id).put(_db, event);
  }

  Future<void> saveEvents(List<Map<String, dynamic>> events) async {
    await _db.transaction((txn) async {
      for (final event in events) {
        final id = event['id'] as String;
        await _store.record(id).put(txn, event);
      }
    });
  }

  Future<Map<String, dynamic>?> getEvent(String id) async {
    return await _store.record(id).get(_db);
  }

  Future<List<Map<String, dynamic>>> getAllEvents() async {
    final records = await _store.find(_db);
    return records.map((r) => r.value).toList();
  }

  Future<List<Map<String, dynamic>>> getEventsByKind(int kind) async {
    final finder = Finder(filter: Filter.equals('kind', kind));
    final records = await _store.find(_db, finder: finder);
    return records.map((r) => r.value).toList();
  }

  Future<Map<String, int>> getEventsAsMap() async {
    final records = await _store.find(_db);
    final map = <String, int>{};
    for (final record in records) {
      final id = record.key;
      final createdAt = record.value['created_at'] as int;
      map[id] = createdAt;
    }
    return map;
  }

  Future<bool> hasEvent(String id) async {
    final record = await _store.record(id).get(_db);
    return record != null;
  }

  Future<int> count() async {
    return await _store.count(_db);
  }
}
