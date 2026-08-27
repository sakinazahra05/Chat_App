import 'dart:async';

import 'package:firebase_database/firebase_database.dart';

class PresenceService {
  final FirebaseDatabase _database =
      FirebaseDatabase.instance;

  final String uid;

  StreamSubscription<DatabaseEvent>? _connectionSubscription;

  PresenceService(this.uid);

  DatabaseReference get _statusRef =>
      _database.ref('presence/$uid');

  Future<void> initialize() async {
    final connectedRef =
    _database.ref('.info/connected');

    _connectionSubscription =
        connectedRef.onValue.listen((event) async {
          final value = event.snapshot.value;

          final connected = value == true;

          if (!connected) {
            return;
          }

          // Firebase automatically sets this when
          // the connection is lost.
          await _statusRef.onDisconnect().set({
            'isOnline': false,
            'lastSeen': ServerValue.timestamp,
          });

          // User is currently connected.
          await _statusRef.set({
            'isOnline': true,
            'lastSeen': ServerValue.timestamp,
          });
        });
  }

  Future<void> setOffline() async {
    await _statusRef.set({
      'isOnline': false,
      'lastSeen': ServerValue.timestamp,
    });
  }

  Future<void> dispose() async {
    await _connectionSubscription?.cancel();
    _connectionSubscription = null;
  }
}