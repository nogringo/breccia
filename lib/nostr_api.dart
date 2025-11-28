import 'dart:convert';
import 'package:ndk/ndk.dart';
import 'package:nip77/nip77.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:dotenv/dotenv.dart';
import 'package:nostr_api/models/event_store.dart';
import 'package:nostr_api/models/relay_store.dart';

class NostrApi {
  final DotEnv _env;
  final EventStore _eventStore;
  final RelayStore _relayStore;

  NostrApi(this._env, this._eventStore, this._relayStore);

  List<String> get _storageRelays {
    final relays = _env['STORAGE_RELAYS'] ?? '';
    return relays.split(',').where((r) => r.isNotEmpty).map((r) => r.trim()).toList();
  }

  String normalizeRelayUrl(String url) {
    try {
      var uri = Uri.parse(url.trim());

      final scheme = uri.scheme.toLowerCase();
      final host = uri.host.toLowerCase();

      var port = uri.port;
      if ((scheme == 'wss' && port == 443) || (scheme == 'ws' && port == 80)) {
        port = 0;
      }

      var path = uri.path;
      while (path.endsWith('/')) {
        path = path.substring(0, path.length - 1);
      }

      uri = Uri(
        scheme: scheme,
        host: host,
        port: port == 0 ? null : port,
        path: path,
        query: uri.query.isEmpty ? null : uri.query,
      );

      return uri.toString();
    } catch (e) {
      return url.trim();
    }
  }

  Router get router {
    final router = Router();

    router.get('/relays', _getRelays);

    return router;
  }

  Future<List<Map<String, dynamic>>> syncEvents({
    required Map<String, dynamic> filter,
  }) async {
    final localEvents = await _eventStore.getEventsAsMap();
    final allNeedIds = <String>{};

    print('Storage relays: $_storageRelays');
    print('Local events count: ${localEvents.length}');

    for (final relayUrl in _storageRelays) {
      final client = Nip77Client(relayUrl: relayUrl);

      try {
        await client.connect();
        print('Connected to $relayUrl');

        final syncResult = await client.syncEvents(
          myEvents: localEvents,
          filter: filter,
        );

        print('Need IDs from $relayUrl: ${syncResult.needIds.length}');
        allNeedIds.addAll(syncResult.needIds);

        await client.disconnect();
      } catch (e) {
        print('Error syncing with $relayUrl: $e');
      }
    }

    print('Total need IDs: ${allNeedIds.length}');

    final fetchedEvents = <Map<String, dynamic>>[];

    if (allNeedIds.isNotEmpty) {
      final ndk = Ndk(NdkConfig(
        eventVerifier: Bip340EventVerifier(),
        cache: MemCacheManager(),
        bootstrapRelays: _storageRelays,
      ));

      final idsList = allNeedIds.toList();
      const batchSize = 500;

      for (var i = 0; i < idsList.length; i += batchSize) {
        final batch = idsList.skip(i).take(batchSize).toList();
        print('Fetching batch ${i ~/ batchSize + 1} (${batch.length} IDs)...');

        try {
          final response = ndk.requests.query(
            filters: [Filter(ids: batch)],
          );

          await for (final event in response.stream.timeout(
            const Duration(seconds: 30),
            onTimeout: (sink) => sink.close(),
          )) {
            fetchedEvents.add({
              'id': event.id,
              'pubkey': event.pubKey,
              'created_at': event.createdAt,
              'kind': event.kind,
              'tags': event.tags,
              'content': event.content,
              'sig': event.sig,
            });
          }
        } catch (e) {
          print('Error fetching batch: $e');
        }
      }

      await _eventStore.saveEvents(fetchedEvents);
      print('Fetched events: ${fetchedEvents.length}');

      for (final event in fetchedEvents) {
        final kind = event['kind'] as int;
        if (kind == 10002) {
          final tags = event['tags'] as List;
          for (final tag in tags) {
            if (tag is List && tag.isNotEmpty && tag[0] == 'r' && tag.length > 1) {
              final relayUrl = normalizeRelayUrl(tag[1] as String);
              await _relayStore.incrementUserCount(relayUrl);
            }
          }
        }
      }

      final relayCount = await _relayStore.count();
      print('Total relays stored: $relayCount');
    }

    return fetchedEvents;
  }

  Future<Response> _getRelays(Request request) async {
    final relays = await _relayStore.getAllRelays();

    final relayList = relays.map((r) => r.toMap()).toList();

    return Response.ok(
      jsonEncode({'relays': relayList}),
      headers: {'Content-Type': 'application/json'},
    );
  }
}
