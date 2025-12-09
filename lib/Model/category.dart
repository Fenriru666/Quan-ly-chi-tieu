// lib/Model/category.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class Category {
  // ID có thể null (nullable) vì ID tài liệu được quản lý riêng
  final String? id;
  final String title;
  final IconData icon;
  final Color color;

  Category({
    this.id, // Cập nhật: cho phép id null
    required this.title,
    required this.icon,
    required this.color,
  });

  // MỚI: Factory constructor để tạo Category từ Firestore
  // Hàm này sẽ "dịch" dữ liệu thô từ Firestore
  factory Category.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Category(
      id: doc.id, // Lấy ID của tài liệu
      title: data['title'] ?? 'Lỗi Tên',
      color: Color(data['colorValue'] ?? 0xFFBDBDBD), // Màu xám nếu lỗi
      icon: IconData(
        data['iconCodePoint'] ?? Icons.error.codePoint, // Icon lỗi
        fontFamily: data['iconFontFamily'] ?? 'MaterialIcons',
      ),
    );
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'],
      title: map['title'] ?? 'Lỗi Tên',
      color: Color(map['colorValue'] ?? 0xFFBDBDBD),
      icon: IconData(
        map['iconCodePoint'] ?? Icons.error.codePoint,
        fontFamily: map['iconFontFamily'] ?? 'MaterialIcons',
      ),
    );
  }

  // MỚI: Hàm để chuyển đổi Category sang Map (để ghi vào Firestore)
  // (Chúng ta đã dùng hàm tương tự trong category_management_page)
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'colorValue': color.toARGB32(),
      'iconCodePoint': icon.codePoint,
      'iconFontFamily': icon.fontFamily,
    };
  }
}

// ----- DỮ LIỆU CŨ (SẼ KHÔNG DÙNG NỮA SAU KHI HOÀN THÀNH BƯỚC 4) -----
// Chúng ta giữ lại map này để 'register_page.dart' (từ Bước 2)
// vẫn có thể dùng nó để tạo danh mục mặc định cho người dùng mới.
final Map<String, Category> availableCategories = {
  'c1': Category(
    id: 'c1',
    title: 'Ăn uống',
    icon: Icons.fastfood,
    color: Colors.orange,
  ),
  'c2': Category(
    id: 'c2',
    title: 'Đi lại',
    icon: Icons.directions_bus,
    color: Colors.blue,
  ),
  'c3': Category(
    id: 'c3',
    title: 'Nhà ở',
    icon: Icons.home,
    color: Colors.purple,
  ),
  'c4': Category(
    id: 'c4',
    title: 'Giải trí',
    icon: Icons.movie,
    color: Colors.pink,
  ),
  'c5': Category(
    id: 'c5',
    title: 'Lương',
    icon: Icons.attach_money,
    color: Colors.green,
  ),
  'c6': Category(
    id: 'c6',
    title: 'Khác',
    icon: Icons.more_horiz,
    color: Colors.grey,
  ),
};
