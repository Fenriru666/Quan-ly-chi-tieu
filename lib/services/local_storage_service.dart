import 'package:hive_flutter/hive_flutter.dart';
import 'package:dacn_app/model/transaction.dart';
import 'package:dacn_app/model/category.dart';

class LocalStorageService {
  static const String _transactionBoxName = 'offline_transactions';
  static const String _categoryBoxName = 'offline_categories';

  static Future<void> init() async {
    await Hive.initFlutter();
    await Hive.openBox<Map>(_transactionBoxName);
    await Hive.openBox<Map>(_categoryBoxName);
  }

  static Box<Map> get _transactionBox => Hive.box<Map>(_transactionBoxName);
  static Box<Map> get _categoryBox => Hive.box<Map>(_categoryBoxName);

  // --- Transactions ---

  static Future<void> saveTransaction(Transaction transaction) async {
    // Generate a temporary ID if not present
    final id =
        transaction.id ?? 'local_${DateTime.now().millisecondsSinceEpoch}';

    // Convert to Map using toJson.
    // Note: Transaction.toJson returns Map<String, dynamic>, but Hive stores Map.
    final data = transaction.toJson();
    data['id'] = id; // Ensure ID is saved
    data['isSynced'] = false; // Mark as unsynced

    await _transactionBox.put(id, data);
  }

  static List<Transaction> getTransactions() {
    return _transactionBox.values.map((data) {
      // Cast to Map<String, dynamic> for fromJson
      final map = Map<String, dynamic>.from(data);
      // We need to adapt fromJson to handle local map structure if it differs from Firestore
      // But our fromJson expects DocumentSnapshot usually.
      // We should probably add a fromMap factory to Transaction model.
      // For now, let's assume we will add Transaction.fromMap
      return Transaction.fromMap(map);
    }).toList();
  }

  static Future<void> deleteTransaction(String id) async {
    await _transactionBox.delete(id);
  }

  static Future<void> clearTransactions() async {
    await _transactionBox.clear();
  }

  // --- Categories ---

  static Future<void> saveCategory(Category category) async {
    final id =
        category.id ?? 'local_cat_${DateTime.now().millisecondsSinceEpoch}';
    final data = category
        .toFirestore(); // Reusing toFirestore which returns Map
    data['id'] = id;
    await _categoryBox.put(id, data);
  }

  static List<Category> getCategories() {
    return _categoryBox.values.map((data) {
      final map = Map<String, dynamic>.from(data);
      return Category.fromMap(map);
    }).toList();
  }
}
