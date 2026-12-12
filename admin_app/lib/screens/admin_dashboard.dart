import 'package:flutter/material.dart';
import '../services/app_data_service.dart';
import '../theme/app_theme.dart';
import '../widgets/global_menu.dart';
import '../widgets/user_avatar.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _tab = 0;
  String _search = '';

  void _editAnyMember(AppUser user) {
    final nameCtrl = TextEditingController(text: user.name);
    final phoneCtrl = TextEditingController(text: user.phone);
    final detailCtrl = TextEditingController(text: user.detail);
    final locCtrl = TextEditingController(text: user.location);
    String status = user.status;

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Admin Edit: ${user.name}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Name')),
                TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone')),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'Studying', child: Text('Studying')),
                    DropdownMenuItem(value: 'Working', child: Text('Working')),
                  ],
                  onChanged: (v) => setDialogState(() => status = v ?? 'Studying'),
                ),
                TextField(controller: detailCtrl, decoration: const InputDecoration(labelText: 'Course / Job')),
                TextField(controller: locCtrl, decoration: const InputDecoration(labelText: 'Location')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                user.name = nameCtrl.text.trim();
                user.phone = phoneCtrl.text.trim();
                user.status = status;
                user.detail = detailCtrl.text.trim();
                user.location = locCtrl.text.trim();
                await AppDataService.instance.updateUserProfile(user);
                if (mounted) Navigator.pop(context);
              },
              child: const Text('Update Member'),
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
        title: const Text('Admin Master Control', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: theme.primary,
        foregroundColor: Colors.white,
        actions: const [GlobalThreeDotMenu()],
      ),
      body: _tab == 0
          ? Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: InputDecoration(
                      hintText: 'Search any member...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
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
                      if (_search.trim().isNotEmpty) {
                        users = users
                            .where((u) => u.name.toLowerCase().contains(_search.toLowerCase()))
                            .toList();
                      }
                      if (users.isEmpty) {
                        return const Center(child: Text('No registered users yet.'));
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: users.length,
                        itemBuilder: (context, index) {
                          final u = users[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              leading: UserAvatar(name: u.name, photoBase64: u.photoBase64, radius: 22),
                              title: Text(u.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('${u.fullPhone} • ${u.detail}\n${u.location}'),
                              isThreeLine: true,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit, color: Colors.blue),
                                    onPressed: () => _editAnyMember(u),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete, color: Colors.red),
                                    onPressed: () async => await AppDataService.instance.deleteUser(u.docId),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            )
          : StreamBuilder<List<ChatMessage>>(
              stream: AppDataService.instance.streamMessages(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final allMessages = snapshot.data ?? [];
                if (allMessages.isEmpty) {
                  return const Center(child: Text('No messages recorded yet.'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: allMessages.length,
                  itemBuilder: (context, index) {
                    final m = allMessages[index];
                    final isPrivate = m.receiverId != 'group';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: Icon(isPrivate ? Icons.lock : Icons.group,
                            color: isPrivate ? Colors.red : theme.primary),
                        title: Text('${m.senderName} -> ${isPrivate ? "Private (${m.receiverId})" : "Group Chat"}'),
                        subtitle: Text(m.text),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.red),
                          onPressed: () => AppDataService.instance.deleteMessageForEveryone(m.id),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.people), label: 'All Members'),
          NavigationDestination(icon: Icon(Icons.visibility), label: 'Monitor Chats'),
        ],
      ),
    );
  }
}
