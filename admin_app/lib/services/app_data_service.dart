import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show ChangeNotifier, ValueNotifier, kIsWeb;
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:path_provider/path_provider.dart';

class AppUser {
  final String docId;
  final String uid;
  String name;
  String countryCode;
  String phone;
  String status;
  String detail;
  String location;
  String photoBase64;
  String photoUrl;
  DateTime createdAt;
  DateTime lastActiveAt;

  AppUser({
    required this.docId,
    required this.uid,
    required this.name,
    this.countryCode = '+91',
    required this.phone,
    required this.status,
    required this.detail,
    required this.location,
    this.photoBase64 = '',
    this.photoUrl = '',
    DateTime? createdAt,
    DateTime? lastActiveAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        lastActiveAt = lastActiveAt ?? createdAt ?? DateTime.now();

  String get fullPhone => '$countryCode $phone';

  Map<String, dynamic> toMap() => {
        'docId': docId,
        'uid': uid,
        'name': name,
        'countryCode': countryCode,
        'phone': phone,
        'status': status,
        'detail': detail,
        'location': location,
        'photoBase64': photoBase64,
        'photoUrl': photoUrl,
        'createdAt': Timestamp.fromDate(createdAt),
        'lastActiveAt': Timestamp.fromDate(lastActiveAt),
      };

  Map<String, dynamic> toJsonMap() => {
        'docId': docId,
        'uid': uid,
        'name': name,
        'countryCode': countryCode,
        'phone': phone,
        'status': status,
        'detail': detail,
        'location': location,
        'photoBase64': photoBase64,
        'photoUrl': photoUrl,
        'createdAtMs': createdAt.millisecondsSinceEpoch,
        'lastActiveAtMs': lastActiveAt.millisecondsSinceEpoch,
      };

  factory AppUser.fromMap(Map<String, dynamic> map, {String fallbackId = ''}) {
    DateTime parsedCreated = DateTime.now();
    if (map['createdAt'] is Timestamp) {
      parsedCreated = (map['createdAt'] as Timestamp).toDate();
    } else if (map['createdAtMs'] is int) {
      parsedCreated = DateTime.fromMillisecondsSinceEpoch(map['createdAtMs']);
    }
    DateTime parsedActive = parsedCreated;
    if (map['lastActiveAt'] is Timestamp) {
      parsedActive = (map['lastActiveAt'] as Timestamp).toDate();
    } else if (map['lastActiveAtMs'] is int) {
      parsedActive = DateTime.fromMillisecondsSinceEpoch(map['lastActiveAtMs']);
    }
    return AppUser(
      docId: map['docId'] ?? fallbackId,
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      countryCode: map['countryCode'] ?? '+91',
      phone: map['phone'] ?? '',
      status: map['status'] ?? 'Studying',
      detail: map['detail'] ?? '',
      location: map['location'] ?? '',
      photoBase64: map['photoBase64'] ?? '',
      photoUrl: map['photoUrl'] ?? '',
      createdAt: parsedCreated,
      lastActiveAt: parsedActive,
    );
  }
}

class MemoryMediaPost {
  final String id;
  final String authorUid;
  final String mediaUrl;
  final String mediaType;
  final DateTime createdAt;

  MemoryMediaPost({
    required this.id,
    required this.authorUid,
    required this.mediaUrl,
    required this.mediaType,
    required this.createdAt,
  });

  Map<String, dynamic> toJsonMap() => {
        'id': id,
        'authorUid': authorUid,
        'mediaUrl': mediaUrl,
        'mediaType': mediaType,
        'createdAtMs': createdAt.millisecondsSinceEpoch,
      };

  factory MemoryMediaPost.fromJsonMap(Map<String, dynamic> map) {
    return MemoryMediaPost(
      id: map['id'] ?? '',
      authorUid: map['authorUid'] ?? '',
      mediaUrl: map['mediaUrl'] ?? '',
      mediaType: map['mediaType'] ?? 'image',
      createdAt: DateTime.fromMillisecondsSinceEpoch(
          map['createdAtMs'] ?? DateTime.now().millisecondsSinceEpoch),
    );
  }

  factory MemoryMediaPost.fromDoc(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>;
    DateTime dt = DateTime.now();
    if (map['createdAt'] is Timestamp) {
      dt = (map['createdAt'] as Timestamp).toDate();
    }
    return MemoryMediaPost(
      id: doc.id,
      authorUid: map['authorUid'] ?? '',
      mediaUrl: map['mediaUrl'] ?? '',
      mediaType: map['mediaType'] ?? 'image',
      createdAt: dt,
    );
  }
}

class PendingMediaUpload {
  final String id;
  final String authorUid;
  final String mediaType;
  final String localFilePath;
  final Uint8List? previewBytes;
  double progress;
  String statusLabel;
  bool isWaitingForNetwork;
  bool failed;

  PendingMediaUpload({
    required this.id,
    this.authorUid = '',
    required this.mediaType,
    this.localFilePath = '',
    this.previewBytes,
    this.progress = 0.05,
    this.statusLabel = 'Posting...',
    this.isWaitingForNetwork = false,
    this.failed = false,
  });

  Map<String, dynamic> toJsonMap() => {
        'id': id,
        'authorUid': authorUid,
        'mediaType': mediaType,
        'localFilePath': localFilePath,
        'statusLabel': statusLabel,
        'isWaitingForNetwork': isWaitingForNetwork,
      };

  factory PendingMediaUpload.fromJsonMap(Map<String, dynamic> map) {
    Uint8List? thumb;
    final path = map['localFilePath'] ?? '';
    if (!kIsWeb && path.isNotEmpty && (map['mediaType'] ?? 'image') == 'image') {
      try {
        final f = File(path);
        if (f.existsSync()) thumb = f.readAsBytesSync();
      } catch (_) {}
    }
    return PendingMediaUpload(
      id: map['id'] ?? '',
      authorUid: map['authorUid'] ?? '',
      mediaType: map['mediaType'] ?? 'image',
      localFilePath: path,
      previewBytes: thumb,
      progress: 0.0,
      statusLabel: map['statusLabel'] ?? 'Waiting for network...',
      isWaitingForNetwork: map['isWaitingForNetwork'] ?? true,
    );
  }
}

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String senderPhotoBase64;
  final String receiverId;
  final String msgType;
  final String text;
  final String mediaUrl;
  final String localFilePath;
  final String replyToText;
  final String replyToSender;
  final String reaction;
  final String time;
  final bool isPending;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    this.senderPhotoBase64 = '',
    required this.receiverId,
    this.msgType = 'text',
    required this.text,
    this.mediaUrl = '',
    this.localFilePath = '',
    this.replyToText = '',
    this.replyToSender = '',
    this.reaction = '',
    required this.time,
    this.isPending = false,
  });

  Map<String, dynamic> toJsonMap() => {
        'id': id,
        'senderId': senderId,
        'senderName': senderName,
        'senderPhotoBase64': senderPhotoBase64,
        'receiverId': receiverId,
        'msgType': msgType,
        'text': text,
        'mediaUrl': mediaUrl,
        'localFilePath': localFilePath,
        'replyToText': replyToText,
        'replyToSender': replyToSender,
        'reaction': reaction,
        'time': time,
        'isPending': isPending,
      };

  factory ChatMessage.fromJsonMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['id'] ?? '',
      senderId: map['senderId'] ?? '',
      senderName: map['senderName'] ?? 'Member',
      senderPhotoBase64: map['senderPhotoBase64'] ?? '',
      receiverId: map['receiverId'] ?? 'group',
      msgType: map['msgType'] ?? 'text',
      text: map['text'] ?? '',
      mediaUrl: map['mediaUrl'] ?? '',
      localFilePath: map['localFilePath'] ?? '',
      replyToText: map['replyToText'] ?? '',
      replyToSender: map['replyToSender'] ?? '',
      reaction: map['reaction'] ?? '',
      time: map['time'] ?? '',
      isPending: map['isPending'] ?? false,
    );
  }

  factory ChatMessage.fromDoc(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>;
    return ChatMessage(
      id: doc.id,
      senderId: map['senderId'] ?? '',
      senderName: map['senderName'] ?? 'Member',
      senderPhotoBase64: map['senderPhotoBase64'] ?? '',
      receiverId: map['receiverId'] ?? 'group',
      msgType: map['msgType'] ?? 'text',
      text: map['text'] ?? '',
      mediaUrl: map['mediaUrl'] ?? '',
      replyToText: map['replyToText'] ?? '',
      replyToSender: map['replyToSender'] ?? '',
      reaction: map['reaction'] ?? '',
      time: map['time'] ?? '',
      isPending: doc.metadata.hasPendingWrites,
    );
  }
}

