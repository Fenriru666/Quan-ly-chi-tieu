// lib/Screens/add_transaction_page.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;

import 'package:dacn_app/model/category.dart';
import 'package:dacn_app/model/transaction.dart';
import 'package:dacn_app/services/local_storage_service.dart';

class AddTransactionPage extends StatefulWidget {
  final Map<String, dynamic>? arguments;
  const AddTransactionPage({Key? key, this.arguments}) : super(key: key);

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  DateTime _selectedDate = DateTime.now();

  TransactionType _type = TransactionType.expense;
  late Category _selectedCategory;

  // MỚI: Biến lưu phương thức thanh toán
  String _paymentMethod = 'cash';

  List<Category> _availableCategories = [];
  bool _isLoading = false;
  Transaction? _editingTransaction;
  bool _isInitialized = false;
  bool _isOffline = false;

  @override
  void initState() {
    super.initState();
    _processArguments();
  }

  void _processArguments() {
    if (_isInitialized) return;
    final args = widget.arguments;

    if (args != null) {
      _isOffline = args['isOffline'] ?? false;
      _availableCategories =
          (args['categories'] as List<dynamic>?)
              ?.whereType<Category>()
              .toList() ??
          [];
      _editingTransaction = args['transaction'] as Transaction?;

      if (_editingTransaction != null) {
        final tx = _editingTransaction!;
        _amountController.text = tx.amount.toString();
        if (tx.amount % 1 == 0) {
          _amountController.text = tx.amount.toInt().toString();
        }
        _noteController.text = tx.note ?? '';
        _selectedDate = tx.date;
        _type = tx.type;
        _paymentMethod = tx.paymentMethod; // MỚI: Load phương thức cũ

        _selectedCategory = _availableCategories.firstWhere(
          (cat) => cat.id == tx.categoryId,
          orElse: () => _getDefaultCategory(),
        );
      } else {
        _selectedCategory = _getDefaultCategory();
      }
    } else {
      _selectedCategory = _getDefaultCategory(isError: true);
    }
    _isInitialized = true;
  }

