import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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
  }) : createdAt = createdAt ?? DateTime.now();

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
      };

  factory AppUser.fromMap(Map<String, dynamic> map, {String fallbackId = ''}) {
    DateTime parsedDate = DateTime.now();
    if (map['createdAt'] is Timestamp) {
      parsedDate = (map['createdAt'] as Timestamp).toDate();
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
      createdAt: parsedDate,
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

class UserNote {
  final String uid;
  final String userName;
  final String userPhotoBase64;
  final String text;
  final String musicTitle;
  final String musicArtist;
  final String musicPreviewUrl;
  final DateTime createdAt;

  UserNote({
    required this.uid,
    required this.userName,
    required this.userPhotoBase64,
    required this.text,
    this.musicTitle = '',
    this.musicArtist = '',
    this.musicPreviewUrl = '',
    required this.createdAt,
  });

  factory UserNote.fromDoc(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>;
    DateTime dt = DateTime.now();
    if (map['createdAt'] is Timestamp) {
      dt = (map['createdAt'] as Timestamp).toDate();
    }
    return UserNote(
      uid: doc.id,
      userName: map['userName'] ?? 'Member',
      userPhotoBase64: map['userPhotoBase64'] ?? '',
      text: map['text'] ?? '',
      musicTitle: map['musicTitle'] ?? '',
      musicArtist: map['musicArtist'] ?? '',
      musicPreviewUrl: map['musicPreviewUrl'] ?? '',
      createdAt: dt,
    );
  }
}

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String receiverId;
  final String msgType;
  final String text;
  final String mediaUrl;
  final String replyToText;
  final String replyToSender;
  final String time;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.receiverId,
    this.msgType = 'text',
    required this.text,
    this.mediaUrl = '',
    this.replyToText = '',
    this.replyToSender = '',
    required this.time,
  });

  factory ChatMessage.fromDoc(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>;
    return ChatMessage(
      id: doc.id,
      senderId: map['senderId'] ?? '',
      senderName: map['senderName'] ?? 'Member',
      receiverId: map['receiverId'] ?? 'group',
      msgType: map['msgType'] ?? 'text',
      text: map['text'] ?? '',
      mediaUrl: map['mediaUrl'] ?? '',
      replyToText: map['replyToText'] ?? '',
      replyToSender: map['replyToSender'] ?? '',
      time: map['time'] ?? '',
    );
  }
}

class AppDataService {
  static final AppDataService instance = AppDataService._();
  AppDataService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  AppUser? currentUser;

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

  Future signInWithPhone(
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

  Future signUpWithPhone({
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
    if (detail.trim().isEmpty)
      return 'Please enter what you are studying or working on.';
    if (location.trim().isEmpty) return 'Please enter your location.';
    if (password.length < 6) return 'Password must be at least 6 characters.';

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: _phoneToEmail(countryCode, cleanPhone),
        password: password,
      );
      final docId = _makeNameDocId(name, cleanPhone);
      final base64Img = avatarBytes != null ? base64Encode(avatarBytes) : '';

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
        createdAt: DateTime.now(),
      );
      await _db.collection('users').doc(docId).set(user.toMap());
      currentUser = user;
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

  Future loadCurrentUser({String? fallbackUid}) async {
    final uid = fallbackUid ?? _auth.currentUser?.uid;
    if (uid != null) {
      final snap = await _db
          .collection('users')
          .where('uid', isEqualTo: uid)
          .limit(1)
          .get();
      if (snap.docs.isNotEmpty) {
        currentUser = AppUser.fromMap(snap.docs.first.data(),
            fallbackId: snap.docs.first.id);
      }
    }
  }

  Stream<List<AppUser>> streamAllUsers() {
    return _db.collection('users').snapshots().map(
          (snap) => snap.docs
              .map((d) => AppUser.fromMap(d.data(), fallbackId: d.id))
              .toList(),
        );
  }

  Future updateUserProfile(AppUser updated) async {
    await _db.collection('users').doc(updated.docId).set(updated.toMap());
    if (currentUser?.uid == updated.uid) {
      currentUser = updated;
    }
  }

  Future changeMobileNumber({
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
      final oldEmail = _phoneToEmail(profile.countryCode, profile.phone);
      final newEmail = _phoneToEmail(newCountryCode, cleanNewPhone);

      final cred = EmailAuthProvider.credential(
          email: oldEmail, password: currentPassword);
      await user.reauthenticateWithCredential(cred);
      await user.verifyBeforeUpdateEmail(newEmail);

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
      );

      await _db.collection('users').doc(newDocId).set(updatedUser.toMap());
      if (oldDocId != newDocId) {
        await _db.collection('users').doc(oldDocId).delete();
      }
      currentUser = updatedUser;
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

  Future deleteUser(String docId) async {
    await _db.collection('users').doc(docId).delete();
  }

  Future uploadFileBytes(Uint8List bytes, String folder, String ext) async {
    if (ext == 'jpg' && bytes.length < 700 * 1024) {
      return 'data:image/jpeg;base64,${base64Encode(bytes)}';
    }

    try {
      final request = http.MultipartRequest(
          'POST', Uri.parse('https://catbox.moe/user/api.php'));
      request.fields['reqtype'] = 'fileupload';
      request.files.add(
        http.MultipartFile.fromBytes(
          'fileToUpload',
          bytes,
          filename: '${DateTime.now().millisecondsSinceEpoch}.$ext',
        ),
      );
      final streamed = await request.send();
      final body = await streamed.stream.bytesToString();
      if (streamed.statusCode == 200 && body.startsWith('http')) {
        return body.trim();
      }
    } catch (_) {}

    final mime = ext == 'mp4'
        ? 'video/mp4'
        : (ext == 'm4a' || ext == 'aac' || ext == 'wav'
            ? 'audio/mp4'
            : 'image/jpeg');
    return 'data:$mime;base64,${base64Encode(bytes)}';
  }

  Stream<List<MemoryMediaPost>> streamMemories() {
    return _db
        .collection('memories')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => MemoryMediaPost.fromDoc(d)).toList());
  }

