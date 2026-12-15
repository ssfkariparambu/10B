import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import '../../services/app_data_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/smart_media_widgets.dart';
import '../../widgets/full_screen_viewers.dart';
import '../profile/member_profile_screen.dart';

class ChatRoomScreen extends StatefulWidget {
  final String chatId;
  final String chatTitle;
  final AppUser? peerUser;

  const ChatRoomScreen({
    super.key,
    required this.chatId,
    required this.chatTitle,
    this.peerUser,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen>
    with WidgetsBindingObserver {
  final _msgController = TextEditingController();
  final _scrollController = ScrollController();
  final AudioRecorder _audioRecorder = AudioRecorder();
  ChatMessage? _replyingTo;
  bool _sendingMedia = false;

  // Voice recording state machine
  bool _hasActiveRecording = false;
  bool _isRecordingActive = false;
  String _recordedFilePath = '';
  int _recordSeconds = 0;
  Timer? _recordTimer;
  StreamSubscription<Amplitude>? _ampSub;
  final List<double> _liveWaveBars = List.filled(24, 6.0, growable: true);

  static const List<String> _stickers = [
    '😀', '😂', '❤️', '🔥', '👏', '🎉',
    '😎', '🥳', '💯', '🙏', '🤝', '🏫',
    '😍', '🤣', '👍', '🙌', '✨', '🎓',
  ];

  static const List<String> _quickReactions = [
    '❤️', '😂', '😮', '😢', '🙏', '👍'
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (AppDataService.instance.currentUser == null) {
      AppDataService.instance.loadCurrentUser().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if ((state == AppLifecycleState.paused ||
            state == AppLifecycleState.inactive) &&
        _isRecordingActive) {
      _pauseAndLockRecording();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _recordTimer?.cancel();
    _ampSub?.cancel();
    _audioRecorder.dispose();
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _ensureUser() async {
    if (AppDataService.instance.currentUser == null) {
      await AppDataService.instance.loadCurrentUser();
    }
  }

  Future<void> _sendTextOrSticker(String content,
      {String type = 'text'}) async {
    if (content.trim().isEmpty) return;
    await _ensureUser();
    final replyTxt = _replyingTo?.text ?? '';
    final replySnd = _replyingTo?.senderName ?? '';
    _msgController.clear();
    if (mounted) setState(() => _replyingTo = null);

    await AppDataService.instance.sendMessage(
      receiverId: widget.chatId,
      msgType: type,
      text: content.trim(),
      replyToText: replyTxt,
      replyToSender: replySnd,
    );
  }

  Future<void> _sendMedia(String type) async {
    await _ensureUser();
    final picker = ImagePicker();
    final XFile? file = type == 'image'
        ? await picker.pickImage(source: ImageSource.gallery, imageQuality: 100)
        : await picker.pickVideo(source: ImageSource.gallery);
    if (file == null) return;

    final replyTxt = _replyingTo?.text ?? '';
    final replySnd = _replyingTo?.senderName ?? '';
    if (mounted) {
      setState(() {
        _replyingTo = null;
        _sendingMedia = true;
      });
    }

    try {
      final bytes = await file.readAsBytes();
      final ext = type == 'image' ? 'jpg' : 'mp4';

      // Save local copy so offline outbox can also upload once reconnected
      String localCopy = file.path;
      if (!kIsWeb) {
        try {
          final dir = await getApplicationDocumentsDirectory();
          final saved = File(
              '${dir.path}/queued_${DateTime.now().millisecondsSinceEpoch}.$ext');
          await saved.writeAsBytes(bytes);
          localCopy = saved.path;
        } catch (_) {}
      }

      if (!AppDataService.instance.isOnline.value) {
        await AppDataService.instance.sendMessage(
          receiverId: widget.chatId,
          msgType: type,
          text: type == 'image' ? '📷 Photo' : '🎥 Video',
          localFilePath: localCopy,
          replyToText: replyTxt,
          replyToSender: replySnd,
        );
      } else {
        final url = await AppDataService.instance
            .uploadFileBytes(bytes, 'chat_media', ext);
        await AppDataService.instance.sendMessage(
          receiverId: widget.chatId,
          msgType: type,
          text: type == 'image' ? '📷 Photo' : '🎥 Video',
          mediaUrl: url,
          replyToText: replyTxt,
          replyToSender: replySnd,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to send $type: $e')));
      }
    }
    if (mounted) setState(() => _sendingMedia = false);
  }

  Future<void> _startVoiceRecording() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        String path = '';
        if (!kIsWeb) {
          final dir = await getApplicationDocumentsDirectory();
          path =
              '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
        }
        await _audioRecorder
            .start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);

        _recordTimer?.cancel();
        _recordSeconds = 0;
        _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
          if (mounted && _isRecordingActive) {
            setState(() => _recordSeconds++);
          }
        });

        _ampSub?.cancel();
        _ampSub = _audioRecorder
            .onAmplitudeChanged(const Duration(milliseconds: 120))
            .listen((amp) {
          if (mounted && _isRecordingActive) {
            final norm = ((amp.current + 60) / 60).clamp(0.0, 1.0);
            final h = 4.0 + (norm * 22.0);
            setState(() {
              _liveWaveBars.removeAt(0);
              _liveWaveBars.add(h);
            });
          }
        });

        if (mounted) {
          setState(() {
            _hasActiveRecording = true;
            _isRecordingActive = true;
            _recordedFilePath = '';
          });
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content:
                    Text('Microphone permission required for voice messages.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not start recording: $e')),
        );
      }
    }
  }

