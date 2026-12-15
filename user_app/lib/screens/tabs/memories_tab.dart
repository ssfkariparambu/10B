import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/app_data_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/global_menu.dart';
import '../../widgets/smart_media_widgets.dart';
import '../../widgets/full_screen_viewers.dart';

class MemoriesTab extends StatefulWidget {
  const MemoriesTab({super.key});

  @override
  State<MemoriesTab> createState() => _MemoriesTabState();
}

class _MemoriesTabState extends State<MemoriesTab> {
  Future<void> _pickAndUpload(String type) async {
    final picker = ImagePicker();
    final XFile? file = type == 'image'
        ? await picker.pickImage(source: ImageSource.gallery, imageQuality: 100)
        : await picker.pickVideo(source: ImageSource.gallery);

    if (file == null) return;
    try {
      final bytes = await file.readAsBytes();
      final ext = type == 'image' ? 'jpg' : 'mp4';
      AppDataService.instance.startInstagramStyleMemoryUpload(bytes, type, ext);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    }
  }

  void _showUploadChoice() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Upload Photo (HD)'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUpload('image');
              },
            ),
            ListTile(
              leading: const Icon(Icons.video_library),
              title: const Text('Upload Video (HD)'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUpload('video');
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
        title: const Text('Memories',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: theme.primary,
        foregroundColor: Colors.white,
        actions: const [GlobalThreeDotMenu()],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: theme.accent,
        foregroundColor: Colors.white,
        onPressed: _showUploadChoice,
        child: const Icon(Icons.add_a_photo),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<MemoryMediaPost>>(
              stream: AppDataService.instance.streamMemories(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final posts = snapshot.data ?? [];
                if (posts.isEmpty) {
                  return const Center(
                    child: Text('No photos or videos shared yet.',
                        style: TextStyle(color: Colors.grey)),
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
                  itemCount: posts.length,
                  itemBuilder: (context, index) {
                    final post = posts[index];
                    return GestureDetector(
                      onTap: () => FullScreenMediaViewer.open(
                        context,
                        url: post.mediaUrl,
                        mediaType: post.mediaType,
                      ),
                      child: Container(
                        color: Colors.black12,
                        child: post.mediaType == 'video'
                            ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  Container(color: Colors.black87),
                                  const Center(
                                      child: Icon(Icons.play_circle_outline,
                                          color: Colors.white, size: 38)),
                                ],
                              )
                            : SmartImageWidget(
                                url: post.mediaUrl, fit: BoxFit.cover),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          // Bottom Upload / Waiting-for-Internet Queue Strip (shows in gallery once internet connects)
          ValueListenableBuilder<List<PendingMediaUpload>>(
            valueListenable: AppDataService.instance.pendingUploads,
            builder: (context, uploads, _) {
              if (uploads.isEmpty) return const SizedBox.shrink();
              return Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  border: Border(
                    top: BorderSide(color: Colors.grey.withOpacity(0.25)),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: uploads.map((up) {
                    return Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 82, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: up.previewBytes != null
                                    ? Image.memory(
                                        up.previewBytes!,
                                        width: 38,
                                        height: 38,
                                        fit: BoxFit.cover,
                                      )
                                    : Container(
                                        width: 38,
                                        height: 38,
                                        color: theme.accent.withOpacity(0.2),
                                        child: Icon(
                                          up.mediaType == 'video'
                                              ? Icons.videocam
                                              : Icons.image,
                                          color: theme.accent,
                                          size: 20,
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      up.statusLabel,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                    if (up.isWaitingForNetwork)
                                      const Text(
                                        'Will appear in gallery when online',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.orange,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (up.isWaitingForNetwork)
                                const Icon(Icons.schedule,
                                    color: Colors.orange, size: 20)
                              else if (up.progress >= 1.0 && !up.failed)
                                Icon(Icons.check_circle,
                                    color: theme.accent, size: 20)
                              else
                                Text(
                                  '${(up.progress * 100).toInt()}%',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: theme.accent,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: up.isWaitingForNetwork
                                ? LinearProgressIndicator(
                                    minHeight: 3,
                                    backgroundColor:
                                        Colors.orange.withOpacity(0.2),
                                    valueColor:
                                        const AlwaysStoppedAnimation<Color>(
                                            Colors.orange),
                                  )
                                : LinearProgressIndicator(
                                    value: up.progress,
                                    minHeight: 3,
                                    backgroundColor:
                                        Colors.grey.withOpacity(0.25),
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      up.failed ? Colors.red : theme.accent,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