  Future addMemoryMedia(Uint8List bytes, String mediaType, String ext) async {
    final uid = currentUser?.uid ?? '';
    final url = await uploadFileBytes(bytes, 'memories', ext);
    await _db.collection('memories').add({
      'authorUid': uid,
      'mediaUrl': url,
      'mediaType': mediaType,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future deleteMemory(String memoryId) async {
    await _db.collection('memories').doc(memoryId).delete();
  }

  Stream<List<UserNote>> streamActiveNotes() {
    final cutoff = DateTime.now().subtract(const Duration(hours: 24));
    return _db.collection('notes').snapshots().map((snap) {
      return snap.docs
          .map((d) => UserNote.fromDoc(d))
          .where((n) => n.createdAt.isAfter(cutoff))
          .toList();
    });
  }

  Future publishNote({
    required String text,
    String musicTitle = '',
    String musicArtist = '',
    String musicPreviewUrl = '',
  }) async {
    final me = currentUser;
    if (me == null) return;
    await _db.collection('notes').doc(me.uid).set({
      'userName': me.name,
      'userPhotoBase64': me.photoBase64,
      'text': text,
      'musicTitle': musicTitle,
      'musicArtist': musicArtist,
      'musicPreviewUrl': musicPreviewUrl,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<ChatMessage>> streamMessages() {
    return _db
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map((d) => ChatMessage.fromDoc(d)).toList());
  }

  Future sendMessage({
    required String receiverId,
    String msgType = 'text',
    String text = '',
    String mediaUrl = '',
    String replyToText = '',
    String replyToSender = '',
  }) async {
    final sender = currentUser;
    if (sender == null) return;
    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    await _db.collection('messages').add({
      'senderId': sender.uid,
      'senderName': sender.name,
      'receiverId': receiverId,
      'msgType': msgType,
      'text': text,
      'mediaUrl': mediaUrl,
      'replyToText': replyToText,
      'replyToSender': replyToSender,
      'time': timeStr,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future deleteMessageForEveryone(String messageId) async {
    await _db.collection('messages').doc(messageId).delete();
  }

  Future fetchAppUpdateConfig() async {
    try {
      final doc = await _db.collection('app_config').doc('version_info').get();
      if (doc.exists && doc.data() != null) {
        final d = doc.data()!;
        return {
          'latestVersion': d['latestVersion']?.toString() ?? '2.0.0',
          'releaseNotes':
              d['releaseNotes']?.toString() ?? 'Latest version installed.',
          'apkUrl': d['apkUrl']?.toString() ?? '',
        };
      }
    } catch (_) {}
    return {
      'latestVersion': '2.0.0',
      'releaseNotes': 'Latest version installed.',
      'apkUrl': ''
    };
  }

  Future signOut() async {
    await _auth.signOut();
    currentUser = null;
  }
}
