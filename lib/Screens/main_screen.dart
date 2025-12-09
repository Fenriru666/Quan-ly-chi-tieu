// lib/Screens/main_screen.dart
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:dacn_app/l10n/app_localizations.dart';

import 'package:dacn_app/model/transaction.dart';
import 'package:dacn_app/model/category.dart';

import 'package:dacn_app/widgets/reports_tab.dart';
import 'package:dacn_app/widgets/settings_tab.dart';
import 'package:dacn_app/widgets/transactions_tab.dart';
import 'package:dacn_app/Screens/chat_screen.dart';
import 'package:dacn_app/Screens/notification_screen.dart';

import 'package:dacn_app/services/local_storage_service.dart';
import 'package:dacn_app/services/sync_service.dart';

class MainScreen extends StatefulWidget {
  final bool isOffline;
  const MainScreen({super.key, this.isOffline = false});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  String? _userId;

  // State cho Giao dịch
  List<Transaction> _transactions = [];
  StreamSubscription<QuerySnapshot>? _txSubscription;

  // State cho Danh mục
  List<Category> _categories = [];
  Map<String, Category> _categoryMap = {};
  StreamSubscription<QuerySnapshot>? _catSubscription;

  // State cho Ngân sách
  Map<String, double> _budgetMap = {}; // Map<CategoryId, Amount>
  StreamSubscription<QuerySnapshot>? _budgetSubscription;

  // Danh mục dự phòng
  final Category _fallbackCategory = Category(
    id: 'c6',
    title: 'Khác',
    icon: Icons.more_horiz,
    color: Colors.grey,
  );

