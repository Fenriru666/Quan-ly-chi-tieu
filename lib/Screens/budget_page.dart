// lib/Screens/budget_page.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import 'package:dacn_app/model/category.dart';

class BudgetPage extends StatefulWidget {
  const BudgetPage({super.key});

  @override
  State<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends State<BudgetPage> {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  String? _userId;

  // Lưu trữ ngân sách hiện tại: Map<CategoryId, Amount>
  Map<String, double> _budgetMap = {};

  @override
  void initState() {
    super.initState();
    final user = _auth.currentUser;
    if (user != null) {
      _userId = user.uid;
      _listenToBudgets();
    }
  }

  // Lắng nghe thay đổi từ collection 'budgets'
  void _listenToBudgets() {
    if (_userId == null) return;
    
    _firestore
        .collection('users')
        .doc(_userId)
        .collection('budgets')
        .snapshots()
        .listen((snapshot) {
      final newMap = <String, double>{};
      for (var doc in snapshot.docs) {
        // ID của document chính là ID của Category
        newMap[doc.id] = (doc.data()['amount'] ?? 0).toDouble();
      }
      if (mounted) {
        setState(() {
          _budgetMap = newMap;
        });
      }
    });
  }

  // Hàm hiển thị Dialog để nhập số tiền
  void _showSetBudgetDialog(Category category, double currentAmount) {
    final controller = TextEditingController(
      text: currentAmount > 0 ? currentAmount.toStringAsFixed(0) : '',
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(category.icon, color: category.color),
            const SizedBox(width: 8),
            Expanded(child: Text('Ngân sách: ${category.title}')),
          ],
        ),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly, // Chỉ cho nhập số nguyên
          ],
          decoration: const InputDecoration(
            labelText: 'Nhập giới hạn chi tiêu (tháng)',
            suffixText: 'VNĐ',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              final amount = double.tryParse(controller.text) ?? 0;
              await _saveBudget(category.id!, amount);
              if (mounted) Navigator.pop(ctx);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  // Lưu ngân sách vào Firestore
  Future<void> _saveBudget(String categoryId, double amount) async {
    if (_userId == null) return;
    
    final docRef = _firestore
        .collection('users')
        .doc(_userId)
        .collection('budgets')
        .doc(categoryId);

    if (amount <= 0) {
      // Nếu nhập 0 hoặc xóa trắng, ta xóa ngân sách (hủy giới hạn)
      await docRef.delete();
    } else {
      // Lưu số tiền
      await docRef.set({'amount': amount});
    }
  }

  String _formatCurrency(double amount) {
    return NumberFormat.currency(locale: 'vi_VN', symbol: '₫').format(amount);
  }

  @override
  Widget build(BuildContext context) {
    if (_userId == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thiết lập Ngân sách'),
      ),
      // Lấy danh sách Categories để hiển thị
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('users')
            .doc(_userId)
            .collection('categories')
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data!.docs;
          final categories = docs
              .map((d) => Category.fromFirestore(d))
              .toList();

          if (categories.isEmpty) {
            return const Center(child: Text('Chưa có danh mục nào.'));
          }

          return ListView.builder(
            itemCount: categories.length,
            itemBuilder: (ctx, index) {
              final cat = categories[index];
              // Lấy ngân sách hiện tại từ Map (nếu có)
              final budgetAmount = _budgetMap[cat.id] ?? 0;
              final hasBudget = budgetAmount > 0;

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: cat.color.withOpacity(0.2),
                  child: Icon(cat.icon, color: cat.color),
                ),
                title: Text(cat.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                  hasBudget 
                    ? 'Hạn mức: ${_formatCurrency(budgetAmount)}' 
                    : 'Chưa thiết lập',
                  style: TextStyle(color: hasBudget ? Colors.green : Colors.grey),
                ),
                trailing: const Icon(Icons.edit, color: Colors.grey),
                onTap: () => _showSetBudgetDialog(cat, budgetAmount),
              );
            },
          );
        },
      ),
    );
  }
}