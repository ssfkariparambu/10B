import 'dart:typed_data';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:path_provider/path_provider.dart';
import 'user_avatar.dart';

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
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    try {
      if (widget.url.startsWith('data:video') && !kIsWeb) {
        final bytes = base64Decode(widget.url.split(',').last);
        final dir = await getTemporaryDirectory();
        final file = File(
            '${dir.path}/vid_${DateTime.now().millisecondsSinceEpoch}.mp4');
        await file.writeAsBytes(bytes);
        _controller = VideoPlayerController.file(file);
      } else {
        _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
      }
      await _controller!.initialize();
      if (mounted) {
        setState(() => _initialized = true);
        _controller!.play();
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return const Center(
        child: Text('Could not play video',
            style: TextStyle(color: Colors.white)),
      );
    }
    if (!_initialized || _controller == null) {
      return const Center(
          child: CircularProgressIndicator(color: Colors.white));
    }
    return GestureDetector(
      onTap: () {
        setState(() {
          _controller!.value.isPlaying
              ? _controller!.pause()
              : _controller!.play();
        });
      },
      child: AspectRatio(
        aspectRatio: _controller!.value.aspectRatio,
        child: Stack(
          alignment: Alignment.center,
          children: [
            VideoPlayer(_controller!),
            if (!_controller!.value.isPlaying)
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
  final String senderName;
  final String senderPhotoBase64;

  const VoiceMessagePlayerBubble({
    super.key,
    required this.url,
    required this.label,
    required this.isMe,
    this.senderName = 'Member',
    this.senderPhotoBase64 = '',
  });

  @override
  State<VoiceMessagePlayerBubble> createState() =>
      _VoiceMessagePlayerBubbleState();
}

class _VoiceMessagePlayerBubbleState extends State<VoiceMessagePlayerBubble> {
  final AudioPlayer _player = AudioPlayer();
  bool _playing = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  Uint8List? _cachedAvatarBytes;

  static const List<double> _waveHeights = [
    6, 12, 18, 10, 22, 16, 8, 20, 24, 14,
    10, 19, 23, 12, 8, 16, 21, 14, 9, 17,
    22, 13, 8, 15, 19, 11, 7, 14
  ];

  @override
  void initState() {
    super.initState();
    _decodeAvatarOnce();
    _player.onPositionChanged.listen((pos) {
      if (mounted) setState(() => _position = pos);
    });
    _player.onDurationChanged.listen((dur) {
      if (mounted) setState(() => _duration = dur);
    });
    _player.onPlayerComplete.listen((_) {
      if (mounted) {
        setState(() {
          _playing = false;
          _position = Duration.zero;
        });
      }
    });
  }

  @override
  void didUpdateWidget(covariant VoiceMessagePlayerBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.senderPhotoBase64 != widget.senderPhotoBase64) {
      _decodeAvatarOnce();
    }
  }

  void _decodeAvatarOnce() {
    if (widget.senderPhotoBase64.isNotEmpty) {
      try {
        _cachedAvatarBytes = base64Decode(widget.senderPhotoBase64);
      } catch (_) {
        _cachedAvatarBytes = null;
      }
    } else {
      _cachedAvatarBytes = null;
    }
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  String _formatDur(Duration d) {
    final mins = d.inMinutes.remainder(60).toString().padLeft(1, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _togglePlay() async {
    if (widget.url.isEmpty) return;
    if (_playing) {
      await _player.pause();
      if (mounted) setState(() => _playing = false);
    } else {
      if (widget.url.startsWith('data:audio')) {
        final bytes = base64Decode(widget.url.split(',').last);
        await _player.play(BytesSource(bytes));
      } else {
        await _player.play(UrlSource(widget.url));
      }
      if (mounted) setState(() => _playing = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = widget.isMe
        ? Colors.white
        : (isDark ? Colors.white : Colors.black87);
    final inactiveWave = widget.isMe
        ? Colors.white38
        : (isDark ? Colors.white30 : Colors.black26);

    final totalMs = _duration.inMilliseconds;
    final posMs = _position.inMilliseconds;
    final progress = totalMs > 0 ? (posMs / totalMs).clamp(0.0, 1.0) : 0.0;

    return SizedBox(
      width: 225,
      child: Row(
        children: [
          // Req 5: Static, non-fading profile avatar with cached memory image so it never blanks or dims during/after playback
          Stack(
            clipBehavior: Clip.none,
            children: [
              _cachedAvatarBytes != null
                  ? CircleAvatar(
                      radius: 20,
                      backgroundImage: MemoryImage(_cachedAvatarBytes!),
                    )
                  : UserAvatar(
                      name: widget.senderName,
                      photoBase64: widget.senderPhotoBase64,
                      radius: 20,
                    ),
              Positioned(
                bottom: -2,
                right: -2,
                child: CircleAvatar(
                  radius: 8,
                  backgroundColor:
                      widget.isMe ? Colors.tealAccent.shade700 : Colors.blue,
                  child: const Icon(Icons.mic, size: 10, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: _togglePlay,
            child: Icon(
              _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              color: fg,
              size: 32,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTapDown: (details) async {
                    if (totalMs > 0) {
                      final box = context.findRenderObject() as RenderBox?;
                      if (box != null) {
                        final ratio =
                            (details.localPosition.dx / 120).clamp(0.0, 1.0);
                        await _player.seek(Duration(
                            milliseconds: (totalMs * ratio).round()));
                      }
                    }
                  },
                  child: SizedBox(
                    height: 26,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: List.generate(_waveHeights.length, (idx) {
                        final barProgress = idx / _waveHeights.length;
                        final active = barProgress <= progress &&
                            (progress > 0 || _playing);
                        return Container(
                          width: 2.6,
                          height: _waveHeights[idx],
                          decoration: BoxDecoration(
                            color: active ? fg : inactiveWave,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _playing || _position.inSeconds > 0
                      ? _formatDur(_position)
                      : (_duration.inSeconds > 0
                          ? _formatDur(_duration)
                          : 'Voice'),
                  style: TextStyle(fontSize: 10, color: fg.withOpacity(0.85)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
