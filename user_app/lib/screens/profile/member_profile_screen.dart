import 'package:flutter/material.dart';
import '../../services/app_data_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/smart_media_widgets.dart';
import '../../widgets/full_screen_viewers.dart';
import '../chat/chat_room_screen.dart';

class MemberInstagramProfileScreen extends StatelessWidget {
  final AppUser member;
  const MemberInstagramProfileScreen({super.key, required this.member});

  Widget _buildMediaGrid(
      BuildContext context, List<MemoryMediaPost> items, String emptyText) {
    if (items.isEmpty) {
      return Center(
        child: Text(emptyText,
            style: const TextStyle(color: Colors.grey, fontSize: 15)),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.all(2),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
        childAspectRatio: 1,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return GestureDetector(
          onTap: () => FullScreenMediaViewer.open(
            context,
            url: item.mediaUrl,
            mediaType: item.mediaType,
          ),
          child: Container(
            color: Colors.black12,
            child: item.mediaType == 'video'
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Container(color: Colors.black87),
                      const Center(
                          child: Icon(Icons.play_circle_outline,
                              color: Colors.white, size: 36)),
                    ],
                  )
                : SmartImageWidget(url: item.mediaUrl, fit: BoxFit.cover),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeController.instance;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: theme.primary,
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(member.name,
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  GestureDetector(
                    onTap: () => FullScreenProfilePhotoPage.open(
                      context,
                      name: member.name,
                      photoBase64: member.photoBase64,
                    ),
                    child: UserAvatar(
                        name: member.name,
                        photoBase64: member.photoBase64,
                        radius: 44),
                  ),
                  const SizedBox(width: 22),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Req 10: Name is shown only in top AppBar; show phone, location, detail next to avatar
                        Text(member.fullPhone,
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Text(member.location,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w500)),
                        const SizedBox(height: 6),
                        Text(member.detail,
                            style: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: SizedBox(
                width: double.infinity,
                height: 42,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey.withOpacity(0.22),
                    foregroundColor:
                        Theme.of(context).textTheme.bodyLarge?.color,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ChatRoomScreen(
                          chatId: member.uid,
                          chatTitle: member.name,
                          peerUser: member,
                        ),
                      ),
                    );
                  },
                  child: const Text('Message',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TabBar(
              indicatorColor: theme.accent,
              labelColor: theme.accent,
              unselectedLabelColor: Colors.grey,
              tabs: const [
                Tab(icon: Icon(Icons.grid_on)),
                Tab(icon: Icon(Icons.photo_outlined)),
                Tab(icon: Icon(Icons.video_library_outlined)),
              ],
            ),
            Expanded(
              child: StreamBuilder<List<MemoryMediaPost>>(
                stream: AppDataService.instance.streamMemories(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final userPosts = (snapshot.data ?? [])
                      .where((p) => p.authorUid == member.uid)
                      .toList();
                  final photosOnly =
                      userPosts.where((p) => p.mediaType == 'image').toList();
                  final videosOnly =
                      userPosts.where((p) => p.mediaType == 'video').toList();

                  return TabBarView(
                    children: [
                      _buildMediaGrid(context, userPosts, 'No posts found'),
                      _buildMediaGrid(context, photosOnly, 'No photos found'),
                      _buildMediaGrid(context, videosOnly, 'No videos found'),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
