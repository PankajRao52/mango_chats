import 'package:flutter/material.dart';
import '../services/app_backend.dart';
import '../widgets/avatar_widget.dart';

class AdminScreen extends StatefulWidget {
  final AppBackend backend;

  const AdminScreen({super.key, required this.backend});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _currentIndex = 0;
  List<Map<String, dynamic>> _users = [];
  bool _isLoading = true;

  final TextEditingController _announcementController = TextEditingController();

  // Mock Data
  final int _totalMessagesPerDay = 1420;
  final List<Map<String, String>> _reports = [
    {
      'type': 'Account',
      'target': 'Spammer123',
      'reason': 'Sending unsolicited links',
      'status': 'Pending',
    },
    {
      'type': 'Message',
      'target': 'Group: Crypto Bros',
      'reason': 'Inappropriate content',
      'status': 'Pending',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  void _loadUsers() {
    widget.backend.watchActiveUsers().listen(
      (users) {
        if (mounted) {
          setState(() {
            _users = users;
            _isLoading = false;
          });
        }
      },
      onError: (e) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      },
    );
  }

  void _sendAnnouncement() async {
    final text = _announcementController.text.trim();
    if (text.isEmpty) return;

    // Send to general chat
    await widget.backend.sendMessage(
      chatId: widget.backend.generalChatId(),
      text: "📢 [ADMIN ANNOUNCEMENT]: $text",
    );

    _announcementController.clear();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Announcement sent to General Chat'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _removeUser(Map<String, dynamic> user) {
    // In a real scenario, this would delete their auth and firestore doc
    // via a Cloud Function. We will mock it visually for the admin portal.
    setState(() {
      _users.removeWhere((u) => u['uid'] == user['uid']);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Account ${user['displayName']} marked as deleted.'),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  void _takeActionOnReport(int index, String action) {
    setState(() {
      _reports[index]['status'] = action;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Report action taken: $action'),
        backgroundColor: Colors.green,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [_buildDashboardTab(), _buildUsersTab(), _buildReportsTab()];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text(
          'Mango Admin Portal',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF1E293B),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : tabs[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF1E293B),
        selectedItemColor: const Color(0xFF38BDF8),
        unselectedItemColor: Colors.white54,
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people),
            label: 'Manage Users',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.report), label: 'Reports'),
        ],
      ),
    );
  }

  Widget _buildDashboardTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildStatCard(
                title: 'Total Users',
                value: '${_users.length}',
                icon: Icons.group,
                color: Colors.blue,
              ),
              const SizedBox(width: 16),
              _buildStatCard(
                title: 'Msgs / Day',
                value: '$_totalMessagesPerDay',
                icon: Icons.chat,
                color: Colors.green,
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Make Announcement',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              children: [
                TextField(
                  controller: _announcementController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: 'Type announcement here...',
                    hintStyle: TextStyle(color: Colors.white54),
                    border: InputBorder.none,
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                    ),
                    onPressed: _sendAnnouncement,
                    icon: const Icon(Icons.send, size: 16, color: Colors.white),
                    label: const Text(
                      'Broadcast',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          children: [
            Icon(icon, size: 36, color: color),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(color: Colors.white54, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUsersTab() {
    if (_users.isEmpty) {
      return const Center(
        child: Text('No users found.', style: TextStyle(color: Colors.white54)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _users.length,
      itemBuilder: (context, index) {
        final u = _users[index];
        final name = (u['displayName'] ?? 'Unknown').toString();
        final email = (u['email'] ?? 'No email').toString();
        final photo = u['photoURL'] as String?;
        return Card(
          color: const Color(0xFF1E293B),
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: AvatarWidget(avatar: photo ?? '👤', radius: 24),
            title: Text(name, style: const TextStyle(color: Colors.white)),
            subtitle: Text(
              email,
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              tooltip: 'Remove Spam Account',
              onPressed: () => _removeUser(u),
            ),
          ),
        );
      },
    );
  }

  Widget _buildReportsTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _reports.length,
      itemBuilder: (context, index) {
        final report = _reports[index];
        final isResolved = report['status'] != 'Pending';
        return Card(
          color: const Color(0xFF1E293B),
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Reported ${report['type']}',
                      style: const TextStyle(
                        color: Color(0xFF38BDF8),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isResolved
                            ? Colors.green.withValues(alpha: 0.2)
                            : Colors.orange.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        report['status']!,
                        style: TextStyle(
                          color: isResolved ? Colors.green : Colors.orange,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Target: ${report['target']}',
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  'Reason: ${report['reason']}',
                  style: const TextStyle(color: Colors.white54),
                ),
                const SizedBox(height: 16),
                if (!isResolved)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () =>
                            _takeActionOnReport(index, 'Dismissed'),
                        child: const Text(
                          'Dismiss',
                          style: TextStyle(color: Colors.white54),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                        ),
                        onPressed: () =>
                            _takeActionOnReport(index, 'Banned / Deleted'),
                        child: const Text(
                          'Take Action',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
