import 'package:ndk/ndk.dart';

/// Normalizes a relay URL according to RFC 3986 Section 6
String normalizeRelayUrl(String url) {
  try {
    var uri = Uri.parse(url.trim());

    // Case normalization (6.2.2.1) - scheme and host to lowercase
    final scheme = uri.scheme.toLowerCase();
    final host = uri.host.toLowerCase();

    // Port normalization - remove default ports
    var port = uri.port;
    if ((scheme == 'wss' && port == 443) || (scheme == 'ws' && port == 80)) {
      port = 0;
    }

    // Path normalization (6.2.2.3) - remove trailing slashes
    var path = uri.path;
    while (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }

    uri = Uri(
      scheme: scheme,
      host: host,
      port: port == 0 ? null : port,
      path: path.isEmpty ? null : path,
      query: uri.query.isEmpty ? null : uri.query,
    );

    return uri.toString();
  } catch (e) {
    return url.trim().toLowerCase();
  }
}

/// Returns all relay URLs normalized per RFC 3986 and sorted by most used first
Future<List<String>> getAllRelays({required Ndk ndk}) async {
  final events = await ndk.config.cache.loadEvents(kinds: [10002]);

  final relayCounts = <String, int>{};

  for (final event in events) {
    for (final tag in event.tags) {
      if (tag.isNotEmpty && tag[0] == 'r' && tag.length > 1) {
        final normalizedUrl = normalizeRelayUrl(tag[1]);
        relayCounts[normalizedUrl] = (relayCounts[normalizedUrl] ?? 0) + 1;
      }
    }
  }

  final sortedRelays = relayCounts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  return sortedRelays.map((e) => e.key).toList();
}
