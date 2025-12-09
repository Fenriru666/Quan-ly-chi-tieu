// lib/Model/budget.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class Budget {
  final String categoryId; // ID của danh mục (ví dụ: 'c1', 'c2')
  final double amount;     // Số tiền giới hạn (ví dụ: 3,000,000)

  Budget({
    required this.categoryId,
    required this.amount,
  });

  // Tạo đối tượng từ Firestore
  // Chúng ta sẽ dùng ID của document làm categoryId luôn cho tiện
  factory Budget.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Budget(
      categoryId: doc.id, 
      amount: (data['amount'] ?? 0.0).toDouble(),
    );
  }

  // Chuyển đổi sang Map để lưu vào Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'amount': amount,
      // Chúng ta không cần lưu categoryId vào field 
      // vì nó đã là tên của document rồi.
    };
  }
}