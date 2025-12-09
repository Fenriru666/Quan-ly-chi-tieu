import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:dacn_app/model/transaction.dart';
import 'package:dacn_app/model/category.dart';

class TransactionDetailScreen extends StatelessWidget {
  final String title;
  final List<Transaction> transactions;
  final Map<String, Category> categoryMap;
  final Category fallbackCategory;

  const TransactionDetailScreen({
    Key? key,
    required this.title,
    required this.transactions,
    required this.categoryMap,
    required this.fallbackCategory,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final sortedTransactions = List<Transaction>.from(transactions)
      ..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: sortedTransactions.isEmpty
          ? const Center(child: Text('Không có giao dịch nào'))
          : ListView.builder(
              itemCount: sortedTransactions.length,
              itemBuilder: (context, index) {
                final tx = sortedTransactions[index];
                final cat = categoryMap[tx.categoryId] ?? fallbackCategory;
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: cat.color.withOpacity(0.2),
                      child: Icon(cat.icon, color: cat.color),
                    ),
                    title: Text(
                      tx.title,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(DateFormat('dd/MM/yyyy').format(tx.date)),
                    trailing: Text(
                      '${tx.type == TransactionType.income ? '+' : '-'}${NumberFormat.currency(locale: 'vi_VN', symbol: '₫').format(tx.amount)}',
                      style: TextStyle(
                        color: tx.type == TransactionType.income
                            ? Colors.green
                            : Colors.red,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
