import 'dart:io';

import '../models/models.dart';

/// Backend contract for auth, chat, groups, profile, admin.
abstract class AppBackend {
  Stream<AuthUser?> authStateChanges();
  AuthUser? currentUser();

  Future<void> signInWithEmailPassword({
    required String email,
    required String password,
  });

  Future<void> signUpWithEmailPassword({
    required String email,
    required String password,
  });

  Future<void> signOut();

  String generalChatId();

  Stream<List<ChatMessage>> watchMessages({required String chatId});

  Future<void> sendMessage({required String chatId, required String text});

  /// Delete a message for everyone or just me (implemented via Firestore)
  Future<void> deleteMessage({required String chatId, required String messageId});

  /// Send an image/video message
  Future<void> sendMediaMessage({required String chatId, required File file});

  /// Profile photo URL. Null if not set.
  Future<String?> getProfilePhotoUrl(String uid);

  /// Upload profile picture from file.
  Future<void> updateProfilePhoto(File imageFile);

  /// App-assigned user code (username / Mango ID) for the current user.
  Future<String?> getCurrentUserCode();

  /// Look up another user by their app-assigned user code.
  /// Returns a map with at least {uid, displayName, email, userCode, photoURL}.
  Future<Map<String, dynamic>?> findUserByCode(String code);

  /// Create a new group. Returns the unique 6-char group code.
  Future<String> createGroup(String name);

  /// Join a group by its unique code.
  Future<void> joinGroup(String groupCode);

  /// Stream of chats (general + groups) for the current user.
  Stream<List<Chat>> watchUserChats();

  /// Whether the current user is an admin.
  Future<bool> isAdmin();

  /// Active users (for admin). Returns list of {uid, displayName, email, lastSeen}.
  Stream<List<Map<String, dynamic>>> watchActiveUsers();

  /// App users that match given phone numbers (for contacts sync).
  Future<List<Map<String, dynamic>>> findUsersByPhones(List<String> phones);

  /// Start an outgoing call (signals Firestore `calls` collection). Returns call ID.
  Future<String> startCall({required String receiverId, required bool isVideo});

  /// Listen to the `calls` collection where receiverId == my uid AND status == "ringing"
  Stream<Map<String, dynamic>?> watchIncomingCalls();

  /// Answer the call (changes status to "answered")
  Future<void> answerCall(String callId);

  /// End or reject the call (changes status to "ended")
  Future<void> endCall(String callId);
}

class AuthUser {
  final String uid;
  final String? email;
  final String? displayName;
  final String? photoURL;
  final String? userCode;

  const AuthUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoURL,
    this.userCode,
  });
}
