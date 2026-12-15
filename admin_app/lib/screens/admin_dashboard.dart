import 'package:flutter/material.dart';
import '../services/app_data_service.dart';
import '../theme/app_theme.dart';
import '../widgets/global_menu.dart';
import '../widgets/user_avatar.dart';
import '../widgets/smart_media_widgets.dart';
import '../widgets/full_screen_viewers.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _tab = 0;
  String _search = '';
  String _filterStatus = 'All';
  String _sortBy = 'Active';
  AppUser? _selectedInspectUser;

  void _openSortDialog() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sort Members'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: const Text('Default (Active)'),
              trailing: _sortBy == 'Active' ? const Icon(Icons.check) : null,
              onTap: () {
                setState(() => _sortBy = 'Active');
                Navigator.pop(context);
              },
            ),
            ListTile(
              title: const Text('A - Z'),
              trailing: _sortBy == 'A-Z' ? const Icon(Icons.check) : null,
              onTap: () {
                setState(() => _sortBy = 'A-Z');
                Navigator.pop(context);
              },
            ),
            ListTile(
              title: const Text('Z - A'),
              trailing: _sortBy == 'Z-A' ? const Icon(Icons.check) : null,
              onTap: () {
                setState(() => _sortBy = 'Z-A');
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
              trailing:
                  _filterStatus == 'Studying' ? const Icon(Icons.check) : null,
              onTap: () {
                setState(() => _filterStatus = 'Studying');
                Navigator.pop(context);
              },
            ),
            ListTile(
              title: const Text('Working'),
              trailing:
                  _filterStatus == 'Working' ? const Icon(Icons.check) : null,
              onTap: () {
                setState(() => _filterStatus = 'Working');
                Navigator.pop(context);
              },
            ),
            ListTile(
              title: const Text('Show All'),
              trailing:
                  _filterStatus == 'All' ? const Icon(Icons.check) : null,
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
                TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Name')),
                TextField(
                    controller: phoneCtrl,
                    decoration: const InputDecoration(labelText: 'Phone')),
                DropdownButtonFormField<String>(
                  value: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'Studying', child: Text('Studying')),
                    DropdownMenuItem(value: 'Working', child: Text('Working')),
                  ],
                  onChanged: (v) =>
                      setDialogState(() => status = v ?? 'Studying'),
                ),
                TextField(
                    controller: detailCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Course / Job')),
                TextField(
                    controller: locCtrl,
                    decoration: const InputDecoration(labelText: 'Location')),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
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

  void _confirmDeleteMember(AppUser u) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Delete ${u.name}?'),
        content: const Text(
            'This will permanently remove this user from Firebase along with all their uploaded Memories and Chat Messages.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              await AppDataService.instance
                  .deleteUserAndAllContent(u.docId, u.uid);
              if (_selectedInspectUser?.uid == u.uid) {
                setState(() => _selectedInspectUser = null);
              }
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Delete User & Data'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeController.instance;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _tab == 1 && _selectedInspectUser != null
              ? '${_selectedInspectUser!.name}\'s Inbox (Live)'
              : 'Admin Master Control',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: theme.primary,
        foregroundColor: Colors.white,
        actions: [
          GlobalThreeDotMenu(
            showSortAndFilter: _tab == 0,
            onOpenSort: _openSortDialog,
            onOpenFilter: _openFilterDialog,
            isAdminApp: true,
          ),
        ],
      ),
      body: _tab == 0
          ? Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: InputDecoration(
                      hintText: 'Search or tap a member to view live chats...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                Expanded(
                  child: StreamBuilder<List<AppUser>>(
                    stream: AppDataService.instance.streamAllUsers(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      var users = snapshot.data ?? [];
                      if (_filterStatus != 'All') {
                        users = users
                            .where((u) => u.status == _filterStatus)
                            .toList();
                      }
                      if (_search.trim().isNotEmpty) {
                        users = users
                            .where((u) => u.name
                                .toLowerCase()
                                .contains(_search.toLowerCase()))
                            .toList();
                      }
                      if (_sortBy == 'A-Z') {
                        users.sort((a, b) => a.name
                            .toLowerCase()
                            .compareTo(b.name.toLowerCase()));
                      } else if (_sortBy == 'Z-A') {
                        users.sort((a, b) => b.name
                            .toLowerCase()
                            .compareTo(a.name.toLowerCase()));
                      } else {
                        users.sort(
                            (a, b) => b.lastActiveAt.compareTo(a.lastActiveAt));
                      }

                      if (users.isEmpty) {
                        return const Center(
                            child: Text('No registered users yet.'));
                      }
                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: users.length,
                        itemBuilder: (context, index) {
                          final u = users[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 12),
                            child: ListTile(
                              onTap: () {
                                setState(() {
                                  _selectedInspectUser = u;
                                  _tab = 1;
                                });
                              },
                              leading: GestureDetector(
                                onTap: () => FullScreenProfilePhotoPage.open(
                                  context,
                                  name: u.name,
                                  photoBase64: u.photoBase64,
                                ),
                                child: UserAvatar(
                                    name: u.name,
                                    photoBase64: u.photoBase64,
                                    radius: 22),
                              ),
                              title: Text(u.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                  '${u.fullPhone} • ${u.detail}\n${u.location}'),
                              isThreeLine: true,
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.edit,
                                        color: Colors.blue),
                                    onPressed: () => _editAnyMember(u),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete,
                                        color: Colors.red),
                                    onPressed: () => _confirmDeleteMember(u),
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
          : _AdminLiveUserInboxView(targetUser: _selectedInspectUser),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.people), label: 'All Members'),
          NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline), label: 'User Inbox'),
        ],
      ),
    );
  }
}

