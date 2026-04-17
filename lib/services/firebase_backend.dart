  import 'dart:io';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fa;
import 'package:firebase_storage/firebase_storage.dart';

import '../models/models.dart';
import 'app_backend.dart';

/// Add your Firebase UID here for admin access. Find it in Firebase Console > Authentication.
const _adminUids = ['REPLACE_WITH_YOUR_FIREBASE_UID'];
const _chars = 'abcdefghjkmnpqrstuvwxyz23456789';

String _generateGroupCode() {
  final r = Random();
  return List.generate(6, (_) => _chars[r.nextInt(_chars.length)]).join();
}

class FirebaseBackend implements AppBackend {
  final fa.FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  FirebaseBackend({
    fa.FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  }) : _auth = auth ?? fa.FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? FirebaseStorage.instance;

  @override
  Stream<AuthUser?> authStateChanges() {
    return _auth.authStateChanges().map((u) {
      if (u == null) return null;
      return AuthUser(
        uid: u.uid,
        email: u.email,
        displayName: u.displayName,
        photoURL: null,
        userCode: null,
      );
    });
  }

  @override
  AuthUser? currentUser() {
    final u = _auth.currentUser;
    if (u == null) return null;
    return AuthUser(
      uid: u.uid,
      email: u.email,
      displayName: u.displayName,
      photoURL: null, // Fetched async via getProfilePhotoUrl
      userCode: null,
    );
  }

  Future<String?> _getProfilePhotoUrl(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      return doc.data()?['photoURL'] as String?;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await _ensureUserProfile();
  }

  @override
  Future<void> signUpWithEmailPassword({
    required String email,
    required String password,
  }) async {
    await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await _ensureUserProfile();
  }

