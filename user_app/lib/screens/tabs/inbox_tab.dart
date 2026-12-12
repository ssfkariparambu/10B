import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';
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
  final AudioPlayer _audioPlayer = AudioPlayer();

  void _openShareNoteDialog() {
    final noteCtrl = TextEditingController();
    final musicSearchCtrl = TextEditingController();
    List<Map<String, String>> searchResults = [];
    Map<String, String>? selectedSong;
    bool searchingSong = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Share a Note (24h)', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                maxLength: 60,
                decoration: InputDecoration(
                  hintText: 'Share a thought or sticker...',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: musicSearchCtrl,
                      decoration: InputDecoration(
                        hintText: 'Search music (song name)...',
                        prefixIcon: const Icon(Icons.music_note),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: () async {
                      if (musicSearchCtrl.text.trim().isEmpty) return;
                      setModalState(() => searchingSong = true);
                      try {
                        final uri = Uri.parse(
                          'https://itunes.apple.com/search?term=${Uri.encodeComponent(musicSearchCtrl.text.trim())}&media=music&limit=5',
                        );
                        final res = await http.get(uri);
                        if (res.statusCode == 200) {
                          final data = jsonDecode(res.body);
                          final list = (data['results'] as List).map((e) {
                            return {
                              'title': e['trackName']?.toString() ?? '',
                              'artist': e['artistName']?.toString() ?? '',
                              'previewUrl': e['previewUrl']?.toString() ?? '',
                            };
                          }).toList();
                          setModalState(() => searchResults = list);
                        }
                      } catch (_) {}
                      setModalState(() => searchingSong = false);
                    },
                    child: searchingSong
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Search'),
                  ),
                ],
              ),
              if (selectedSong != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Chip(
                    avatar: const Icon(Icons.music_note, size: 16),
                    label: Text('${selectedSong!['title']} - ${selectedSong!['artist']}'),
                    onDeleted: () => setModalState(() => selectedSong = null),
                  ),
                ),
              if (searchResults.isNotEmpty)
                SizedBox(
                  height: 130,
                  child: ListView.builder(
                    itemCount: searchResults.length,
                    itemBuilder: (_, idx) {
                      final song = searchResults[idx];
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.library_music),
                        title: Text(song['title'] ?? ''),
                        subtitle: Text(song['artist'] ?? ''),
                        onTap: () => setModalState(() {
                          selectedSong = song;
                          searchResults = [];
                        }),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: ThemeController.instance.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    if (noteCtrl.text.trim().isEmpty && selectedSong == null) return;
                    await AppDataService.instance.publishNote(
                      text: noteCtrl.text.trim(),
                      musicTitle: selectedSong?['title'] ?? '',
                      musicArtist: selectedSong?['artist'] ?? '',
                      musicPreviewUrl: selectedSong?['previewUrl'] ?? '',
                    );
                    if (mounted) Navigator.pop(context);
                  },
                  child: const Text('Share Note', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _viewNotePopup(UserNote note) {
    if (note.musicPreviewUrl.isNotEmpty) {
      _audioPlayer.play(UrlSource(note.musicPreviewUrl));
    }
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(note.userName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (note.text.isNotEmpty)
              Text(note.text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
            if (note.musicTitle.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.music_note, color: Colors.blue),
                  const SizedBox(width: 6),
                  Flexible(child: Text('${note.musicTitle} • ${note.musicArtist}', style: const TextStyle(color: Colors.blue))),
                ],
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              _audioPlayer.stop();
              Navigator.pop(context);
            },
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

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
          // Horizontal Notes Bar (Own profile first + only users who shared active notes)
          SizedBox(
            height: 105,
            child: StreamBuilder<List<UserNote>>(
              stream: AppDataService.instance.streamActiveNotes(),
              builder: (context, noteSnap) {
                final notes = noteSnap.data ?? [];
                final myNote = notes.where((n) => n.uid == me?.uid).firstOrNull;
                final otherNotes = notes.where((n) => n.uid != me?.uid).toList();

                return ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  children: [
                    // First item: Current user's Note slot
                    GestureDetector(
                      onTap: _openShareNoteDialog,
                      child: Container(
                        width: 82,
                        margin: const EdgeInsets.only(right: 10),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Stack(
                              children: [
                                UserAvatar(
                                  name: me?.name ?? 'Me',
                                  photoBase64: me?.photoBase64 ?? '',
                                  radius: 28,
                                ),
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: CircleAvatar(
                                    radius: 10,
                                    backgroundColor: theme.primary,
                                    child: const Icon(Icons.add, size: 14, color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              myNote != null ? myNote.text : 'Your Note',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Other users with active notes
                    ...otherNotes.map((n) {
                      return GestureDetector(
                        onTap: () => _viewNotePopup(n),
                        child: Container(
                          width: 82,
                          margin: const EdgeInsets.only(right: 10),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: theme.primary, width: 2),
                                ),
                                child: UserAvatar(
                                  name: n.userName,
                                  photoBase64: n.userPhotoBase64,
                                  radius: 26,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                n.userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                );
              },
            ),
          ),
          const Divider(height: 1),
          // Chat List: 10B Group Chat First, then Chatted Private Users (or search results)
          Expanded(
            child: StreamBuilder<List<AppUser>>(
              stream: AppDataService.instance.streamAllUsers(),
              builder: (context, userSnap) {
                final allUsers = (userSnap.data ?? []).where((u) => u.uid != me?.uid).toList();

                return StreamBuilder<List<ChatMessage>>(
                  stream: AppDataService.instance.streamMessages(),
                  builder: (context, msgSnap) {
                    final allMsgs = msgSnap.data ?? [];

                    // Find users who have exchanged at least 1 message with current user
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
                        // 1. Always First: 10B Group Chat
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
                        // 2. Private Chats (only chatted users, or matching search)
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
