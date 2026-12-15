import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'smart_media_widgets.dart';

class FullScreenMediaViewer extends StatefulWidget {
  final String url;
  final String mediaType; // 'image' or 'video'
  final Future<void> Function()? onDelete;

  const FullScreenMediaViewer({
    super.key,
    required this.url,
    required this.mediaType,
    this.onDelete,
  });

  static void open(
    BuildContext context, {
    required String url,
    required String mediaType,
    Future<void> Function()? onDelete,
  }) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => FullScreenMediaViewer(
          url: url,
          mediaType: mediaType,
          onDelete: onDelete,
        ),
      ),
    );
  }

  @override
  State<FullScreenMediaViewer> createState() => _FullScreenMediaViewerState();
}

class _FullScreenMediaViewerState extends State<FullScreenMediaViewer>
    with SingleTickerProviderStateMixin {
  bool _isDeleting = false;
  late AnimationController _spinController;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete() async {
    if (_isDeleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Post?'),
        content: const Text(
            'Are you sure you want to permanently delete this post?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && widget.onDelete != null && mounted) {
      setState(() => _isDeleting = true);
      _spinController.repeat();
      await Future.wait([
        widget.onDelete!(),
        Future.delayed(const Duration(milliseconds: 1150)),
      ]);
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedScale(
              scale: _isDeleting ? 0.55 : 1.0,
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeInOut,
              child: AnimatedOpacity(
                opacity: _isDeleting ? 0.25 : 1.0,
                duration: const Duration(milliseconds: 800),
                child: RotationTransition(
                  turns: Tween(begin: 0.0, end: 1.0).animate(_spinController),
                  child: Center(
                    child: widget.mediaType == 'video'
                        ? SmartVideoPlayerWidget(url: widget.url)
                        : InteractiveViewer(
                            minScale: 0.8,
                            maxScale: 5.0,
                            child: SizedBox.expand(
                              child: SmartImageWidget(
                                  url: widget.url, fit: BoxFit.contain),
                            ),
                          ),
                  ),
                ),
              ),
            ),
            if (_isDeleting)
              Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 34,
                        height: 34,
                        child: CircularProgressIndicator(
                          color: Colors.redAccent,
                          strokeWidth: 3,
                        ),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Deleting...',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (!_isDeleting)
              Positioned(
                top: MediaQuery.of(context).padding.top + 8,
                right: 14,
                child: CircleAvatar(
                  backgroundColor: Colors.black54,
                  child: IconButton(
                    icon:
                        const Icon(Icons.close, color: Colors.white, size: 26),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
            if (widget.onDelete != null && !_isDeleting)
              Positioned(
                top: MediaQuery.of(context).padding.top + 8,
                left: 14,
                child: CircleAvatar(
                  backgroundColor: Colors.black54,
                  child: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red, size: 26),
                    onPressed: _confirmDelete,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class FullScreenProfilePhotoPage extends StatelessWidget {
  final String name;
  final String photoBase64;

  const FullScreenProfilePhotoPage({
    super.key,
    required this.name,
    required this.photoBase64,
  });

  static void open(BuildContext context,
      {required String name, required String photoBase64}) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (_) => FullScreenProfilePhotoPage(
          name: name,
          photoBase64: photoBase64,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Uint8List? bytes;
    if (photoBase64.isNotEmpty) {
      try {
        bytes = base64Decode(photoBase64);
      } catch (_) {}
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          name,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Center(
        child: bytes != null
            ? InteractiveViewer(
                minScale: 0.8,
                maxScale: 5.0,
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  width: double.infinity,
                  height: double.infinity,
                ),
              )
            : CircleAvatar(
                radius: 90,
                backgroundColor: Colors.grey.shade800,
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: const TextStyle(
                    fontSize: 72,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
      ),
    );
  }
}