class _AdminLiveUserInboxView extends StatelessWidget {
  final AppUser? targetUser;
  const _AdminLiveUserInboxView({required this.targetUser});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeController.instance;
    if (targetUser == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Text(
            'Select any member from "All Members" tab to view their live Inbox and Chats.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 15),
          ),
        ),
      );
    }

    return StreamBuilder<List<AppUser>>(
      stream: AppDataService.instance.streamAllUsers(),
      builder: (context, userSnap) {
        final allUsers = (userSnap.data ?? [])
            .where((u) => u.uid != targetUser!.uid)
            .toList();

        return StreamBuilder<List<ChatMessage>>(
          stream: AppDataService.instance.streamMessages(),
          builder: (context, msgSnap) {
            final allMsgs = msgSnap.data ?? [];

            final chattedUids = <String>{};
            for (final m in allMsgs) {
              if (m.receiverId != 'group') {
                if (m.senderId == targetUser!.uid) chattedUids.add(m.receiverId);
                if (m.receiverId == targetUser!.uid) chattedUids.add(m.senderId);
              }
            }

            final chattedUsers =
                allUsers.where((u) => chattedUids.contains(u.uid)).toList();

            return ListView(
              children: [
                ListTile(
                  leading: CircleAvatar(
                    radius: 24,
                    backgroundColor: theme.accent,
                    child: const Icon(Icons.groups, color: Colors.white),
                  ),
                  title: const Text('10B Group Chat',
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text('Live batch group conversation'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => _AdminLiveChatMirrorRoom(
                          perspectiveUser: targetUser!,
                          chatId: 'group',
                          chatTitle: '10B Group Chat',
                        ),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                if (chattedUsers.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24.0),
                    child: Center(
                      child: Text('No private conversations yet.',
                          style: TextStyle(color: Colors.grey)),
                    ),
                  ),
                ...chattedUsers.map((peer) {
                  return ListTile(
                    leading: UserAvatar(
                        name: peer.name,
                        photoBase64: peer.photoBase64,
                        radius: 24),
                    title: Text(peer.name,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(peer.detail),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => _AdminLiveChatMirrorRoom(
                            perspectiveUser: targetUser!,
                            chatId: peer.uid,
                            chatTitle: peer.name,
                            peerUser: peer,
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
    );
  }
}

class _AdminLiveChatMirrorRoom extends StatelessWidget {
  final AppUser perspectiveUser;
  final String chatId;
  final String chatTitle;
  final AppUser? peerUser;

  const _AdminLiveChatMirrorRoom({
    required this.perspectiveUser,
    required this.chatId,
    required this.chatTitle,
    this.peerUser,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeController.instance;
    final isGroup = chatId == 'group';

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.primary,
        foregroundColor: Colors.white,
        title: Text('$chatTitle (Viewing as ${perspectiveUser.name})'),
      ),
      body: StreamBuilder<List<AppUser>>(
        stream: AppDataService.instance.streamAllUsers(),
        builder: (context, userSnap) {
          final userMap = <String, AppUser>{};
          for (final u in (userSnap.data ?? [])) {
            userMap[u.uid] = u;
          }

          return StreamBuilder<List<ChatMessage>>(
            stream: AppDataService.instance.streamMessages(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final all = snapshot.data ?? [];
              final messages = all.where((m) {
                if (isGroup) return m.receiverId == 'group';
                return (m.senderId == perspectiveUser.uid &&
                        m.receiverId == chatId) ||
                    (m.senderId == chatId &&
                        m.receiverId == perspectiveUser.uid);
              }).toList();

              if (messages.isEmpty) {
                return const Center(
                    child: Text('No messages yet.',
                        style: TextStyle(color: Colors.grey)));
              }

              return ListView.builder(
                padding: const EdgeInsets.all(14),
                itemCount: messages.length,
                itemBuilder: (context, index) {
                  final msg = messages[index];
                  final isPerspectiveSender =
                      msg.senderId == perspectiveUser.uid;
                  final senderObj = userMap[msg.senderId];
                  final senderPhoto =
                      senderObj?.photoBase64 ?? msg.senderPhotoBase64;
                  final senderDisplayName =
                      senderObj?.name ?? msg.senderName;

                  return GestureDetector(
                    onLongPress: () {
                      showDialog(
                        context: context,
                        builder: (_) => AlertDialog(
                          title: const Text('Admin Delete Message?'),
                          content: const Text(
                              'Delete this message from the conversation?'),
                          actions: [
                            TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Cancel')),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.red,
                                  foregroundColor: Colors.white),
                              onPressed: () async {
                                await AppDataService.instance
                                    .deleteMessageForEveryone(msg.id);
                                if (context.mounted) Navigator.pop(context);
                              },
                              child: const Text('Delete'),
                            ),
                          ],
                        ),
                      );
                    },
                    child: Align(
                      alignment: isPerspectiveSender
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        constraints: BoxConstraints(
                            maxWidth:
                                MediaQuery.of(context).size.width * 0.78),
                        decoration: BoxDecoration(
                          color: msg.msgType == 'sticker'
                              ? Colors.transparent
                              : (isPerspectiveSender
                                  ? theme.accent
                                  : Colors.grey.withOpacity(0.16)),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (!isPerspectiveSender)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 3),
                                child: Text(
                                  senderDisplayName,
                                  style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: theme.accent),
                                ),
                              ),
                            if (msg.msgType == 'sticker')
                              Text(msg.text,
                                  style: const TextStyle(fontSize: 42))
                            else if (msg.msgType == 'image' &&
                                msg.mediaUrl.isNotEmpty)
                              GestureDetector(
                                onTap: () => FullScreenMediaViewer.open(
                                  context,
                                  url: msg.mediaUrl,
                                  mediaType: 'image',
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: SmartImageWidget(
                                      url: msg.mediaUrl,
                                      height: 180,
                                      fit: BoxFit.cover),
                                ),
                              )
                            else if (msg.msgType == 'video' &&
                                msg.mediaUrl.isNotEmpty)
                              InkWell(
                                onTap: () => FullScreenMediaViewer.open(
                                  context,
                                  url: msg.mediaUrl,
                                  mediaType: 'video',
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.play_circle_fill,
                                        color: isPerspectiveSender
                                            ? Colors.white
                                            : theme.accent,
                                        size: 30),
                                    const SizedBox(width: 8),
                                    Text('Tap to Play Video',
                                        style: TextStyle(
                                            color: isPerspectiveSender
                                                ? Colors.white
                                                : null)),
                                  ],
                                ),
                              )
                            else if (msg.msgType == 'voice')
                              VoiceMessagePlayerBubble(
                                url: msg.mediaUrl,
                                label: msg.text,
                                isMe: isPerspectiveSender,
                                senderName: senderDisplayName,
                                senderPhotoBase64: senderPhoto,
                              )
                            else
                              Text(
                                msg.text,
                                style: TextStyle(
                                    color: isPerspectiveSender
                                        ? Colors.white
                                        : null,
                                    fontSize: 14.5),
                              ),
                            const SizedBox(height: 4),
                            Text(
                              msg.time,
                              style: TextStyle(
                                  fontSize: 10,
                                  color: isPerspectiveSender
                                      ? Colors.white70
                                      : Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
