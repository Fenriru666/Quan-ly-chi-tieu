// lib/Widgets/transactions_tab.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:dacn_app/model/transaction.dart';
import 'package:dacn_app/model/category.dart';
import 'package:dacn_app/l10n/app_localizations.dart';

class TransactionsTab extends StatefulWidget {
  final List<Transaction> transactions;
  final Map<String, Category> categoryMap;
  final Category fallbackCategory;
  final double currentBalance;
  final String Function(double) formatCurrency;
  final Future<void> Function(String transactionId) onDelete;
  final void Function(Transaction) onEdit;
  final VoidCallback onAdd;
  final Future<void> Function()? onRefresh;

  const TransactionsTab({
    super.key,
    required this.transactions,
    required this.categoryMap,
    required this.fallbackCategory,
    required this.currentBalance,
    required this.formatCurrency,
    required this.onDelete,
    required this.onEdit,
    required this.onAdd,
    this.onRefresh,
  });

  @override
  State<TransactionsTab> createState() => _TransactionsTabState();
}

class _TransactionsTabState extends State<TransactionsTab> {
  late List<Transaction> _displayList;
  String _searchQuery = '';
  String _selectedCategoryId = 'all';

  DateTime _currentMonth = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  void initState() {
    super.initState();
    _applyFilters();
  }

  @override
  void didUpdateWidget(covariant TransactionsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _applyFilters();
  }

