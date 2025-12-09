import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:dacn_app/services/local_storage_service.dart';
import 'package:dacn_app/model/transaction.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class SyncService {
  static Future<void> syncData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // Check connectivity
    final connectivityResult = await Connectivity().checkConnectivity();
    if (connectivityResult.contains(ConnectivityResult.none)) return;

    final localTransactions = LocalStorageService.getTransactions();
    final unsyncedTransactions = localTransactions
        .where((tx) => !tx.isSynced)
        .toList();

    if (unsyncedTransactions.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();
    final userTxCollection = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('transactions');

    for (final tx in unsyncedTransactions) {
      final docRef = userTxCollection.doc(); // Generate new ID for Firestore

      // Create map for Firestore, ensuring we don't send local ID or isSynced flag
      final firestoreData = tx.toJson();
      firestoreData.remove('id');
      firestoreData.remove('isSynced');

      // Convert DateTime back to Timestamp for Firestore if needed,
      // though Firestore handles DateTime usually.
      // Our toJson already does Timestamp conversion.

      batch.set(docRef, firestoreData);
    }

    try {
      await batch.commit();
      // After successful sync, clear local storage or mark as synced.
      // For simplicity in this "Offline First" approach where we switch to online-only when logged in:
      // We can just clear local storage.
      await LocalStorageService.clearTransactions();
    } catch (e) {
      print('Sync failed: $e');
    }
  }
}
