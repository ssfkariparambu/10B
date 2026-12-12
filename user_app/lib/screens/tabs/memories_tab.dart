import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/app_data_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/global_menu.dart';
import '../../widgets/smart_media_widgets.dart';

class MemoriesTab extends StatefulWidget {
  const MemoriesTab({super.key});

  @override
  State<MemoriesTab> createState() => _MemoriesTabState();
}

class _MemoriesTabState extends State<MemoriesTab> {
  bool _uploading = false;

  Future<void> _pickAndUpload(String type) async {
    final picker = ImagePicker();
    final XFile? file = type == 'image'
        ? await picker.pickImage(source: ImageSource.gallery, imageQuality: 75)
        : await picker.pickVideo(source: ImageSource.gallery);

    if (file == null) return;
    setState(() => _uploading = true);
    try {
      final bytes = await file.readAsBytes();
      final ext = type == 'image' ? 'jpg' : 'mp4';
      await AppDataService.instance.addMemoryMedia(bytes, type, ext);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Upload failed: $e')));
      }
    }
    if (mounted) setState(() => _uploading = false);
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
              title: const Text('Upload Photo'),
              onTap: () {
                Navigator.pop(context);
                _pickAndUpload('image');
              },
            ),
            ListTile(
              leading: const Icon(Icons.video_library),
              title: const Text('Upload Video'),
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

  void _openFullScreen(MemoryMediaPost post) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            Center(
              child: post.mediaType == 'video'
                  ? SmartVideoPlayerWidget(url: post.mediaUrl)
                  : InteractiveViewer(
                      child: SmartImageWidget(
                          url: post.mediaUrl, fit: BoxFit.contain)),
            ),
            Positioned(
              top: 40,
              right: 20,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(context),
              ),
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
        backgroundColor: theme.primary,
        foregroundColor: Colors.white,
        onPressed: _uploading ? null : _showUploadChoice,
        child: _uploading
            ? const CircularProgressIndicator(color: Colors.white)
            : const Icon(Icons.add_a_photo),
      ),
      body: StreamBuilder<List<MemoryMediaPost>>(
        stream: AppDataService.instance.streamMemories(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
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
                onTap: () => _openFullScreen(post),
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
                      : SmartImageWidget(url: post.mediaUrl, fit: BoxFit.cover),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