  Category _getDefaultCategory({bool isError = false}) {
    if (_availableCategories.isNotEmpty) {
      final fallback = _availableCategories.firstWhere(
        (cat) => cat.id == 'c6',
        orElse: () => _availableCategories.first,
      );
      return fallback;
    }
    return Category(
      id: 'error',
      title: isError ? 'Lỗi Tải Danh Mục' : 'Khác',
      icon: isError ? Icons.error : Icons.more_horiz,
      color: Colors.red,
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).primaryColor,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _saveTransaction() async {
    final enteredAmount = double.tryParse(_amountController.text) ?? 0.0;
    if (enteredAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng nhập số tiền hợp lệ')),
      );
      return;
    }
    if (_selectedCategory.id == 'error') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể lưu: Lỗi tải danh mục')),
      );
      return;
    }

    // Cảnh báo ngày tháng
    final now = DateTime.now();
    if (_selectedDate.month != now.month || _selectedDate.year != now.year) {
      final bool? confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Xác nhận thời gian'),
          content: Text(
            'Bạn đang chọn ngày ${DateFormat('dd/MM/yyyy').format(_selectedDate)}.\n'
            'Ngày này không thuộc tháng hiện tại. Bạn có chắc chắn muốn lưu không?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text('Vẫn lưu'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }

    final noteText = _noteController.text.trim();
    final title = noteText.isNotEmpty ? noteText : _selectedCategory.title;
    final user = FirebaseAuth.instance.currentUser;
    if (!_isOffline && user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Bạn chưa đăng nhập')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_isOffline) {
        // OFFLINE SAVE
        final newTx = Transaction(
          id: _editingTransaction?.id, // Keep ID if editing
          title: title,
          amount: enteredAmount,
          type: _type,
          date: _selectedDate,
          categoryId: _selectedCategory.id ?? 'c6',
          note: noteText.isNotEmpty ? noteText : null,
          paymentMethod: _paymentMethod,
          isSynced: false,
        );

        await LocalStorageService.saveTransaction(newTx);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Đã lưu (Offline)'),
              backgroundColor: Colors.orange,
            ),
          );
          Navigator.of(context).pop(true);
        }
      } else {
        // ONLINE SAVE (Existing Logic)
        final txMap = {
          'title': title,
          'amount': enteredAmount,
          'note': noteText.isNotEmpty ? noteText : null,
          'type': _type == TransactionType.income ? 'income' : 'expense',
          'date': Timestamp.fromDate(_selectedDate),
          'categoryId': _selectedCategory.id,
          'paymentMethod': _paymentMethod,
        };

        final coll = FirebaseFirestore.instance
            .collection('users')
            .doc(user!.uid)
            .collection('transactions');

        if (_editingTransaction != null && _editingTransaction!.id != null) {
          await coll.doc(_editingTransaction!.id).update(txMap);
          if (mounted)
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Đã cập nhật'),
                backgroundColor: Colors.green,
              ),
            );
        } else {
          await coll.add(txMap);
          if (mounted)
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Đã thêm mới'),
                backgroundColor: Colors.green,
              ),
            );
        }
        if (mounted) Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
        );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // MỚI: Widget chọn Nguồn tiền
  Widget _buildPaymentMethodSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Nguồn tiền:',
          style: TextStyle(fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          children: [
            _buildChoiceChip('cash', 'Tiền mặt', Icons.money),
            _buildChoiceChip('card', 'Ngân hàng', Icons.credit_card),
            _buildChoiceChip(
              'wallet',
              'Ví điện tử',
              Icons.account_balance_wallet,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildChoiceChip(String value, String label, IconData icon) {
    final isSelected = _paymentMethod == value;
    return ChoiceChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: isSelected ? Colors.white : Colors.grey),
          const SizedBox(width: 6),
          Text(label),
        ],
      ),
      selected: isSelected,
      selectedColor: Theme.of(context).primaryColor,
      labelStyle: TextStyle(
        color: isSelected
            ? Colors.white
            : Theme.of(context).textTheme.bodyMedium?.color,
      ),
      onSelected: (bool selected) {
        if (selected) setState(() => _paymentMethod = value);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoryList = _availableCategories;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _editingTransaction == null
              ? 'Thêm giao dịch'
              : 'Chỉnh sửa giao dịch',
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : !_isInitialized
          ? const Center(child: Text('Đang tải danh mục...'))
          : SingleChildScrollView(
              // Thêm Scroll để không bị che khi bàn phím hiện
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Nhập tiền
                  TextField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Số tiền',
                      prefixText: '₫ ',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 16,
                      ),
                    ),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal,
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 2. Chọn Loại (Thu/Chi)
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<TransactionType>(
                          title: const Text('Chi tiêu'),
                          value: TransactionType.expense,
                          groupValue: _type,
                          contentPadding: EdgeInsets.zero,
                          onChanged: (val) {
                            if (val != null) setState(() => _type = val);
                          },
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<TransactionType>(
                          title: const Text('Thu nhập'),
                          value: TransactionType.income,
                          groupValue: _type,
                          contentPadding: EdgeInsets.zero,
                          onChanged: (val) {
                            if (val != null) setState(() => _type = val);
                          },
                        ),
                      ),
                    ],
                  ),

                  const Divider(),

                  // 3. Chọn Danh mục
                  DropdownButtonFormField<Category>(
                    decoration: const InputDecoration(
                      labelText: 'Danh mục',
                      border: OutlineInputBorder(),
                    ),
                    value: _selectedCategory,
                    isExpanded: true,
                    items: categoryList.map((Category cat) {
                      return DropdownMenuItem<Category>(
                        value: cat,
                        child: Row(
                          children: [
                            Icon(cat.icon, color: cat.color),
                            const SizedBox(width: 12),
                            Text(cat.title),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (Category? newValue) {
                      if (newValue != null)
                        setState(() => _selectedCategory = newValue);
                    },
                  ),
                  const SizedBox(height: 16),

                  // 4. MỚI: Chọn Nguồn tiền
                  _buildPaymentMethodSelector(),
                  const SizedBox(height: 16),

                  // 5. Ghi chú
                  TextField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                      labelText: 'Ghi chú (tùy chọn)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 6. Chọn ngày
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Ngày: ${DateFormat.yMd('vi_VN').format(_selectedDate)}',
                        style: const TextStyle(fontSize: 16),
                      ),
                      OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(Icons.calendar_today, size: 18),
                        label: const Text('Chọn ngày'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // 7. Nút Lưu
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _saveTransaction,
                      child: Text(
                        _editingTransaction == null
                            ? 'LƯU GIAO DỊCH'
                            : 'LƯU THAY ĐỔI',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