  Future<void> _ensureUserProfile() async {
    final u = _auth.currentUser;
    if (u == null) return;
    final doc = _firestore.collection('users').doc(u.uid);
    final snapshot = await doc.get();
    String? code = (snapshot.data()?['userCode'] as String?) ?? '';
    if (code.isEmpty) {
      // Generate a short unique user code like ABC123.
      for (var i = 0; i < 10; i++) {
        final candidate = _generateGroupCode(); // reuse charset
        final exists = await _firestore
            .collection('users')
            .where('userCode', isEqualTo: candidate)
            .limit(1)
            .get();
        if (exists.docs.isEmpty) {
          code = candidate;
          break;
        }
      }
    }

    await doc.set({
      'uid': u.uid,
      'email': u.email,
      'displayName': u.displayName ?? (u.email?.split('@').first),
      'userCode': code ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  String generalChatId() => 'general';

  CollectionReference<Map<String, dynamic>> _messagesCollection(String chatId) {
    return _firestore.collection('chats').doc(chatId).collection('messages');
  }

  @override
  Stream<List<ChatMessage>> watchMessages({required String chatId}) {
    final uid = _auth.currentUser?.uid;
    return _messagesCollection(
      chatId,
    ).orderBy('timestamp', descending: false).limitToLast(200).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs.map((d) {
        final data = d.data();
        final ts = data['timestamp'];
        final DateTime timestamp = ts is Timestamp
            ? ts.toDate()
            : (ts is DateTime ? ts : DateTime.now());
        final senderUid = (data['uid'] as String?) ?? '';
        final senderEmail = (data['email'] as String?) ?? '';
        final senderName =
            (data['displayName'] as String?) ??
            (senderEmail.isNotEmpty ? senderEmail.split('@').first : 'User');
        final senderPhoto = data['photoURL'] as String?;
        final isDelivered = data['isDelivered'] as bool? ?? false;
        final isRead = data['isRead'] as bool? ?? false;
        final isUserMsg = uid != null && senderUid == uid;

        // Auto-mark as read if we are receiving this and it is unread
        if (!isUserMsg && !isRead) {
          d.reference.update({'isRead': true, 'isDelivered': true});
        }

        return ChatMessage(
          id: d.id,
          userId: senderUid,
          userName: senderName,
          userAvatar: senderPhoto ?? (data['avatar'] as String?) ?? '👤',
          message: (data['text'] as String?) ?? '',
          imageUrl: data['imageUrl'] as String?,
          timestamp: timestamp,
          isCurrentUser: isUserMsg,
          isDelivered: isDelivered,
          isRead: isRead,
        );
      }).toList();
    });
  }

  @override
  Future<void> sendMessage({
    required String chatId,
    required String text,
  }) async {
    final u = _auth.currentUser;
    if (u == null) throw StateError('Not signed in');
    final cleaned = text.trim();
    if (cleaned.isEmpty) return;

    final photoURL = await _getProfilePhotoUrl(u.uid);
    await _messagesCollection(chatId).add({
      'uid': u.uid,
      'email': u.email,
      'displayName': u.displayName ?? (u.email?.split('@').first),
      'photoURL': photoURL,
      'avatar': '👤',
      'text': cleaned,
      'isDelivered': false,
      'isRead': false,
      'timestamp': FieldValue.serverTimestamp(),
    });

    await _firestore.collection('chats').doc(chatId).set({
      'lastMessage': cleaned,
      'lastMessageTime': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> deleteMessage({
    required String chatId,
    required String messageId,
  }) async {
    final u = _auth.currentUser;
    if (u == null) throw StateError('Not signed in');
    
    await _messagesCollection(chatId).doc(messageId).delete();
  }

  @override
  Future<void> sendMediaMessage({
    required String chatId,
    required File file,
  }) async {
    final u = _auth.currentUser;
    if (u == null) throw StateError('Not signed in');

    // 1. Upload to storage
    final ext = file.path.split('.').last;
    final fileId = DateTime.now().millisecondsSinceEpoch.toString();
    final ref = _storage.ref().child('chats/$chatId/$fileId.$ext');
    await ref.putFile(file);
    final url = await ref.getDownloadURL();

    // 2. Add message to Firestore
    final photoURL = await _getProfilePhotoUrl(u.uid);
    await _messagesCollection(chatId).add({
      'uid': u.uid,
      'email': u.email,
      'displayName': u.displayName ?? (u.email?.split('@').first),
      'photoURL': photoURL,
      'avatar': '👤',
      'text': '📷 Media',
      'imageUrl': url,
      'isDelivered': false,
      'isRead': false,
      'timestamp': FieldValue.serverTimestamp(),
    });

    await _firestore.collection('chats').doc(chatId).set({
      'lastMessage': '📷 Media',
      'lastMessageTime': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<String?> getProfilePhotoUrl(String uid) => _getProfilePhotoUrl(uid);

  @override
  Future<String?> getCurrentUserCode() async {
    final u = _auth.currentUser;
    if (u == null) return null;
    final doc = await _firestore.collection('users').doc(u.uid).get();
    return doc.data()?['userCode'] as String?;
  }

  @override
  Future<Map<String, dynamic>?> findUserByCode(String code) async {
    final normalized = code.trim();
    if (normalized.isEmpty) return null;
    final snap = await _firestore
        .collection('users')
        .where('userCode', isEqualTo: normalized)
        .limit(1)
        .get();
    if (snap.docs.isEmpty) return null;
    final doc = snap.docs.first;
    final data = doc.data();
    return {'uid': doc.id, ...data};
  }

  @override
  Future<void> updateProfilePhoto(File imageFile) async {
    final u = _auth.currentUser;
    if (u == null) throw StateError('Not signed in');

    final ref = _storage.ref().child('profiles/${u.uid}.jpg');
    final snapshot = await ref.putFile(
      imageFile,
      SettableMetadata(contentType: 'image/jpeg'),
    );
    String url = await snapshot.ref.getDownloadURL();
    // Append a timestamp to the URL to force any CachedNetworkImages to refresh
    url = '$url&v=${DateTime.now().millisecondsSinceEpoch}';
    await _firestore.collection('users').doc(u.uid).set({
      'photoURL': url,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<String> createGroup(String name) async {
    final u = _auth.currentUser;
    if (u == null) throw StateError('Not signed in');

    String code = _generateGroupCode();
    int attempts = 0;
    while (attempts < 10) {
      try {
        final doc = await _firestore.collection('groups').doc(code).get();
        if (!doc.exists) break;
      } catch (e) {
        // If permission denied or other error, assume it might not exist and break to try writing it.
        // The chances of a 6-char collision are very low.
        break;
      }
      code = _generateGroupCode();
      attempts++;
    }
    await _firestore.collection('groups').doc(code).set({
      'name': name,
      'createdBy': u.uid,
      'members': [u.uid],
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _firestore
        .collection('users')
        .doc(u.uid)
        .collection('user_groups')
        .doc(code)
        .set({'joinedAt': FieldValue.serverTimestamp()});

    await _firestore.collection('chats').doc(code).set({
      'name': name,
      'type': 'group',
      'lastMessageTime': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return code;
  }

  @override
  Future<void> joinGroup(String groupCode) async {
    final u = _auth.currentUser;
    if (u == null) throw StateError('Not signed in');

    final code = groupCode.toLowerCase().trim();
    final groupDoc = await _firestore.collection('groups').doc(code).get();
    if (!groupDoc.exists) {
      throw StateError('Group not found');
    }

    final data = groupDoc.data()!;
    final members = List<String>.from(data['members'] ?? []);
    if (!members.contains(u.uid)) {
      members.add(u.uid);
      await _firestore.collection('groups').doc(code).update({
        'members': members,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await _firestore
        .collection('users')
        .doc(u.uid)
        .collection('user_groups')
        .doc(code)
        .set({'joinedAt': FieldValue.serverTimestamp()});
  }

  @override
  Stream<List<Chat>> watchUserChats() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value([]);

    final general = generalChatId();
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('user_groups')
        .snapshots()
        .asyncMap((userGroupsSnap) async {
          final chats = <Chat>[];

          // Add General chat
          final generalChatDoc = await _firestore
              .collection('chats')
              .doc(general)
              .get();
          DateTime lastTime = DateTime.fromMillisecondsSinceEpoch(0);
          if (generalChatDoc.exists) {
            final d = generalChatDoc.data();
            final ts = d?['lastMessageTime'];
            if (ts != null) {
              lastTime = ts is Timestamp ? ts.toDate() : DateTime.now();
            }
          }
          chats.add(
            Chat(
              id: general,
              otherUser: const User(
                id: 'general',
                name: 'Global Chat',
                avatar: '🌐',
                isOnline: true,
              ),
              messages: const [],
              lastMessageTime: lastTime,
              hasUnread: false,
            ),
          );

          for (final g in userGroupsSnap.docs) {
            final groupCode = g.id;
            final groupDoc = await _firestore
                .collection('groups')
                .doc(groupCode)
                .get();
            final chatDoc = await _firestore
                .collection('chats')
                .doc(groupCode)
                .get();

            String name = 'Group';
            DateTime groupLastTime = DateTime.fromMillisecondsSinceEpoch(0);
            if (groupDoc.exists) {
              name = (groupDoc.data()?['name'] as String?) ?? 'Group';
            }
            if (chatDoc.exists) {
              final d = chatDoc.data();
              final ts = d?['lastMessageTime'];
              if (ts != null) {
                groupLastTime = ts is Timestamp ? ts.toDate() : DateTime.now();
              }
            }

            chats.add(
              Chat(
                id: groupCode,
                otherUser: User(
                  id: groupCode,
                  name: name,
                  avatar: '👥',
                  isOnline: true,
                ),
                messages: const [],
                lastMessageTime: groupLastTime,
                hasUnread: false,
              ),
            );
          }

          chats.sort((a, b) => b.lastMessageTime.compareTo(a.lastMessageTime));
          return chats;
        });
  }

  @override
  Future<bool> isAdmin() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return false;
    if (_adminUids.contains(uid)) return true;
    try {
      final doc = await _firestore.collection('config').doc('admins').get();
      final list = doc.data()?['uids'] as List<dynamic>?;
      return list?.contains(uid) ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Stream<List<Map<String, dynamic>>> watchActiveUsers() {
    return _firestore.collection('users').limit(100).snapshots().map((snap) {
      return snap.docs.map((d) {
        final data = d.data();
        final ts = data['updatedAt'];
        return {
          'uid': d.id,
          'displayName': data['displayName'] ?? data['email'] ?? 'Unknown',
          'email': data['email'],
          'photoURL': data['photoURL'],
          'lastSeen': ts is Timestamp ? ts.toDate() : null,
        };
      }).toList();
    });
  }

  @override
  Future<List<Map<String, dynamic>>> findUsersByPhones(
    List<String> phones,
  ) async {
    if (phones.isEmpty) return [];
    final normalized = phones
        .map((p) => p.replaceAll(RegExp(r'\D'), ''))
        .where((p) => p.isNotEmpty)
        .toSet()
        .toList();
    if (normalized.isEmpty) return [];

    final users = <Map<String, dynamic>>[];
    final snaps = await Future.wait(
      normalized.map(
        (phone) => _firestore
            .collection('users')
            .where('phone', isEqualTo: phone)
            .limit(1)
            .get(),
      ),
    );
    for (final snap in snaps) {
      for (final d in snap.docs) {
        users.add({'uid': d.id, ...d.data()});
      }
    }
    return users;
  }

  @override
  Future<String> startCall({required String receiverId, required bool isVideo}) async {
    final u = _auth.currentUser;
    if (u == null) throw StateError('Not signed in');
    final name = u.displayName ?? u.email?.split('@').first ?? 'User';

    final doc = await _firestore.collection('calls').add({
      'callerId': u.uid,
      'callerName': name,
      'receiverId': receiverId,
      'callType': isVideo ? 'video' : 'voice',
      'status': 'ringing',
      'timestamp': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  @override
  Stream<Map<String, dynamic>?> watchIncomingCalls() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(null);

    return _firestore
        .collection('calls')
        .where('receiverId', isEqualTo: uid)
        .where('status', isEqualTo: 'ringing')
        .snapshots()
        .map((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        final doc = snapshot.docs.first;
        final data = doc.data();
        data['callId'] = doc.id;
        return data;
      }
      return null;
    });
  }

  @override
  Future<void> answerCall(String callId) async {
    await _firestore.collection('calls').doc(callId).update({'status': 'answered'});
  }

  @override
  Future<void> endCall(String callId) async {
    await _firestore.collection('calls').doc(callId).update({'status': 'ended'});
  }
}
