import 'package:flutter/material.dart';
// Định nghĩa loại giao dịch
enum TransactionType { income, expense }

// Mô hình Danh mục
class Category {
  final String id;
  final String title;
  final IconData icon;
  final Color color;

  Category({
    required this.id,
    required this.title,
    required this.icon,
    required this.color,
  });
}

// Dữ liệu Danh mục mặc định (sẽ được dùng chung)
final List<Category> availableCategories = [
  Category(id: 'c1', title: 'Ăn uống', icon: Icons.fastfood, color: Colors.orange),
  Category(id: 'c2', title: 'Đi lại', icon: Icons.directions_bus, color: Colors.blue),
  Category(id: 'c3', title: 'Nhà ở', icon: Icons.home, color: Colors.purple),
  Category(id: 'c4', title: 'Giải trí', icon: Icons.movie, color: Colors.pink),
  Category(id: 'c5', title: 'Lương', icon: Icons.attach_money, color: Colors.green),
  Category(id: 'c6', title: 'Khác', icon: Icons.more_horiz, color: Colors.grey),
];

// Mô hình Giao dịch
class Transaction {
  final String title;
  final double amount;
  final TransactionType type;
  final DateTime date;
  final Category category; // Thêm trường Category
  final String? note; // Ghi chú (tùy chọn)

  Transaction({
    required this.title,
    required this.amount,
    required this.type,
    required this.date,
    required this.category,
    this.note,
  });
}