  @override
  void initState() {
    super.initState();
    if (widget.isOffline) {
      _loadOfflineData();
    } else {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        _userId = user.uid;
        _startListeningTransactions(_userId!);
        _startListeningCategories(_userId!);
        _startListeningBudgets(_userId!);

        // Try to sync if coming online
        SyncService.syncData().then((_) {
          // Refresh data if needed or just let streams handle it
        });
      }
    }
  }

  void _loadOfflineData() {
    setState(() {
      _transactions = LocalStorageService.getTransactions();
      _categories = LocalStorageService.getCategories();

      final tempMap = <String, Category>{};
      for (final cat in _categories) {
        if (cat.id != null) tempMap[cat.id!] = cat;
      }
      if (!tempMap.containsKey('c6')) tempMap['c6'] = _fallbackCategory;
      _categoryMap = tempMap;
    });
  }

  @override
  void dispose() {
    _txSubscription?.cancel();
    _catSubscription?.cancel();
    _budgetSubscription?.cancel();
    super.dispose();
  }

  void _handleStreamError(dynamic error) {
    debugPrint('Firestore error: $error');
    if (mounted && error.toString().contains('permission-denied')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.error +
                ': Database permission denied. Please check Firestore Rules.',
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  void _startListeningBudgets(String userId) {
    _budgetSubscription?.cancel();
    final stream = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('budgets')
        .snapshots();

    _budgetSubscription = stream.listen((snapshot) {
      final newMap = <String, double>{};
      for (var doc in snapshot.docs) {
        newMap[doc.id] = (doc.data()['amount'] ?? 0).toDouble();
      }
      if (mounted) {
        setState(() {
          _budgetMap = newMap;
        });
      }
    }, onError: _handleStreamError);
  }

  void _startListeningCategories(String userId) {
    _catSubscription?.cancel();

    final stream = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('categories')
        .snapshots();

    _catSubscription = stream.listen(
      (snapshot) {
        final list = snapshot.docs
            .map((doc) => Category.fromFirestore(doc))
            .toList();
        final tempMap = <String, Category>{};
        for (final cat in list) {
          if (cat.id != null) tempMap[cat.id!] = cat;
        }
        if (!tempMap.containsKey('c6')) tempMap['c6'] = _fallbackCategory;

        if (mounted) {
          setState(() {
            _categories = list;
            _categoryMap = tempMap;
          });
        }
      },
      onError: (err) {
        _handleStreamError(err);
        if (mounted) {
          setState(() {
            _categoryMap = {'c6': _fallbackCategory};
          });
        }
      },
    );
  }

  void _startListeningTransactions(String userId) {
    _txSubscription?.cancel();
    final stream = FirebaseFirestore.instance
        .collection('users')
        .doc(userId)
        .collection('transactions')
        .orderBy('date', descending: true)
        .snapshots();

    _txSubscription = stream.listen((snapshot) {
      final list = snapshot.docs
          .map((doc) => Transaction.fromFirestore(doc))
          .toList();
      if (mounted) setState(() => _transactions = list);
    }, onError: _handleStreamError);
  }

  String _formatCurrency(double amount) {
    return '${NumberFormat("#,##0", "vi_VN").format(amount)} VNĐ';
  }

  double _calculateBalance() {
    double balance = 0;
    for (final tx in _transactions) {
      if (tx.type == TransactionType.income) {
        balance += tx.amount;
      } else {
        balance -= tx.amount;
      }
    }
    return balance;
  }

  Future<void> _deleteTransaction(String transactionId) async {
    if (widget.isOffline) {
      await LocalStorageService.deleteTransaction(transactionId);
      _loadOfflineData(); // Refresh UI
      return;
    }

    if (_userId == null) return;
    final docRef = FirebaseFirestore.instance
        .collection('users')
        .doc(_userId)
        .collection('transactions')
        .doc(transactionId);

    try {
      final snapshot = await docRef.get();
      if (!snapshot.exists) return;
      final deletedData = snapshot.data()!;
      await docRef.delete();

      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.deleteTransaction),
            action: SnackBarAction(
              label: AppLocalizations.of(context)!.undo,
              onPressed: () => docRef.set(deletedData),
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('Lỗi xóa: $e');
    }
  }

  void _startAddNewTransaction(BuildContext context) async {
    await Navigator.of(context).pushNamed(
      '/add_transaction',
      arguments: {
        'categories': _categories,
        'transaction': null,
        'isOffline': widget.isOffline,
      },
    );
    if (widget.isOffline) _loadOfflineData(); // Refresh if added
  }

  void _startEditTransaction(
    BuildContext context,
    Transaction transaction,
  ) async {
    await Navigator.of(context).pushNamed(
      '/add_transaction',
      arguments: {
        'categories': _categories,
        'transaction': transaction,
        'isOffline': widget.isOffline,
      },
    );
    if (widget.isOffline) _loadOfflineData(); // Refresh if edited
  }

  Widget _buildTransactionsTab() {
    return TransactionsTab(
      transactions: _transactions,
      categoryMap: _categoryMap,
      fallbackCategory: _fallbackCategory,
      currentBalance: _calculateBalance(),
      formatCurrency: _formatCurrency,
      onDelete: _deleteTransaction,
      onEdit: (tx) => _startEditTransaction(context, tx),
      onAdd: () => _startAddNewTransaction(context),
    );
  }

  Widget _buildReportsTab() {
    return ReportsTab(
      transactions: _transactions,
      categoryMap: _categoryMap,
      fallbackCategory: _fallbackCategory,
      budgetMap: _budgetMap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      _buildTransactionsTab(),
      _buildReportsTab(),
      const ChatScreen(),
      SettingsTab(isOffline: widget.isOffline),
    ];

    final List<String> titles = [
      AppLocalizations.of(context)!.transactions,
      AppLocalizations.of(context)!.reports,
      AppLocalizations.of(context)!.assistant,
      AppLocalizations.of(context)!.settings,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            Text(titles[_selectedIndex]),
            if (widget.isOffline)
              const Text(
                '(Offline Mode)',
                style: TextStyle(fontSize: 12, color: Colors.white70),
              ),
          ],
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Theme.of(context).primaryColor,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const NotificationScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: Icon(widget.isOffline ? Icons.login : Icons.logout),
            onPressed: () async {
              if (widget.isOffline) {
                // Go to login to sync
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                  (route) => false,
                );
              } else {
                await FirebaseAuth.instance.signOut();
                if (!context.mounted) return;
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/login',
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
      body: pages[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: const Icon(Icons.account_balance_wallet),
            label: AppLocalizations.of(context)!.transactions,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon: const Icon(Icons.bar_chart),
            label: AppLocalizations.of(context)!.reports,
          ),
          NavigationDestination(
            icon: const Icon(Icons.chat_bubble_outline),
            selectedIcon: const Icon(Icons.chat_bubble),
            label: AppLocalizations.of(context)!.assistant,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: AppLocalizations.of(context)!.settings,
          ),
        ],
      ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton(
              backgroundColor: Colors.teal,
              onPressed: () => _startAddNewTransaction(context),
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
    );
  }
}
