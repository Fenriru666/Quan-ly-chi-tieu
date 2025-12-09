import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dacn_app/l10n/app_localizations.dart';
import 'package:dacn_app/Screens/user_details_screen.dart';
import 'package:dacn_app/Screens/support_chat_screen.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppLocalizations.of(context)!.adminPortal),
          bottom: TabBar(
            tabs: [
              Tab(text: AppLocalizations.of(context)!.userManagement),
              Tab(text: AppLocalizations.of(context)!.supportRequests),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: AppLocalizations.of(context)!.logout,
              onPressed: () {
                Navigator.of(context).pushReplacementNamed('/login');
              },
            ),
          ],
        ),
        body: const TabBarView(
          children: [_UserListTab(), _SupportRequestsTab()],
        ),
      ),
    );
  }
}

class _UserListTab extends StatelessWidget {
  const _UserListTab();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return Center(child: Text('Error: ${snapshot.error}'));
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());

        final users = snapshot.data!.docs;

        return ListView.builder(
          itemCount: users.length,
          itemBuilder: (context, index) {
            final user = users[index].data() as Map<String, dynamic>;
            final email = user['email'] ?? 'No Email';
            String displayName = user['displayName'] ?? 'No Name';
            if (displayName.trim().isEmpty) {
              displayName = 'No Name';
            }

            return ListTile(
              leading: CircleAvatar(
                child: Text(
                  displayName.isNotEmpty ? displayName[0].toUpperCase() : '?',
                ),
              ),
              title: Text(displayName),
              subtitle: Text(email),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => UserDetailsScreen(
                      userId: users[index].id,
                      userData: user,
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _SupportRequestsTab extends StatelessWidget {
  const _SupportRequestsTab();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('support_requests')
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return Center(child: Text('Error: ${snapshot.error}'));
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());

        final requests = snapshot.data!.docs;

        if (requests.isEmpty) {
          return const Center(child: Text("No requests"));
        }

        return ListView.builder(
          itemCount: requests.length,
          itemBuilder: (context, index) {
            final data = requests[index].data() as Map<String, dynamic>;
            final email = data['userEmail'] ?? 'Anonymous';
            final content = data['content'] ?? '';
            final timestamp = (data['timestamp'] as Timestamp?)?.toDate();
            final dateStr = timestamp != null
                ? DateFormat('dd/MM/yyyy HH:mm').format(timestamp)
                : '';

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: ListTile(
                title: Text(
                  email,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(content),
                    const SizedBox(height: 4),
                    Text(
                      dateStr,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    if (data['status'] == 'closed')
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text(
                          'Đã hoàn thành',
                          style: TextStyle(
                            color: Colors.grey,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      )
                    else if (data['status'] == 'responded')
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text(
                          'Đã phản hồi',
                          style: TextStyle(
                            color: Colors.green,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                  ],
                ),
                isThreeLine: true,
                trailing: IconButton(
                  icon: const Icon(Icons.chat),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => SupportChatScreen(
                          requestId: requests[index].id,
                          isAdmin: true,
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }
}
