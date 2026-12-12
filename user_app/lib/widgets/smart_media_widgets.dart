import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:audioplayers/audioplayers.dart';

class SmartImageWidget extends StatelessWidget {
  final String url;
  final BoxFit fit;
  final double? height;
  final double? width;

  const SmartImageWidget({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.height,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    if (url.startsWith('data:image')) {
      try {
        final base64Str = url.split(',').last;
        final bytes = base64Decode(base64Str);
        return Image.memory(bytes, fit: fit, height: height, width: width);
      } catch (_) {
        return const Center(child: Icon(Icons.broken_image));
      }
    }
    return Image.network(
      url,
      fit: fit,
      height: height,
      width: width,
      errorBuilder: (_, __, ___) =>
          const Center(child: Icon(Icons.broken_image)),
    );
  }
}

class SmartVideoPlayerWidget extends StatefulWidget {
  final String url;
  const SmartVideoPlayerWidget({super.key, required this.url});

  @override
  State<SmartVideoPlayerWidget> createState() => _SmartVideoPlayerWidgetState();
}

class _SmartVideoPlayerWidgetState extends State<SmartVideoPlayerWidget> {
  late VideoPlayerController _controller;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) {
        if (mounted) {
          setState(() => _initialized = true);
          _controller.play();
        }
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return const Center(
          child: CircularProgressIndicator(color: Colors.white));
    }
    return GestureDetector(
      onTap: () {
        setState(() {
          _controller.value.isPlaying
              ? _controller.pause()
              : _controller.play();
        });
      },
      child: AspectRatio(
        aspectRatio: _controller.value.aspectRatio,
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoPlayer(_controller),
            if (!_controller.value.isPlaying)
              const Icon(Icons.play_circle_fill, color: Colors.white, size: 64),
          ],
        ),
      ),
    );
  }
}

class VoiceMessagePlayerBubble extends StatefulWidget {
  final String url;
  final String label;
  final bool isMe;

  const VoiceMessagePlayerBubble({
    super.key,
    required this.url,
    required this.label,
    required this.isMe,
  });

  @override
  State<VoiceMessagePlayerBubble> createState() =>
      _VoiceMessagePlayerBubbleState();
}

class _VoiceMessagePlayerBubbleState extends State<VoiceMessagePlayerBubble> {
  final AudioPlayer _player = AudioPlayer();
  bool _playing = false;

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    if (widget.url.isEmpty) return;
    if (_playing) {
      await _player.pause();
      setState(() => _playing = false);
    } else {
      await _player.play(UrlSource(widget.url));
      setState(() => _playing = true);
      _player.onPlayerComplete.listen((_) {
        if (mounted) setState(() => _playing = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final fg = widget.isMe ? Colors.white : Colors.black87;
    return InkWell(
      onTap: _togglePlay,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(_playing ? Icons.pause_circle_filled : Icons.play_circle_fill,
              color: fg, size: 28),
          const SizedBox(width: 8),
          Text(widget.label.isEmpty ? 'Voice Message' : widget.label,
              style: TextStyle(color: fg)),
        ],
      ),
    );
  }
}
