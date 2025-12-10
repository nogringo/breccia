import 'package:sembast/sembast.dart';

class RelayInfo {
  final String url;
  final bool online;
  final int userCount;
  final DateTime lastUpdated;

  RelayInfo({
    required this.url,
    required this.online,
    required this.userCount,
    required this.lastUpdated,
  });

  Map<String, dynamic> toMap() => {
    'url': url,
    'online': online,
    'userCount': userCount,
    'lastUpdated': lastUpdated.toIso8601String(),
  };

  factory RelayInfo.fromMap(Map<String, dynamic> map) => RelayInfo(
    url: map['url'] as String,
    online: map['online'] as bool,
    userCount: map['userCount'] as int,
    lastUpdated: DateTime.parse(map['lastUpdated'] as String),
  );
}

class RelayStore {
  final Database _db;
  final _store = stringMapStoreFactory.store('relays');

  RelayStore(this._db);

  Future<void> saveRelay(RelayInfo relay) async {
    await _store.record(relay.url).put(_db, relay.toMap());
  }

  Future<void> saveRelays(List<RelayInfo> relays) async {
    await _db.transaction((txn) async {
      for (final relay in relays) {
        await _store.record(relay.url).put(txn, relay.toMap());
      }
    });
  }

  Future<List<RelayInfo>> getAllRelays() async {
    final records = await _store.find(_db);
    return records.map((r) => RelayInfo.fromMap(r.value)).toList();
  }

  Future<List<RelayInfo>> getOnlineRelays() async {
    final finder = Finder(filter: Filter.equals('online', true));
    final records = await _store.find(_db, finder: finder);
    return records.map((r) => RelayInfo.fromMap(r.value)).toList();
  }

  Future<RelayInfo?> getRelay(String url) async {
    final record = await _store.record(url).get(_db);
    return record != null ? RelayInfo.fromMap(record) : null;
  }

  Future<void> updateRelayStatus(String url, bool online) async {
    final existing = await getRelay(url);
    if (existing != null) {
      await saveRelay(
        RelayInfo(
          url: url,
          online: online,
          userCount: existing.userCount,
          lastUpdated: DateTime.now(),
        ),
      );
    }
  }

  Future<void> incrementUserCount(String url) async {
    final existing = await getRelay(url);
    if (existing != null) {
      await saveRelay(
        RelayInfo(
          url: url,
          online: existing.online,
          userCount: existing.userCount + 1,
          lastUpdated: DateTime.now(),
        ),
      );
    } else {
      await saveRelay(
        RelayInfo(
          url: url,
          online: true,
          userCount: 1,
          lastUpdated: DateTime.now(),
        ),
      );
    }
  }

  Future<int> count() async {
    return await _store.count(_db);
  }
}