class AppDataService extends ChangeNotifier {
  static final AppDataService instance = AppDataService._();
  AppDataService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  AppUser? currentUser;

  final ValueNotifier<bool> isOnline = ValueNotifier<bool>(true);
  final ValueNotifier<List<PendingMediaUpload>> pendingUploads =
      ValueNotifier<List<PendingMediaUpload>>([]);
  final ValueNotifier<List<ChatMessage>> offlineOutbox =
      ValueNotifier<List<ChatMessage>>([]);

  List<AppUser> _cachedUsers = [];
  List<MemoryMediaPost> _cachedMemories = [];
  List<ChatMessage> _cachedMessages = [];
  bool _flushingOutbox = false;

  Future<void> initOfflineAndConnectivity() async {
    try {
      _db.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
      );
    } catch (_) {}

    await _restoreLocalCache();

    try {
      final results = await Connectivity().checkConnectivity();
      isOnline.value = !results.contains(ConnectivityResult.none);
      if (isOnline.value) {
        flushOfflineOutbox();
        flushOfflineUploads();
      }
      Connectivity().onConnectivityChanged.listen((res) {
        final online = !res.contains(ConnectivityResult.none);
        isOnline.value = online;
        if (online) {
          flushOfflineOutbox();
          flushOfflineUploads();
        }
      });
    } catch (_) {}
  }

  Future<void> _restoreLocalCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userStr = prefs.getString('cache_current_user');
      if (userStr != null && userStr.isNotEmpty) {
        currentUser = AppUser.fromMap(jsonDecode(userStr));
      }

      final usersStr = prefs.getString('cache_all_users');
      if (usersStr != null && usersStr.isNotEmpty) {
        final list = jsonDecode(usersStr) as List;
        _cachedUsers = list
            .map((e) => AppUser.fromMap(Map<String, dynamic>.from(e)))
            .toList();
      }

      final memStr = prefs.getString('cache_memories');
      if (memStr != null && memStr.isNotEmpty) {
        final list = jsonDecode(memStr) as List;
        _cachedMemories = list
            .map((e) =>
                MemoryMediaPost.fromJsonMap(Map<String, dynamic>.from(e)))
            .toList();
      }

      final msgStr = prefs.getString('cache_messages');
      if (msgStr != null && msgStr.isNotEmpty) {
        final list = jsonDecode(msgStr) as List;
        _cachedMessages = list
            .map((e) => ChatMessage.fromJsonMap(Map<String, dynamic>.from(e)))
            .toList();
      }

      final outboxStr = prefs.getString('cache_offline_outbox');
      if (outboxStr != null && outboxStr.isNotEmpty) {
        final list = jsonDecode(outboxStr) as List;
        offlineOutbox.value = list
            .map((e) => ChatMessage.fromJsonMap(Map<String, dynamic>.from(e)))
            .toList();
      }

      final upStr = prefs.getString('cache_offline_uploads');
      if (upStr != null && upStr.isNotEmpty) {
        final list = jsonDecode(upStr) as List;
        pendingUploads.value = list
            .map((e) =>
                PendingMediaUpload.fromJsonMap(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {}
  }

  Future<void> _saveOfflineUploadsCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queued =
          pendingUploads.value.where((u) => u.localFilePath.isNotEmpty).toList();
      await prefs.setString(
        'cache_offline_uploads',
        jsonEncode(queued.map((u) => u.toJsonMap()).toList()),
      );
    } catch (_) {}
  }

  Future<void> _saveCurrentUserCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (currentUser != null) {
        await prefs.setString(
            'cache_current_user', jsonEncode(currentUser!.toJsonMap()));
      } else {
        await prefs.remove('cache_current_user');
      }
    } catch (_) {}
  }

  Future<void> _saveOutboxCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'cache_offline_outbox',
        jsonEncode(offlineOutbox.value.map((m) => m.toJsonMap()).toList()),
      );
    } catch (_) {}
  }

  String _phoneToEmail(String countryCode, String phone) {
    final cc = countryCode.replaceAll(RegExp(r'[^0-9]'), '');
    final clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
    return '${cc}_$clean@10breunion.app';
  }

  String _makeNameDocId(String name, String phone) {
    final safeName = name.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final suffix = cleanPhone.length >= 4
        ? cleanPhone.substring(cleanPhone.length - 4)
        : cleanPhone;
    return '${safeName}_$suffix';
  }

  Future<void> touchActiveHeartbeat() async {
    try {
      final me = currentUser;
      if (me != null && isOnline.value) {
        final now = DateTime.now();
        me.lastActiveAt = now;
        await _db.collection('users').doc(me.docId).update({
          'lastActiveAt': Timestamp.fromDate(now),
        });
      }
    } catch (_) {}
  }

  Future<String?> signInWithPhone(
      String countryCode, String phone, String password) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanPhone.length < 7) return 'Please enter a valid mobile number.';
    if (password.length < 6) return 'Password must be at least 6 characters.';

    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: _phoneToEmail(countryCode, cleanPhone),
        password: password,
      );
      await loadCurrentUser(fallbackUid: cred.user!.uid);
      if (currentUser == null) {
        await _auth.signOut();
        return 'Your account has been disabled or removed by Admin.';
      }
      await _saveCurrentUserCache();
      await touchActiveHeartbeat();
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
        return 'Invalid mobile number or password.';
      }
      return e.message ??
          'Login failed. Please check your mobile number and password.';
    } catch (e) {
      return 'Connection error: $e';
    }
  }

  Future<String?> signUpWithPhone({
    required String name,
    required String countryCode,
    required String phone,
    required String password,
    required String status,
    required String detail,
    required String location,
    Uint8List? avatarBytes,
  }) async {
    final cleanPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (name.trim().isEmpty) return 'Please enter your name.';
    if (cleanPhone.length < 7) return 'Please enter a valid mobile number.';
    if (detail.trim().isEmpty) {
      return 'Please enter what you are studying or working on.';
    }
    if (location.trim().isEmpty) return 'Please enter your location.';
    if (password.length < 6) return 'Password must be at least 6 characters.';

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: _phoneToEmail(countryCode, cleanPhone),
        password: password,
      );
      final docId = _makeNameDocId(name, cleanPhone);
      final base64Img = avatarBytes != null ? base64Encode(avatarBytes) : '';
      final now = DateTime.now();

      final user = AppUser(
        docId: docId,
        uid: cred.user!.uid,
        name: name.trim(),
        countryCode: countryCode,
        phone: cleanPhone,
        status: status,
        detail: detail.trim(),
        location: location.trim(),
        photoBase64: base64Img,
        createdAt: now,
        lastActiveAt: now,
      );
      await _db.collection('users').doc(docId).set(user.toMap());
      currentUser = user;
      await _saveCurrentUserCache();
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        return 'This mobile number is already registered. Please sign in or use another number.';
      }
      return e.message ?? 'Registration failed.';
    } catch (e) {
      return 'Connection error: $e';
    }
  }

  Future<void> loadCurrentUser({String? fallbackUid}) async {
    final uid = fallbackUid ?? _auth.currentUser?.uid;
    if (uid != null) {
      try {
        final snap = await _db
            .collection('users')
            .where('uid', isEqualTo: uid)
            .limit(1)
            .get();
        if (snap.docs.isNotEmpty) {
          currentUser = AppUser.fromMap(snap.docs.first.data(),
              fallbackId: snap.docs.first.id);
          await _saveCurrentUserCache();
          return;
        }
      } catch (_) {}
      // Offline fallback: use cached profile if UID matches
      if (currentUser != null && currentUser!.uid == uid) {
        return;
      }
      final cachedMatch = _cachedUsers.where((u) => u.uid == uid).toList();
      if (cachedMatch.isNotEmpty) {
        currentUser = cachedMatch.first;
      }
    }
  }

  Stream<List<AppUser>> streamAllUsers() async* {
    if (_cachedUsers.isNotEmpty) {
      yield _cachedUsers;
    }
    yield* _db.collection('users').snapshots().map((snap) {
      final list = snap.docs
          .map((d) => AppUser.fromMap(d.data(), fallbackId: d.id))
          .toList();
      if (list.isNotEmpty) {
        _cachedUsers = list;
        SharedPreferences.getInstance().then((prefs) {
          prefs.setString('cache_all_users',
              jsonEncode(list.map((u) => u.toJsonMap()).toList()));
        });
      }
      return list.isNotEmpty ? list : _cachedUsers;
    });
  }

  Future<void> updateUserProfile(AppUser updated) async {
    updated.lastActiveAt = DateTime.now();
    await _db.collection('users').doc(updated.docId).set(updated.toMap());
    if (currentUser?.uid == updated.uid) {
      currentUser = updated;
      await _saveCurrentUserCache();
    }
  }

  Future<bool> verifyCurrentPassword(String password) async {
    final user = _auth.currentUser;
    final profile = currentUser;
    if (user == null || profile == null || password.length < 6) return false;
    try {
      final currentAuthEmail =
          user.email ?? _phoneToEmail(profile.countryCode, profile.phone);
      final cred = EmailAuthProvider.credential(
          email: currentAuthEmail, password: password);
      await user.reauthenticateWithCredential(cred);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> changeMobileNumber({
    required String currentPassword,
    required String newCountryCode,
    required String newPhone,
  }) async {
    final user = _auth.currentUser;
    final profile = currentUser;
    if (user == null || profile == null) return 'Not logged in.';

    final cleanNewPhone = newPhone.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanNewPhone.length < 7) return 'Enter a valid new mobile number.';

    try {
      final existing = await _db
          .collection('users')
          .where('phone', isEqualTo: cleanNewPhone)
          .where('countryCode', isEqualTo: newCountryCode)
          .get();
      if (existing.docs.any((d) => d.data()['uid'] != profile.uid)) {
        return 'This new mobile number is already registered by another user.';
      }

      final oldAuthEmail =
          user.email ?? _phoneToEmail(profile.countryCode, profile.phone);
      final newAuthEmail = _phoneToEmail(newCountryCode, cleanNewPhone);

      final cred = EmailAuthProvider.credential(
          email: oldAuthEmail, password: currentPassword);
      await user.reauthenticateWithCredential(cred);

      await user.verifyBeforeUpdateEmail(newAuthEmail);
      await user.reload();

      final oldDocId = profile.docId;
      final newDocId = _makeNameDocId(profile.name, cleanNewPhone);

      final updatedUser = AppUser(
        docId: newDocId,
        uid: profile.uid,
        name: profile.name,
        countryCode: newCountryCode,
        phone: cleanNewPhone,
        status: profile.status,
        detail: profile.detail,
        location: profile.location,
        photoBase64: profile.photoBase64,
        photoUrl: profile.photoUrl,
        createdAt: profile.createdAt,
        lastActiveAt: DateTime.now(),
      );

      await _db.collection('users').doc(newDocId).set(updatedUser.toMap());
      if (oldDocId != newDocId) {
        await _db.collection('users').doc(oldDocId).delete();
      }
      currentUser = updatedUser;
      await _saveCurrentUserCache();
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return 'Incorrect password. Please try again.';
      }
      if (e.code == 'email-already-in-use') {
        return 'This new mobile number is already registered by another user.';
      }
      return e.message ?? 'Could not update mobile number.';
    } catch (e) {
      return 'Error updating mobile number: $e';
    }
  }

  Future<String?> changeUserPassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    final profile = currentUser;
    if (user == null || profile == null) return 'Not logged in.';
    if (newPassword.length < 6) {
      return 'New password must be at least 6 characters.';
    }

    try {
      final currentAuthEmail =
          user.email ?? _phoneToEmail(profile.countryCode, profile.phone);
      final cred = EmailAuthProvider.credential(
          email: currentAuthEmail, password: currentPassword);
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return 'Incorrect current password. Please try again.';
      }
      if (e.code == 'weak-password') {
        return 'New password is too weak. Use at least 6 characters.';
      }
      return e.message ?? 'Could not update password.';
    } catch (e) {
      return 'Error updating password: $e';
    }
  }

  Future<void> deleteUserAndAllContent(String docId, String uid) async {
    await _db.collection('users').doc(docId).delete();
    if (uid.isNotEmpty) {
      final memSnap = await _db
          .collection('memories')
          .where('authorUid', isEqualTo: uid)
          .get();
      for (final d in memSnap.docs) {
        await d.reference.delete();
      }

      final sentSnap = await _db
          .collection('messages')
          .where('senderId', isEqualTo: uid)
          .get();
      for (final d in sentSnap.docs) {
        await d.reference.delete();
      }

      final recvSnap = await _db
          .collection('messages')
          .where('receiverId', isEqualTo: uid)
          .get();
      for (final d in recvSnap.docs) {
        await d.reference.delete();
      }
    }
  }

  // Real-time progress upload to catbox.moe in original HD quality
  Future<String> uploadFileBytes(
    Uint8List bytes,
    String folder,
    String ext, {
    void Function(double progress)? onProgress,
  }) async {
    try {
      final uri = Uri.parse('https://catbox.moe/user/api.php');
      final request = http.MultipartRequest('POST', uri);
      request.fields['reqtype'] = 'fileupload';

      int sentBytes = 0;
      final totalBytes = bytes.length;
      final stream = Stream<List<int>>.fromIterable(
        _chunkBytes(bytes, 32 * 1024),
      ).transform(
        StreamTransformer<List<int>, List<int>>.fromHandlers(
          handleData: (chunk, sink) {
            sentBytes += chunk.length;
            if (onProgress != null && totalBytes > 0) {
              onProgress((sentBytes / totalBytes).clamp(0.05, 0.95));
            }
            sink.add(chunk);
          },
        ),
      );

      request.files.add(
        http.MultipartFile(
          'fileToUpload',
          stream,
          totalBytes,
          filename: '${DateTime.now().millisecondsSinceEpoch}.$ext',
        ),
      );

      final streamed = await request.send();
      final body = await streamed.stream.bytesToString();
      if (onProgress != null) onProgress(1.0);
      if (streamed.statusCode == 200 && body.startsWith('http')) {
        return body.trim();
      }
    } catch (_) {}

    final mime = ext == 'mp4'
        ? 'video/mp4'
        : (ext == 'm4a' || ext == 'aac' || ext == 'wav'
            ? 'audio/mp4'
            : 'image/jpeg');
    if (onProgress != null) onProgress(1.0);
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  Iterable<List<int>> _chunkBytes(Uint8List data, int chunkSize) sync* {
    for (int i = 0; i < data.length; i += chunkSize) {
      final end = (i + chunkSize < data.length) ? i + chunkSize : data.length;
      yield data.sublist(i, end);
    }
  }

  Stream<List<MemoryMediaPost>> streamMemories() async* {
    if (_cachedMemories.isNotEmpty) {
      yield _cachedMemories;
    }
    yield* _db
        .collection('memories')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => MemoryMediaPost.fromDoc(d)).toList();
      if (list.isNotEmpty) {
        _cachedMemories = list;
        SharedPreferences.getInstance().then((prefs) {
          prefs.setString('cache_memories',
              jsonEncode(list.map((m) => m.toJsonMap()).toList()));
        });
      }
      return list.isNotEmpty ? list : _cachedMemories;
    });
  }

  bool _flushingUploads = false;

  // Offline-capable Instagram-style upload:
  // If offline -> saves file locally, shows in bottom upload bar ("Waiting for internet..."), and publishes to gallery only after internet reconnects!
  Future<void> startInstagramStyleMemoryUpload(
      Uint8List bytes, String mediaType, String ext) async {
    final uploadId = 'up_${DateTime.now().millisecondsSinceEpoch}';
    final uid = currentUser?.uid ?? '';

    String savedPath = '';
    if (!kIsWeb) {
      try {
        final dir = await getApplicationDocumentsDirectory();
        final f = File('${dir.path}/mem_queue_$uploadId.$ext');
        await f.writeAsBytes(bytes);
        savedPath = f.path;
      } catch (_) {}
    }

    bool online = isOnline.value;
    try {
      final res = await Connectivity().checkConnectivity();
      online = !res.contains(ConnectivityResult.none);
      isOnline.value = online;
    } catch (_) {}

    final item = PendingMediaUpload(
      id: uploadId,
      authorUid: uid,
      mediaType: mediaType,
      localFilePath: savedPath,
      previewBytes: mediaType == 'image' ? bytes : null,
      progress: online ? 0.08 : 0.0,
      statusLabel: online
          ? (mediaType == 'image' ? 'Posting photo...' : 'Posting video...')
          : 'Waiting for internet...',
      isWaitingForNetwork: !online,
    );

    pendingUploads.value = [...pendingUploads.value, item];
    await _saveOfflineUploadsCache();

    if (online) {
      await _processSingleUploadItem(item, bytes, ext);
    }
  }

  Future<void> _processSingleUploadItem(
      PendingMediaUpload item, Uint8List bytes, String ext) async {
    item.isWaitingForNetwork = false;
    item.failed = false;
    item.statusLabel =
        item.mediaType == 'image' ? 'Posting photo...' : 'Posting video...';
    item.progress = 0.1;
    pendingUploads.value = [...pendingUploads.value];

    try {
      final uid =
          item.authorUid.isNotEmpty ? item.authorUid : (currentUser?.uid ?? '');
      final url = await uploadFileBytes(
        bytes,
        'memories',
        ext,
        onProgress: (p) {
          item.progress = p;
          pendingUploads.value = [...pendingUploads.value];
        },
      );

      item.statusLabel = 'Finishing up...';
      item.progress = 0.98;
      pendingUploads.value = [...pendingUploads.value];

      await _db.collection('memories').add({
        'authorUid': uid,
        'mediaUrl': url,
        'mediaType': item.mediaType,
        'createdAt': FieldValue.serverTimestamp(),
      });

      item.progress = 1.0;
      item.statusLabel = 'Posted to Gallery!';
      pendingUploads.value = [...pendingUploads.value];
      await Future.delayed(const Duration(milliseconds: 950));

      if (!kIsWeb && item.localFilePath.isNotEmpty) {
        try {
          final f = File(item.localFilePath);
          if (await f.exists()) await f.delete();
        } catch (_) {}
      }

      pendingUploads.value =
          pendingUploads.value.where((u) => u.id != item.id).toList();
      await _saveOfflineUploadsCache();
    } catch (_) {
      item.isWaitingForNetwork = true;
      item.statusLabel = 'Waiting for internet...';
      item.progress = 0.0;
      pendingUploads.value = [...pendingUploads.value];
      await _saveOfflineUploadsCache();
    }
  }

  Future<void> flushOfflineUploads() async {
    if (_flushingUploads) return;
    final waitingItems =
        pendingUploads.value.where((u) => u.isWaitingForNetwork).toList();
    if (waitingItems.isEmpty) return;

    _flushingUploads = true;
    try {
      for (final item in waitingItems) {
        if (!kIsWeb && item.localFilePath.isNotEmpty) {
          final f = File(item.localFilePath);
          if (await f.exists()) {
            final bytes = await f.readAsBytes();
            final ext = item.mediaType == 'image' ? 'jpg' : 'mp4';
            await _processSingleUploadItem(item, bytes, ext);
          } else {
            pendingUploads.value =
                pendingUploads.value.where((u) => u.id != item.id).toList();
            await _saveOfflineUploadsCache();
          }
        }
      }
    } finally {
      _flushingUploads = false;
    }
  }

  Future<void> deleteMemory(String memoryId) async {
    await _db.collection('memories').doc(memoryId).delete();
  }

  Stream<List<ChatMessage>> streamMessages() async* {
    if (_cachedMessages.isNotEmpty) {
      yield _cachedMessages;
    }
    yield* _db
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) {
      final list = snap.docs.map((d) => ChatMessage.fromDoc(d)).toList();
      if (list.isNotEmpty) {
        _cachedMessages = list;
        SharedPreferences.getInstance().then((prefs) {
          prefs.setString('cache_messages',
              jsonEncode(list.map((m) => m.toJsonMap()).toList()));
        });
      }
      return list.isNotEmpty ? list : _cachedMessages;
    });
  }

  // Instagram-style sendMessage with offline queue!
  // When offline, stores message locally (`isPending: true`) and delivers automatically when back online!
  Future<void> sendMessage({
    required String receiverId,
    String msgType = 'text',
    String text = '',
    String mediaUrl = '',
    String localFilePath = '',
    String replyToText = '',
    String replyToSender = '',
    String? customSenderId,
    String? customSenderName,
    String? customSenderPhotoBase64,
  }) async {
    final sender = currentUser;
    final sId = customSenderId ?? sender?.uid;
    final sName = customSenderName ?? sender?.name ?? 'Member';
    final sPhoto = customSenderPhotoBase64 ?? sender?.photoBase64 ?? '';
    if (sId == null || sId.isEmpty) return;

    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    // Check current connectivity
    bool currentlyOnline = isOnline.value;
    try {
      final res = await Connectivity().checkConnectivity();
      currentlyOnline = !res.contains(ConnectivityResult.none);
      isOnline.value = currentlyOnline;
    } catch (_) {}

    if (!currentlyOnline) {
      final pendingMsg = ChatMessage(
        id: 'local_${now.millisecondsSinceEpoch}',
        senderId: sId,
        senderName: sName,
        senderPhotoBase64: sPhoto,
        receiverId: receiverId,
        msgType: msgType,
        text: text,
        mediaUrl: mediaUrl,
        localFilePath: localFilePath,
        replyToText: replyToText,
        replyToSender: replyToSender,
        time: timeStr,
        isPending: true,
      );
      offlineOutbox.value = [...offlineOutbox.value, pendingMsg];
      await _saveOutboxCache();
      return;
    }

    await _db.collection('messages').add({
      'senderId': sId,
      'senderName': sName,
      'senderPhotoBase64': sPhoto,
      'receiverId': receiverId,
      'msgType': msgType,
      'text': text,
      'mediaUrl': mediaUrl,
      'replyToText': replyToText,
      'replyToSender': replyToSender,
      'reaction': '',
      'time': timeStr,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> flushOfflineOutbox() async {
    if (_flushingOutbox || offlineOutbox.value.isEmpty) return;
    _flushingOutbox = true;

    try {
      final queue = List<ChatMessage>.from(offlineOutbox.value);
      for (final msg in queue) {
        try {
          String finalMediaUrl = msg.mediaUrl;
          if (finalMediaUrl.isEmpty &&
              msg.localFilePath.isNotEmpty &&
              !kIsWeb) {
            final f = File(msg.localFilePath);
            if (await f.exists()) {
              final bytes = await f.readAsBytes();
              final ext = msg.msgType == 'image'
                  ? 'jpg'
                  : (msg.msgType == 'video' ? 'mp4' : 'm4a');
              finalMediaUrl =
                  await uploadFileBytes(bytes, 'chat_media', ext);
            }
          }

          await _db.collection('messages').add({
            'senderId': msg.senderId,
            'senderName': msg.senderName,
            'senderPhotoBase64': msg.senderPhotoBase64,
            'receiverId': msg.receiverId,
            'msgType': msg.msgType,
            'text': msg.text,
            'mediaUrl': finalMediaUrl,
            'replyToText': msg.replyToText,
            'replyToSender': msg.replyToSender,
            'reaction': msg.reaction,
            'time': msg.time,
            'createdAt': FieldValue.serverTimestamp(),
          });

          offlineOutbox.value =
              offlineOutbox.value.where((m) => m.id != msg.id).toList();
          await _saveOutboxCache();
        } catch (_) {
          // Keep in outbox if still failing
        }
      }
    } finally {
      _flushingOutbox = false;
    }
  }

  // Instagram-style message reaction (double-tap heart or reaction bar)
  Future<void> setMessageReaction(String messageId, String emoji) async {
    if (messageId.startsWith('local_')) return;
    try {
      await _db.collection('messages').doc(messageId).update({
        'reaction': emoji,
      });
    } catch (_) {}
  }

  Future<void> deleteMessageForEveryone(String messageId) async {
    if (messageId.startsWith('local_')) {
      offlineOutbox.value =
          offlineOutbox.value.where((m) => m.id != messageId).toList();
      await _saveOutboxCache();
      return;
    }
    await _db.collection('messages').doc(messageId).delete();
  }

  Future<Map<String, String>> fetchAppUpdateConfig(
      {bool isAdminApp = false}) async {
    String latestVersion = '2.0.0';
    String releaseNotes = 'You are using the latest version.';

    try {
      final doc = await _db.collection('app_config').doc('version_info').get();
      if (doc.exists && doc.data() != null) {
        final d = doc.data()!;
        latestVersion = d['latestVersion']?.toString() ?? latestVersion;
        releaseNotes = d['releaseNotes']?.toString() ?? releaseNotes;
      }
    } catch (_) {}

    return {
      'latestVersion': latestVersion,
      'releaseNotes': releaseNotes,
    };
  }

  Future<void> signOut() async {
    await _auth.signOut();
    currentUser = null;
    await _saveCurrentUserCache();
  }
}
