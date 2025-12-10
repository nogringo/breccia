import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:dotenv/dotenv.dart';
import 'package:sembast/sembast_io.dart';
import 'package:nostr_api/nostr_api.dart';
import 'package:nostr_api/models/event_store.dart';
import 'package:nostr_api/models/relay_store.dart';

void main() async {
  final env = DotEnv()..load();

  final port = int.tryParse(env['API_PORT'] ?? '8080') ?? 8080;

  final db = await databaseFactoryIo.openDatabase('data.db');
  final eventStore = EventStore(db);
  final relayStore = RelayStore(db);

  final api = NostrApi(env, eventStore, relayStore);

  final handler = const Pipeline()
      .addMiddleware(logRequests())
      .addHandler(api.router.call);

  final server = await shelf_io.serve(handler, InternetAddress.anyIPv4, port);

  print('Server running on http://${server.address.host}:${server.port}');
  print('GET /relays - Returns list of online Nostr relays');

  // Run sync and checks in background
  api.syncEvents(filter: {'kinds': [10002]}).then((_) {
    print('Sync complete');
    api.checkAllRelays().then((_) {
      api.startRelayChecker();
    });
  });
}
