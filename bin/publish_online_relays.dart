import 'package:dotenv/dotenv.dart';
import 'package:ndk/ndk.dart' hide Nip19;
import 'package:ndk/shared/nips/nip01/bip340.dart';
import 'package:nip19/nip19.dart';
import 'package:nostr_api/check_relays_online.dart';
import 'package:nostr_api/fetch_new_events.dart';
import 'package:nostr_api/get_all_relays.dart';
import 'package:nostr_api/no_event_verifier.dart';
import 'package:nostr_api/publish_online_relays.dart';
import 'package:sembast/sembast_io.dart';
import 'package:sembast_cache_manager/sembast_cache_manager.dart';

void main() async {
  final env = DotEnv()..load();
  final nsec = env.getOrElse(
    "NSEC",
    () => "nsec1fm26005z8kclvu0xckhuqq2amqtp5kqtdjmsmc8ug0rureyclf5qc6v9pe",
  );
  final sourceRelays = env
      .getOrElse(
        "SOURCE_RELAYS",
        () => "wss://nostr-01.uid.ovh,wss://nostr-02.uid.ovh",
      )
      .split(",");
  final fetchBatchSize =
      int.tryParse(env.getOrElse("FETCH_BATCH_SIZE", () => "500")) ?? 500;
  final verifyEvents =
      env.getOrElse("VERIFY_EVENTS", () => "false").toLowerCase() == "true";
  final checkBatchSize =
      int.tryParse(env.getOrElse("CHECK_BATCH_SIZE", () => "100")) ?? 100;
  final checkTimeoutSeconds =
      int.tryParse(env.getOrElse("CHECK_TIMEOUT_SECONDS", () => "5")) ?? 5;

  final db = await databaseFactoryIo.openDatabase('data.db');

  final ndk = Ndk(
    NdkConfig(
      eventVerifier: verifyEvents ? Bip340EventVerifier() : NoEventVerifier(),
      cache: SembastCacheManager(db),
    ),
  );

  final privateKey = Nip19.nsecToHex(nsec);
  final publicKey = Bip340.getPublicKey(privateKey);
  ndk.accounts.loginPrivateKey(pubkey: publicKey, privkey: privateKey);

  await fetchNewEvents(
    ndk: ndk,
    sourceRelays: sourceRelays,
    batchSize: fetchBatchSize,
  );

  final allRelays = await getAllRelays(ndk: ndk);

  final onlineRelays = await checkRelaysOnline(
    relays: allRelays,
    batchSize: checkBatchSize,
    timeout: Duration(seconds: checkTimeoutSeconds),
  );
  print('Online relays: ${onlineRelays.length}');

  await publishOnlineRelays(
    ndk: ndk,
    onlineRelays: onlineRelays,
    publishRelays: sourceRelays,
  );

  await ndk.destroy();
  await db.close();
}
