import 'package:flutter/material.dart';
import '../../services/app_data_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/global_menu.dart';
import '../../widgets/user_avatar.dart';
import '../profile/member_profile_screen.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  String _searchQuery = '';
  String _filterStatus = 'All'; // 'All', 'Studying', 'Working'
  String _sortBy = 'A-Z'; // 'A-Z', 'LoginOrder'

  void _openSortDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sort Members'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.sort_by_alpha, color: _sortBy == 'A-Z' ? ThemeController.instance.primary : null),
              title: const Text('A - Z'),
              trailing: _sortBy == 'A-Z' ? const Icon(Icons.check) : null,
              onTap: () {
                setState(() => _sortBy = 'A-Z');
                Navigator.pop(context);
              },
            ),
            ListTile(
              leading: Icon(Icons.access_time, color: _sortBy == 'LoginOrder' ? ThemeController.instance.primary : null),
              title: const Text('Login Order'),
              trailing: _sortBy == 'LoginOrder' ? const Icon(Icons.check) : null,
              onTap: () {
                setState(() => _sortBy = 'LoginOrder');
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openFilterDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Filter Members'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Studying'),
              trailing: _filterStatus == 'Studying' ? const Icon(Icons.check) : null,
              onTap: () {
                setState(() => _filterStatus = 'Studying');
                Navigator.pop(context);
              },
            ),
            ListTile(
              title: const Text('Working'),
              trailing: _filterStatus == 'Working' ? const Icon(Icons.check) : null,
              onTap: () {
                setState(() => _filterStatus = 'Working');
                Navigator.pop(context);
              },
            ),
            ListTile(
              title: const Text('Show All'),
              trailing: _filterStatus == 'All' ? const Icon(Icons.check) : null,
              onTap: () {
                setState(() => _filterStatus = 'All');
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeController.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Classmates', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: theme.primary,
        foregroundColor: Colors.white,
        actions: [
          GlobalThreeDotMenu(
            showSortAndFilter: true,
            onOpenSort: _openSortDialog,
            onOpenFilter: _openFilterDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              onChanged: (val) => setState(() => _searchQuery = val),
              decoration: InputDecoration(
                hintText: 'Search classmates...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<AppUser>>(
              stream: AppDataService.instance.streamAllUsers(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                var users = snapshot.data ?? [];

                if (_filterStatus != 'All') {
                  users = users.where((u) => u.status == _filterStatus).toList();
                }

                if (_searchQuery.trim().isNotEmpty) {
                  final q = _searchQuery.toLowerCase();
                  users = users.where((u) {
                    return u.name.toLowerCase().contains(q) ||
                        u.detail.toLowerCase().contains(q) ||
                        u.location.toLowerCase().contains(q);
                  }).toList();
                }

                if (_sortBy == 'A-Z') {
                  users.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
                } else {
                  users.sort((a, b) => a.createdAt.compareTo(b.createdAt));
                }

                if (users.isEmpty) {
                  return const Center(child: Text('No classmates found.', style: TextStyle(color: Colors.grey)));
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final member = users[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: UserAvatar(name: member.name, photoBase64: member.photoBase64, radius: 24),
                        title: Text(member.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('${member.detail}\n${member.location}'),
                        isThreeLine: true,
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => MemberInstagramProfileScreen(member: member)),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
