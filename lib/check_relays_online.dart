import 'dart:io';

/// Checks if a single relay is online by attempting a WebSocket connection
Future<bool> checkRelayOnline(
  String url, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  try {
    final socket = await WebSocket.connect(url).timeout(timeout);
    await socket.close();
    return true;
  } catch (e) {
    return false;
  }
}

/// Checks all relays and returns only the online ones
/// Processes in batches for efficiency
Future<List<String>> checkRelaysOnline({
  required List<String> relays,
  int batchSize = 100,
  Duration timeout = const Duration(seconds: 5),
}) async {
  final onlineRelays = <String>[];
  final total = relays.length;

  for (var i = 0; i < relays.length; i += batchSize) {
    final batch = relays.sublist(
      i,
      (i + batchSize > relays.length) ? relays.length : i + batchSize,
    );

    final batchNum = (i ~/ batchSize) + 1;
    final totalBatches = (total / batchSize).ceil();
    print('Checking batch $batchNum/$totalBatches (${batch.length} relays)...');

    final results = await Future.wait(
      batch.map((url) async {
        final online = await checkRelayOnline(url, timeout: timeout);
        return MapEntry(url, online);
      }),
    );

    for (final result in results) {
      if (result.value) {
        onlineRelays.add(result.key);
      }
    }

    final checkedSoFar = i + batch.length;
    print(
      'Progress: $checkedSoFar/$total checked, ${onlineRelays.length} online',
    );
  }

  print('Done. ${onlineRelays.length}/$total relays are online.');
  return onlineRelays;
}
