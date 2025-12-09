import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class UserDetailsScreen extends StatelessWidget {
  final String userId;
  final Map<String, dynamic> userData;

  const UserDetailsScreen({
    super.key,
    required this.userId,
    required this.userData,
  });

  @override
  Widget build(BuildContext context) {
    final email = userData['email'] ?? 'No Email';
    final displayName = userData['displayName'] ?? 'No Name';
    final createdAt = (userData['createdAt'] as Timestamp?)?.toDate();
    final joinedDate = createdAt != null
        ? DateFormat('dd/MM/yyyy').format(createdAt)
        : 'Unknown';

    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết người dùng')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: CircleAvatar(
                radius: 40,
                child: Text(
                  displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                  style: const TextStyle(fontSize: 32),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                displayName,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Center(
              child: Text(
                email,
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ),
            const SizedBox(height: 32),
            _buildInfoCard('Ngày tham gia', joinedDate, Icons.calendar_today),
            const SizedBox(height: 16),
            const Text(
              'Thống kê giao dịch',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _buildTransactionStats(userId),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String title, String value, IconData icon) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: Colors.teal),
        title: Text(title),
        subtitle: Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
      ),
    );
  }

  Widget _buildTransactionStats(String userId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection('transactions')
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;
        int incomeCount = 0;
        int expenseCount = 0;
        double totalIncome = 0;
        double totalExpense = 0;

        for (var doc in docs) {
          final data = doc.data() as Map<String, dynamic>;
          final type = data['type'] as String?;
          final amount = (data['amount'] as num?)?.toDouble() ?? 0;

          if (type == 'income') {
            incomeCount++;
            totalIncome += amount;
          } else {
            expenseCount++;
            totalExpense += amount;
          }
        }

        final currencyFormat = NumberFormat.currency(
          locale: 'vi_VN',
          symbol: 'đ',
        );

        return Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Thu nhập',
                    incomeCount.toString(),
                    currencyFormat.format(totalIncome),
                    Colors.green,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildStatCard(
                    'Chi tiêu',
                    expenseCount.toString(),
                    currencyFormat.format(totalExpense),
                    Colors.red,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatCard(String title, String count, String total, Color color) {
    return Card(
      color: color.withOpacity(0.1),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text('$count giao dịch', style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 4),
            Text(
              total,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
