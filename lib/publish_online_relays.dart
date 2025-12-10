import 'dart:convert';
import 'package:ndk/ndk.dart';

/// Publishes the list of online relays as a DVM result event (NIP-90)
/// Uses kind 6xxx (result kind = request kind + 1000)
Future<void> publishOnlineRelays({
  required Ndk ndk,
  required List<String> onlineRelays,
  required List<String> publishRelays,
}) async {
  if (onlineRelays.isEmpty) {
    print('No online relays to publish');
    return;
  }

  if (publishRelays.isEmpty) {
    print('No publish relays configured');
    return;
  }

  final publicKey = ndk.accounts.getPublicKey();
  if (publicKey == null) {
    print('Not logged in, cannot publish');
    return;
  }

  print('Publishing ${onlineRelays.length} online relays as DVM result...');

  final event = Nip01Event(
    pubKey: publicKey,
    kind: 6301,
    tags: [
      ['i', 'online-relays', 'text'],
      ['p', publicKey],
    ],
    content: jsonEncode(onlineRelays),
    createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
  );

  print(event.toJson());

  ndk.broadcast.broadcast(nostrEvent: event, specificRelays: publishRelays);

  print('Published DVM result event: ${event.id}');
}
