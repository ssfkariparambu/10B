import 'package:flutter/material.dart';
import '../../services/app_data_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/global_menu.dart';
import '../../widgets/user_avatar.dart';
import '../chat/chat_room_screen.dart';

class InboxTab extends StatefulWidget {
  const InboxTab({super.key});

  @override
  State<InboxTab> createState() => _InboxTabState();
}

class _InboxTabState extends State<InboxTab> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final theme = ThemeController.instance;
    final me = AppDataService.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Inbox', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: theme.primary,
        foregroundColor: Colors.white,
        actions: const [GlobalThreeDotMenu()],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                hintText: 'Search name to chat...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<List<AppUser>>(
              stream: AppDataService.instance.streamAllUsers(),
              builder: (context, userSnap) {
                final allUsers = (userSnap.data ?? []).where((u) => u.uid != me?.uid).toList();

                return StreamBuilder<List<ChatMessage>>(
                  stream: AppDataService.instance.streamMessages(),
                  builder: (context, msgSnap) {
                    final allMsgs = msgSnap.data ?? [];

                    final chattedUids = <String>{};
                    for (final m in allMsgs) {
                      if (m.receiverId != 'group') {
                        if (m.senderId == me?.uid) chattedUids.add(m.receiverId);
                        if (m.receiverId == me?.uid) chattedUids.add(m.senderId);
                      }
                    }

                    List<AppUser> displayUsers;
                    if (_search.trim().isNotEmpty) {
                      final q = _search.toLowerCase();
                      displayUsers = allUsers.where((u) => u.name.toLowerCase().contains(q)).toList();
                    } else {
                      displayUsers = allUsers.where((u) => chattedUids.contains(u.uid)).toList();
                    }

                    return ListView(
                      children: [
                        ListTile(
                          leading: CircleAvatar(
                            radius: 24,
                            backgroundColor: theme.primary,
                            child: const Icon(Icons.groups, color: Colors.white),
                          ),
                          title: const Text('10B Group Chat', style: TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: const Text('Batch group conversation'),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ChatRoomScreen(chatId: 'group', chatTitle: '10B Group Chat'),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1),
                        ...displayUsers.map((u) {
                          return ListTile(
                            leading: UserAvatar(name: u.name, photoBase64: u.photoBase64, radius: 24),
                            title: Text(u.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text(u.detail),
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ChatRoomScreen(
                                    chatId: u.uid,
                                    chatTitle: u.name,
                                    peerUser: u,
                                  ),
                                ),
                              );
                            },
                          );
                        }),
                      ],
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
