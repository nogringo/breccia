import 'package:ndk/ndk.dart';
import 'package:nip77/nip77.dart';

Future<void> fetchNewEvents({
  required Ndk ndk,
  required List<String> sourceRelays,
}) async {
  for (var relay in sourceRelays) {
    final localEvents = await ndk.config.cache.loadEvents(kinds: [10002]);

    final client = Nip77Client(relayUrl: relay);
    await client.connect();

    final syncResult = await client.syncEvents(
      myEvents: Map.fromEntries(
        localEvents.map((e) => MapEntry(e.id, e.createdAt)),
      ),
      filter: Filter(kinds: [10002]).toJson(),
    );

    await client.disconnect();

    final batchSize = 500;

    print("Need ${syncResult.needIds.length} events");
    for (var i = 0; i < syncResult.needIds.length / batchSize; i++) {
      final batchEvents = syncResult.needIds.sublist(
        i * batchSize,
        (i + 1) * batchSize > syncResult.needIds.length
            ? syncResult.needIds.length
            : (i + 1) * batchSize,
      );
      print("Fetch ${batchEvents.length} events");

      final query = ndk.requests.query(
        filters: [Filter(ids: batchEvents)],
        explicitRelays: [relay],
      );

      await query.future;
    }
  }
}
