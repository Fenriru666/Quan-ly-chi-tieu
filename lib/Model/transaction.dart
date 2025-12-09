// lib/Model/transaction.dart
import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionType { income, expense }

class Transaction {
  final String? id;
  final String title;
  final double amount;
  final TransactionType type;
  final DateTime date;
  final String categoryId;
  final String? note;

  // MỚI: Thêm trường phương thức thanh toán
  // Giá trị sẽ là: 'cash' (Tiền mặt), 'card' (Thẻ/NH), 'wallet' (Ví điện tử)
  final String paymentMethod;

  Transaction({
    this.id,
    required this.title,
    required this.amount,
    required this.type,
    required this.date,
    required this.categoryId,
    this.note,
    this.paymentMethod = 'cash', // Mặc định là Tiền mặt
    this.isSynced = true,
  });

  // Helper field to track sync status
  bool isSynced;

  // Helper để lấy Category (nếu cần dùng trực tiếp)
  // (Thực tế chúng ta đang dùng map ở bên ngoài để tra cứu nhanh hơn)

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'amount': amount,
      'type': type.name,
      'date': Timestamp.fromDate(date),
      'categoryId': categoryId,
      'note': note,
      'paymentMethod': paymentMethod, // MỚI: Lưu vào Firestore
    };
  }

  factory Transaction.fromFirestore(DocumentSnapshot doc) {
    Map data = doc.data() as Map<String, dynamic>;
    return Transaction(
      id: doc.id,
      title: data['title'] ?? '',
      amount: (data['amount'] ?? 0.0).toDouble(),
      type: (data['type'] == 'income')
          ? TransactionType.income
          : TransactionType.expense,
      date: (data['date'] as Timestamp).toDate(),
      categoryId: data['categoryId'] ?? 'c6',
      note: data['note'],
      // MỚI: Đọc từ Firestore, nếu dữ liệu cũ chưa có thì mặc định là 'cash'
      paymentMethod: data['paymentMethod'] ?? 'cash',
      isSynced: true,
    );
  }

  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'],
      title: map['title'] ?? '',
      amount: (map['amount'] ?? 0.0).toDouble(),
      type: (map['type'] == 'income')
          ? TransactionType.income
          : TransactionType.expense,
      date: (map['date'] is Timestamp)
          ? (map['date'] as Timestamp).toDate()
          : (map['date'] is DateTime
                ? map['date']
                : DateTime.now()), // Handle both Timestamp and DateTime
      categoryId: map['categoryId'] ?? 'c6',
      note: map['note'],
      paymentMethod: map['paymentMethod'] ?? 'cash',
      isSynced: map['isSynced'] ?? false,
    );
  }
}