  void _prevMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
      _applyFilters();
    });
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
      _applyFilters();
    });
  }

  void _applyFilters() {
    final source = widget.transactions;
    final q = _searchQuery.trim().toLowerCase();

    final startOfMonth = DateTime(_currentMonth.year, _currentMonth.month, 1);
    final endOfMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month + 1,
      1,
    ).subtract(const Duration(milliseconds: 1));

    final filtered = source.where((tx) {
      final matchesSearch =
          q.isEmpty ||
          tx.title.toLowerCase().contains(q) ||
          (tx.note ?? '').toLowerCase().contains(q);

      final matchesCategory =
          _selectedCategoryId == 'all' || tx.categoryId == _selectedCategoryId;

      final matchesDate =
          !tx.date.isBefore(startOfMonth) && !tx.date.isAfter(endOfMonth);

      return matchesSearch && matchesCategory && matchesDate;
    }).toList();

    setState(() {
      _displayList = filtered;
    });
  }

  double _sumFilteredByType(TransactionType type) {
    double s = 0;
    for (final t in _displayList) {
      if (t.type == type) s += t.amount;
    }
    return s;
  }

  Future<void> _handleDelete(String transactionId, Transaction tx) async {
    await widget.onDelete(transactionId);
  }

  IconData _getPaymentIcon(String method) {
    switch (method) {
      case 'card':
        return Icons.credit_card;
      case 'wallet':
        return Icons.account_balance_wallet;
      case 'cash':
      default:
        return Icons.money;
    }
  }

  String _getDisplayCategoryName(String originalName) {
    final locale = Localizations.localeOf(context).languageCode;
    if (locale == 'vi') return originalName;

    final name = originalName.trim();

    final mapEn = {
      'Ăn uống': 'Food',
      'Đi lại': 'Transport',
      'Nhà ở': 'Housing',
      'Giải trí': 'Entertainment',
      'Lương': 'Salary',
      'Khác': 'Other',
      'Mua sắm': 'Shopping',
      'Y tế': 'Health',
      'Giáo dục': 'Education',
    };

    final mapJa = {
      'Ăn uống': '食事',
      'Đi lại': '交通',
      'Nhà ở': '住宅',
      'Giải trí': '娯楽',
      'Lương': '給料',
      'Khác': 'その他',
      'Mua sắm': '買い物',
      'Y tế': '健康',
      'Giáo dục': '教育',
    };

    if (locale == 'en') return mapEn[name] ?? originalName;
    if (locale == 'ja') return mapJa[name] ?? originalName;

    return originalName;
  }

  Widget _buildBalanceCard() {
    final monthlyIncome = _sumFilteredByType(TransactionType.income);
    final monthlyExpense = _sumFilteredByType(TransactionType.expense);
    final monthlyBalance = monthlyIncome - monthlyExpense;
    final locale = Localizations.localeOf(context).languageCode;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _prevMonth,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                Text(
                  "${AppLocalizations.of(context)!.monthLabel} ${DateFormat('MM/yyyy', locale).format(_currentMonth)}",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _nextMonth,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const Divider(height: 24),

            Row(
              children: [
                const Icon(Icons.account_balance_wallet_outlined, size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppLocalizations.of(context)!.currentMonthBalance,
                        style: TextStyle(
                          fontSize: 14,
                          color: isDark ? Colors.white70 : Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          widget.formatCurrency(monthlyBalance),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: monthlyBalance >= 0
                                ? (isDark ? Colors.white : Colors.black)
                                : Colors.red,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${AppLocalizations.of(context)!.income}: ${widget.formatCurrency(monthlyIncome)}',
                      style: TextStyle(
                        color: isDark ? Colors.greenAccent : Colors.green,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${AppLocalizations.of(context)!.expense}: ${widget.formatCurrency(monthlyExpense)}',
                      style: TextStyle(
                        color: isDark ? Colors.redAccent : Colors.red,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryFilter() {
    final availableCats = <String, String>{
      'all': AppLocalizations.of(context)!.allCategories,
      ...widget.categoryMap.map(
        (id, cat) => MapEntry(id, _getDisplayCategoryName(cat.title)),
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButton<String>(
        value: _selectedCategoryId,
        underline: const SizedBox(),
        isExpanded: true,
        items: availableCats.entries.map((e) {
          return DropdownMenuItem<String>(
            value: e.key,
            child: Text(e.value, overflow: TextOverflow.ellipsis),
          );
        }).toList(),
        onChanged: (val) {
          if (val == null) return;
          _selectedCategoryId = availableCats.containsKey(val) ? val : 'all';
          _applyFilters();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildBalanceCard(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Column(
            children: [
              TextField(
                decoration: InputDecoration(
                  hintText: AppLocalizations.of(context)!.searchTransaction,
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                  border: const OutlineInputBorder(),
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 12,
                  ),
                ),
                onChanged: (val) {
                  _searchQuery = val;
                  _applyFilters();
                },
              ),
              const SizedBox(height: 8),
              SizedBox(width: double.infinity, child: _buildCategoryFilter()),
            ],
          ),
        ),

        const SizedBox(height: 12),

        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              if (widget.onRefresh != null) {
                await widget.onRefresh!();
              }
            },
            child: _displayList.isEmpty
                ? _buildEmptyState(context)
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: _displayList.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (ctx, index) {
                      final tx = _displayList[index];
                      final cat =
                          widget.categoryMap[tx.categoryId] ??
                          widget.fallbackCategory;

                      final paymentIcon = _getPaymentIcon(tx.paymentMethod);

                      return Dismissible(
                        key: Key(tx.id ?? index.toString()),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) {
                          _handleDismiss(tx);
                        },
                        background: Container(
                          padding: const EdgeInsets.only(right: 20),
                          alignment: Alignment.centerRight,
                          decoration: BoxDecoration(
                            color: Colors.red.shade700,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.delete_forever,
                            color: Colors.white,
                          ),
                        ),
                        child: Material(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => widget.onEdit(tx),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              leading: CircleAvatar(
                                backgroundColor: cat.color.withOpacity(0.2),
                                child: Icon(cat.icon, color: cat.color),
                              ),
                              title: Text(
                                tx.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Row(
                                children: [
                                  Icon(
                                    paymentIcon,
                                    size: 14,
                                    color: Colors.grey,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${DateFormat.yMd(Localizations.localeOf(context).toString()).format(tx.date)} • ${_getDisplayCategoryName(cat.title)}',
                                  ),
                                ],
                              ),
                              trailing: Text(
                                '${tx.type == TransactionType.income ? '+' : '-'} ${widget.formatCurrency(tx.amount)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: tx.type == TransactionType.income
                                      ? Colors.green
                                      : Colors.red,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  void _handleDismiss(Transaction tx) {
    if (tx.id != null) {
      _handleDelete(tx.id!, tx);
    }
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.calendar_month_outlined,
              size: 88,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 16),
            Text(
              '${AppLocalizations.of(context)!.monthLabel} ${DateFormat('MM/yyyy').format(_currentMonth)} ${AppLocalizations.of(context)!.noSpending}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: widget.onAdd,
              icon: const Icon(Icons.add),
              label: const Text('Thêm giao dịch mới'),
            ),
          ],
        ),
      ),
    );
  }
}