  Future<void> _pauseAndLockRecording() async {
    if (!_isRecordingActive) return;
    _recordTimer?.cancel();
    _ampSub?.cancel();
    try {
      final path = await _audioRecorder.stop();
      if (mounted) {
        setState(() {
          _isRecordingActive = false;
          _hasActiveRecording = true;
          _recordedFilePath = path ?? '';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isRecordingActive = false);
      }
    }
  }

  Future<void> _deleteRecordedVoice() async {
    _recordTimer?.cancel();
    _ampSub?.cancel();
    if (_isRecordingActive) {
      try {
        await _audioRecorder.stop();
      } catch (_) {}
    }
    if (!kIsWeb && _recordedFilePath.isNotEmpty) {
      try {
        final f = File(_recordedFilePath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _hasActiveRecording = false;
        _isRecordingActive = false;
        _recordedFilePath = '';
        _recordSeconds = 0;
      });
    }
  }

  Future<void> _sendRecordedVoice() async {
    _recordTimer?.cancel();
    _ampSub?.cancel();

    String finalPath = _recordedFilePath;
    if (_isRecordingActive) {
      try {
        finalPath = (await _audioRecorder.stop()) ?? '';
      } catch (_) {}
    }

    final replyTxt = _replyingTo?.text ?? '';
    final replySnd = _replyingTo?.senderName ?? '';

    if (mounted) {
      setState(() {
        _hasActiveRecording = false;
        _isRecordingActive = false;
        _recordedFilePath = '';
        _recordSeconds = 0;
        _replyingTo = null;
        _sendingMedia = true;
      });
    }

    try {
      await _ensureUser();
      if (finalPath.isNotEmpty) {
        if (!AppDataService.instance.isOnline.value) {
          await AppDataService.instance.sendMessage(
            receiverId: widget.chatId,
            msgType: 'voice',
            text: '🎤 Voice Message',
            localFilePath: finalPath,
            replyToText: replyTxt,
            replyToSender: replySnd,
          );
        } else {
          final bytes = kIsWeb
              ? await http.readBytes(Uri.parse(finalPath))
              : await File(finalPath).readAsBytes();
          final url = await AppDataService.instance
              .uploadFileBytes(bytes, 'chat_voice', 'm4a');
          await AppDataService.instance.sendMessage(
            receiverId: widget.chatId,
            msgType: 'voice',
            text: '🎤 Voice Message',
            mediaUrl: url,
            replyToText: replyTxt,
            replyToSender: replySnd,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Voice upload failed: $e')));
      }
    }
    if (mounted) setState(() => _sendingMedia = false);
  }

  String _formatTimer(int secs) {
    final m = (secs ~/ 60).toString().padLeft(1, '0');
    final s = (secs % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _openStickerPicker() {
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.builder(
          shrinkWrap: true,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 6),
          itemCount: _stickers.length,
          itemBuilder: (_, idx) => GestureDetector(
            onTap: () {
              Navigator.pop(context);
              _sendTextOrSticker(_stickers[idx], type: 'sticker');
            },
            child: Center(
                child:
                    Text(_stickers[idx], style: const TextStyle(fontSize: 32))),
          ),
        ),
      ),
    );
  }

  // Instagram-style long-press action sheet (Emoji Reaction bar + Reply + Copy + Unsend)
  void _showInstagramMessageActions(ChatMessage msg, bool isMe) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Quick Reaction Row
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: _quickReactions.map((emoji) {
                    final selected = msg.reaction == emoji;
                    return GestureDetector(
                      onTap: () async {
                        Navigator.pop(sheetCtx);
                        await AppDataService.instance.setMessageReaction(
                            msg.id, selected ? '' : emoji);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: selected
                              ? Colors.blue.withOpacity(0.2)
                              : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                        child: Text(emoji, style: const TextStyle(fontSize: 26)),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.reply),
                title: const Text('Reply'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  setState(() => _replyingTo = msg);
                },
              ),
              if (msg.msgType == 'text')
                ListTile(
                  leading: const Icon(Icons.copy),
                  title: const Text('Copy Text'),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: msg.text));
                    Navigator.pop(sheetCtx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Message copied')),
                    );
                  },
                ),
              if (isMe)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text('Unsend',
                      style: TextStyle(
                          color: Colors.red, fontWeight: FontWeight.bold)),
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _confirmDeleteOwnMessage(msg);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteOwnMessage(ChatMessage msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Unsend Message?'),
        content: const Text(
            'This will permanently remove this message for everyone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red, foregroundColor: Colors.white),
            onPressed: () async {
              await AppDataService.instance.deleteMessageForEveryone(msg.id);
              if (mounted) Navigator.pop(context);
            },
            child: const Text('Unsend'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeController.instance;
    final me = AppDataService.instance.currentUser;
    final isGroup = widget.chatId == 'group';

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (_isRecordingActive) {
          _pauseAndLockRecording();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: theme.primary,
          foregroundColor: Colors.white,
          titleSpacing: 0,
          title: Row(
            children: [
              if (!isGroup && widget.peerUser != null) ...[
                GestureDetector(
                  onTap: () => FullScreenProfilePhotoPage.open(
                    context,
                    name: widget.peerUser!.name,
                    photoBase64: widget.peerUser!.photoBase64,
                  ),
                  child: UserAvatar(
                    name: widget.peerUser!.name,
                    photoBase64: widget.peerUser!.photoBase64,
                    radius: 18,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (!isGroup && widget.peerUser != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => MemberInstagramProfileScreen(
                                member: widget.peerUser!)),
                      );
                    }
                  },
                  child: Text(
                    widget.chatTitle,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 18),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            // Offline status banner (Instagram DM style)
            ValueListenableBuilder<bool>(
              valueListenable: AppDataService.instance.isOnline,
              builder: (context, online, _) {
                if (online) return const SizedBox.shrink();
                return Container(
                  width: double.infinity,
                  color: Colors.orange.shade800,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.wifi_off, color: Colors.white, size: 15),
                      SizedBox(width: 8),
                      Text(
                        'Offline • Messages will send automatically when connected',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                );
              },
            ),
            if (_sendingMedia) const LinearProgressIndicator(),
            Expanded(
              child: StreamBuilder<List<AppUser>>(
                stream: AppDataService.instance.streamAllUsers(),
                builder: (context, userSnap) {
                  final userMap = <String, AppUser>{};
                  for (final u in (userSnap.data ?? [])) {
                    userMap[u.uid] = u;
                  }

                  return ValueListenableBuilder<List<ChatMessage>>(
                    valueListenable: AppDataService.instance.offlineOutbox,
                    builder: (context, queuedList, _) {
                      return StreamBuilder<List<ChatMessage>>(
                        stream: AppDataService.instance.streamMessages(),
                        builder: (context, snapshot) {
                          if (snapshot.connectionState ==
                                  ConnectionState.waiting &&
                              !snapshot.hasData &&
                              queuedList.isEmpty) {
                            return const Center(
                                child: CircularProgressIndicator());
                          }
                          final serverMsgs = snapshot.data ?? [];
                          final combined = [...serverMsgs, ...queuedList];
                          final messages = combined.where((m) {
                            if (isGroup) return m.receiverId == 'group';
                            return (m.senderId == me?.uid &&
                                    m.receiverId == widget.chatId) ||
                                (m.senderId == widget.chatId &&
                                    m.receiverId == me?.uid);
                          }).toList();

                          if (messages.isEmpty) {
                            return const Center(
                                child: Text('No messages yet.',
                                    style: TextStyle(color: Colors.grey)));
                          }

                          return ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.all(14),
                            itemCount: messages.length,
                            itemBuilder: (context, index) {
                              final msg = messages[index];
                              final isMe = msg.senderId == me?.uid;
                              final senderObj = userMap[msg.senderId];
                              final senderPhoto = senderObj?.photoBase64 ??
                                  msg.senderPhotoBase64;
                              final senderDisplayName =
                                  senderObj?.name ?? msg.senderName;

                              return _HalfSwipeReplyWrapper(
                                onReply: () =>
                                    setState(() => _replyingTo = msg),
                                child: GestureDetector(
                                  // Double-tap to heart like Instagram DM
                                  onDoubleTap: () {
                                    AppDataService.instance.setMessageReaction(
                                      msg.id,
                                      msg.reaction == '❤️' ? '' : '❤️',
                                    );
                                  },
                                  onLongPress: () =>
                                      _showInstagramMessageActions(msg, isMe),
                                  child: Align(
                                    alignment: isMe
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        Container(
                                          margin: EdgeInsets.only(
                                              bottom: msg.reaction.isNotEmpty
                                                  ? 18
                                                  : 10),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 10),
                                          constraints: BoxConstraints(
                                              maxWidth: MediaQuery.of(context)
                                                      .size
                                                      .width *
                                                  0.78),
                                          decoration: BoxDecoration(
                                            color: msg.msgType == 'sticker'
                                                ? Colors.transparent
                                                : (isMe
                                                    ? (msg.isPending
                                                        ? theme.accent
                                                            .withOpacity(0.68)
                                                        : theme.accent)
                                                    : Colors.grey
                                                        .withOpacity(0.16)),
                                            borderRadius:
                                                BorderRadius.circular(16),
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              if (msg.replyToText.isNotEmpty)
                                                Container(
                                                  margin: const EdgeInsets.only(
                                                      bottom: 6),
                                                  padding:
                                                      const EdgeInsets.all(6),
                                                  decoration: BoxDecoration(
                                                    color: Colors.black
                                                        .withOpacity(0.12),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                  child: Text(
                                                    '${msg.replyToSender}: ${msg.replyToText}',
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontStyle:
                                                          FontStyle.italic,
                                                      color: isMe
                                                          ? Colors.white70
                                                          : null,
                                                    ),
                                                  ),
                                                ),
                                              if (!isMe && isGroup)
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          bottom: 3),
                                                  child: Text(
                                                    senderDisplayName,
                                                    style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color: theme.accent),
                                                  ),
                                                ),
                                              if (msg.msgType == 'sticker')
                                                Text(msg.text,
                                                    style: const TextStyle(
                                                        fontSize: 42))
                                              else if (msg.msgType == 'image' &&
                                                  (msg.mediaUrl.isNotEmpty ||
                                                      msg.localFilePath
                                                          .isNotEmpty))
                                                GestureDetector(
                                                  onTap: msg.mediaUrl.isNotEmpty
                                                      ? () =>
                                                          FullScreenMediaViewer
                                                              .open(
                                                            context,
                                                            url: msg.mediaUrl,
                                                            mediaType: 'image',
                                                          )
                                                      : null,
                                                  child: ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                    child: msg.mediaUrl
                                                            .isNotEmpty
                                                        ? SmartImageWidget(
                                                            url: msg.mediaUrl,
                                                            height: 180,
                                                            fit: BoxFit.cover)
                                                        : (!kIsWeb
                                                            ? Image.file(
                                                                File(msg
                                                                    .localFilePath),
                                                                height: 180,
                                                                fit:
                                                                    BoxFit.cover)
                                                            : const Icon(
                                                                Icons.image)),
                                                  ),
                                                )
                                              else if (msg.msgType == 'video' &&
                                                  (msg.mediaUrl.isNotEmpty ||
                                                      msg.localFilePath
                                                          .isNotEmpty))
                                                InkWell(
                                                  onTap: msg.mediaUrl.isNotEmpty
                                                      ? () =>
                                                          FullScreenMediaViewer
                                                              .open(
                                                            context,
                                                            url: msg.mediaUrl,
                                                            mediaType: 'video',
                                                          )
                                                      : null,
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                          Icons
                                                              .play_circle_fill,
                                                          color: isMe
                                                              ? Colors.white
                                                              : theme.accent,
                                                          size: 30),
                                                      const SizedBox(width: 8),
                                                      Text(
                                                          msg.mediaUrl.isEmpty
                                                              ? 'Video queued (Offline)'
                                                              : 'Tap to Play Video',
                                                          style: TextStyle(
                                                              color: isMe
                                                                  ? Colors.white
                                                                  : null)),
                                                    ],
                                                  ),
                                                )
                                              else if (msg.msgType == 'voice')
                                                VoiceMessagePlayerBubble(
                                                  url: msg.mediaUrl,
                                                  label: msg.text,
                                                  isMe: isMe,
                                                  senderName: senderDisplayName,
                                                  senderPhotoBase64:
                                                      senderPhoto,
                                                )
                                              else
                                                Text(
                                                  msg.text,
                                                  style: TextStyle(
                                                      color: isMe
                                                          ? Colors.white
                                                          : null,
                                                      fontSize: 14.5),
                                                ),
                                              const SizedBox(height: 4),
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    msg.time,
                                                    style: TextStyle(
                                                        fontSize: 10,
                                                        color: isMe
                                                            ? Colors.white70
                                                            : Colors.grey),
                                                  ),
                                                  if (isMe) ...[
                                                    const SizedBox(width: 4),
                                                    Icon(
                                                      msg.isPending
                                                          ? Icons.schedule
                                                          : Icons.done_all,
                                                      size: 13,
                                                      color: msg.isPending
                                                          ? Colors.white70
                                                          : Colors.white,
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (msg.reaction.isNotEmpty)
                                          Positioned(
                                            bottom: 6,
                                            right: isMe ? 8 : null,
                                            left: isMe ? null : 8,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                color:
                                                    Theme.of(context).cardColor,
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withOpacity(0.15),
                                                    blurRadius: 4,
                                                  ),
                                                ],
                                              ),
                                              child: Text(
                                                msg.reaction,
                                                style: const TextStyle(
                                                    fontSize: 13),
                                              ),
                                            ),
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
                  );
                },
              ),
            ),
            if (_replyingTo != null)
              Container(
                color: Colors.grey.withOpacity(0.15),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.reply, size: 18, color: Colors.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Replying to ${_replyingTo!.senderName}: ${_replyingTo!.text}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => setState(() => _replyingTo = null),
                    ),
                  ],
                ),
              ),
            _hasActiveRecording
                ? Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 10),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      border: Border(
                          top: BorderSide(color: Colors.grey.withOpacity(0.2))),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.delete_outline,
                              color: Colors.red, size: 26),
                          tooltip: 'Delete recording',
                          onPressed: _deleteRecordedVoice,
                        ),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.grey.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  _isRecordingActive
                                      ? Icons.fiber_manual_record
                                      : Icons.pause_circle_filled,
                                  color: _isRecordingActive
                                      ? Colors.red
                                      : Colors.orange,
                                  size: 16,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _formatTimer(_recordSeconds),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: SizedBox(
                                    height: 26,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceEvenly,
                                      children: _liveWaveBars.map((h) {
                                        return AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 90),
                                          width: 2.5,
                                          height: _isRecordingActive ? h : 6.0,
                                          decoration: BoxDecoration(
                                            color: _isRecordingActive
                                                ? theme.accent
                                                : Colors.grey,
                                            borderRadius:
                                                BorderRadius.circular(2),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        if (_isRecordingActive)
                          IconButton(
                            icon: const Icon(Icons.pause_circle_outline,
                                color: Colors.orange, size: 28),
                            tooltip: 'Pause recording',
                            onPressed: _pauseAndLockRecording,
                          ),
                        CircleAvatar(
                          backgroundColor: theme.accent,
                          radius: 21,
                          child: IconButton(
                            icon: const Icon(Icons.send,
                                color: Colors.white, size: 19),
                            onPressed: _sendRecordedVoice,
                          ),
                        ),
                      ],
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.emoji_emotions_outlined),
                          onPressed: _openStickerPicker,
                        ),
                        IconButton(
                          icon: const Icon(Icons.attach_file),
                          onPressed: () {
                            showModalBottomSheet(
                              context: context,
                              builder: (_) => SafeArea(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ListTile(
                                      leading: const Icon(Icons.image),
                                      title: const Text('Send Image (HD)'),
                                      onTap: () {
                                        Navigator.pop(context);
                                        _sendMedia('image');
                                      },
                                    ),
                                    ListTile(
                                      leading: const Icon(Icons.videocam),
                                      title: const Text('Send Video (HD)'),
                                      onTap: () {
                                        Navigator.pop(context);
                                        _sendMedia('video');
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        Expanded(
                          child: TextField(
                            controller: _msgController,
                            decoration: InputDecoration(
                              hintText: 'Message...',
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24)),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        InkWell(
                          onTap: _startVoiceRecording,
                          borderRadius: BorderRadius.circular(24),
                          child: CircleAvatar(
                            backgroundColor: Colors.grey.withOpacity(0.25),
                            radius: 21,
                            child: Icon(Icons.mic,
                                color: theme.accent, size: 20),
                          ),
                        ),
                        const SizedBox(width: 6),
                        CircleAvatar(
                          backgroundColor: theme.accent,
                          radius: 22,
                          child: IconButton(
                            icon: const Icon(Icons.send,
                                color: Colors.white, size: 19),
                            onPressed: () =>
                                _sendTextOrSticker(_msgController.text),
                          ),
                        ),
                      ],
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

class _HalfSwipeReplyWrapper extends StatefulWidget {
  final Widget child;
  final VoidCallback onReply;

  const _HalfSwipeReplyWrapper({
    required this.child,
    required this.onReply,
  });

  @override
  State<_HalfSwipeReplyWrapper> createState() => _HalfSwipeReplyWrapperState();
}

class _HalfSwipeReplyWrapperState extends State<_HalfSwipeReplyWrapper> {
  double _dragOffset = 0.0;
  bool _triggered = false;

  @override
  Widget build(BuildContext context) {
    final maxSlide = MediaQuery.of(context).size.width * 0.45;
    final triggerThreshold = MediaQuery.of(context).size.width * 0.22;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: (details) {
        if (details.delta.dx > 0 || _dragOffset > 0) {
          setState(() {
            _dragOffset = (_dragOffset + details.delta.dx).clamp(0.0, maxSlide);
            if (_dragOffset >= triggerThreshold && !_triggered) {
              _triggered = true;
              widget.onReply();
            }
          });
        }
      },
      onHorizontalDragEnd: (_) {
        setState(() {
          _dragOffset = 0.0;
          _triggered = false;
        });
      },
      onHorizontalDragCancel: () {
        setState(() {
          _dragOffset = 0.0;
          _triggered = false;
        });
      },
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          if (_dragOffset > 6)
            Padding(
              padding: const EdgeInsets.only(left: 14),
              child: Opacity(
                opacity: (_dragOffset / triggerThreshold).clamp(0.0, 1.0),
                child: const Icon(Icons.reply, color: Colors.blue),
              ),
            ),
          AnimatedContainer(
            duration: _dragOffset == 0
                ? const Duration(milliseconds: 180)
                : Duration.zero,
            transform: Matrix4.translationValues(_dragOffset, 0, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}
