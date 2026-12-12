import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import '../../services/app_data_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/smart_media_widgets.dart';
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

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _msgController = TextEditingController();
  final AudioRecorder _audioRecorder = AudioRecorder();
  ChatMessage? _replyingTo;
  bool _isRecording = false;
  bool _sendingMedia = false;

  static const List<String> _stickers = [
    '😀',
    '😂',
    '❤️',
    '🔥',
    '👏',
    '🎉',
    '😎',
    '🥳',
    '💯',
    '🙏',
    '🤝',
    '🏫'
  ];

  @override
  void dispose() {
    _audioRecorder.dispose();
    _msgController.dispose();
    super.dispose();
  }

  Future<void> _sendTextOrSticker(String content,
      {String type = 'text'}) async {
    if (content.trim().isEmpty) return;
    await AppDataService.instance.sendMessage(
      receiverId: widget.chatId,
      msgType: type,
      text: content.trim(),
      replyToText: _replyingTo?.text ?? '',
      replyToSender: _replyingTo?.senderName ?? '',
    );
    _msgController.clear();
    setState(() => _replyingTo = null);
  }

  Future<void> _sendMedia(String type) async {
    final picker = ImagePicker();
    final XFile? file = type == 'image'
        ? await picker.pickImage(source: ImageSource.gallery, imageQuality: 75)
        : await picker.pickVideo(source: ImageSource.gallery);
    if (file == null) return;

    setState(() => _sendingMedia = true);
    try {
      final bytes = await file.readAsBytes();
      final ext = type == 'image' ? 'jpg' : 'mp4';
      final url = await AppDataService.instance
          .uploadFileBytes(bytes, 'chat_media', ext);

      await AppDataService.instance.sendMessage(
        receiverId: widget.chatId,
        msgType: type,
        text: type == 'image' ? '📷 Photo' : '🎥 Video',
        mediaUrl: url,
        replyToText: _replyingTo?.text ?? '',
        replyToSender: _replyingTo?.senderName ?? '',
      );
      setState(() => _replyingTo = null);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to send $type: $e')));
      }
    }
    if (mounted) setState(() => _sendingMedia = false);
  }

  Future<void> _startVoiceRecording() async {
    if (await _audioRecorder.hasPermission()) {
      String path = '';
      if (!kIsWeb) {
        final dir = await getTemporaryDirectory();
        path = '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      }
      await _audioRecorder
          .start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
      setState(() => _isRecording = true);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content:
                  Text('Microphone permission required for voice messages.')),
        );
      }
    }
  }

  Future<void> _stopAndSendVoice() async {
    if (!_isRecording) return;
    setState(() {
      _isRecording = false;
      _sendingMedia = true;
    });
    try {
      final path = await _audioRecorder.stop();
      if (path != null && path.isNotEmpty) {
        final bytes = kIsWeb
            ? await http.readBytes(Uri.parse(path))
            : await File(path).readAsBytes();
        final url = await AppDataService.instance
            .uploadFileBytes(bytes, 'chat_voice', 'm4a');
        await AppDataService.instance.sendMessage(
          receiverId: widget.chatId,
          msgType: 'voice',
          text: '🎤 Voice Message',
          mediaUrl: url,
          replyToText: _replyingTo?.text ?? '',
          replyToSender: _replyingTo?.senderName ?? '',
        );
        setState(() => _replyingTo = null);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Voice upload failed: $e')));
      }
    }
    if (mounted) setState(() => _sendingMedia = false);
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

  void _openVideoFullScreen(String url) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            Center(child: SmartVideoPlayerWidget(url: url)),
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

  void _confirmDeleteForEveryone(ChatMessage msg) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Message?'),
        content: const Text(
            'This message will be deleted for everyone in this chat.'),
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
            child: const Text('Delete for Everyone'),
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

    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.primary,
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: GestureDetector(
          onTap: () {
            if (!isGroup && widget.peerUser != null) {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        MemberInstagramProfileScreen(member: widget.peerUser!)),
              );
            }
          },
          child: Row(
            children: [
              if (!isGroup && widget.peerUser != null) ...[
                UserAvatar(
                  name: widget.peerUser!.name,
                  photoBase64: widget.peerUser!.photoBase64,
                  radius: 18,
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  widget.chatTitle,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 18),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          if (_sendingMedia) const LinearProgressIndicator(),
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: AppDataService.instance.streamMessages(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final all = snapshot.data ?? [];
                final messages = all.where((m) {
                  if (isGroup) return m.receiverId == 'group';
                  return (m.senderId == me?.uid &&
                          m.receiverId == widget.chatId) ||
                      (m.senderId == widget.chatId && m.receiverId == me?.uid);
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
                    final isMe = msg.senderId == me?.uid;

                    return Dismissible(
                      key: Key('swipe_${msg.id}'),
                      direction: DismissDirection.startToEnd,
                      confirmDismiss: (_) async {
                        setState(() => _replyingTo = msg);
                        return false;
                      },
                      background: const Align(
                        alignment: Alignment.centerLeft,
                        child: Padding(
                          padding: EdgeInsets.only(left: 16),
                          child: Icon(Icons.reply, color: Colors.blue),
                        ),
                      ),
                      child: GestureDetector(
                        onLongPress: () => _confirmDeleteForEveryone(msg),
                        child: Align(
                          alignment: isMe
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.75),
                            decoration: BoxDecoration(
                              color: msg.msgType == 'sticker'
                                  ? Colors.transparent
                                  : (isMe
                                      ? theme.primary
                                      : Colors.grey.withOpacity(0.16)),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (msg.replyToText.isNotEmpty)
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 6),
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '${msg.replyToSender}: ${msg.replyToText}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontStyle: FontStyle.italic,
                                        color: isMe
                                            ? Colors.white70
                                            : Colors.black87,
                                      ),
                                    ),
                                  ),
                                if (!isMe && isGroup)
                                  Text(
                                    msg.senderName,
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: theme.primary),
                                  ),
                                if (msg.msgType == 'sticker')
                                  Text(msg.text,
                                      style: const TextStyle(fontSize: 42))
                                else if (msg.msgType == 'image' &&
                                    msg.mediaUrl.isNotEmpty)
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: SmartImageWidget(
                                        url: msg.mediaUrl,
                                        height: 180,
                                        fit: BoxFit.cover),
                                  )
                                else if (msg.msgType == 'video' &&
                                    msg.mediaUrl.isNotEmpty)
                                  InkWell(
                                    onTap: () =>
                                        _openVideoFullScreen(msg.mediaUrl),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.play_circle_fill,
                                            color: isMe
                                                ? Colors.white
                                                : theme.primary,
                                            size: 30),
                                        const SizedBox(width: 8),
                                        Text('Tap to Play Video',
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
                                  )
                                else
                                  Text(
                                    msg.text,
                                    style: TextStyle(
                                        color: isMe ? Colors.white : null,
                                        fontSize: 14.5),
                                  ),
                                const SizedBox(height: 4),
                                Text(
                                  msg.time,
                                  style: TextStyle(
                                      fontSize: 10,
                                      color:
                                          isMe ? Colors.white70 : Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (_replyingTo != null)
            Container(
              color: Colors.grey.withOpacity(0.15),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
          Padding(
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
                              title: const Text('Send Image'),
                              onTap: () {
                                Navigator.pop(context);
                                _sendMedia('image');
                              },
                            ),
                            ListTile(
                              leading: const Icon(Icons.videocam),
                              title: const Text('Send Video'),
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
                      hintText: _isRecording
                          ? 'Recording... Release to send'
                          : 'Message...',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                GestureDetector(
                  onLongPressStart: (_) => _startVoiceRecording(),
                  onLongPressEnd: (_) => _stopAndSendVoice(),
                  child: CircleAvatar(
                    backgroundColor: _isRecording
                        ? Colors.red
                        : Colors.grey.withOpacity(0.25),
                    radius: 21,
                    child: Icon(Icons.mic,
                        color: _isRecording ? Colors.white : theme.primary,
                        size: 20),
                  ),
                ),
                const SizedBox(width: 6),
                CircleAvatar(
                  backgroundColor: theme.primary,
                  radius: 22,
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white, size: 19),
                    onPressed: () => _sendTextOrSticker(_msgController.text),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
