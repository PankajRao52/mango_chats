// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:mango_chats/main.dart';
import 'package:mango_chats/models/models.dart';
import 'package:mango_chats/services/app_backend.dart';

void main() {
  testWidgets('App shows splash then login screen', (WidgetTester tester) async {
    await tester.pumpWidget(ChatAppWidget(backend: _FakeBackend()));
    expect(find.text('Mango Chats'), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pump();

    expect(find.text('Welcome back'), findsOneWidget);
  });
}

class _FakeBackend implements AppBackend {
  @override
  Stream<AuthUser?> authStateChanges() => const Stream<AuthUser?>.empty();

  @override
  AuthUser? currentUser() => null;

  @override
  String generalChatId() => 'general';

  @override
  Future<void> sendMessage({required String chatId, required String text}) async {}

  @override
  Future<void> sendMediaMessage({required String chatId, required File file}) async {}

  @override
  Future<void> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<void> signUpWithEmailPassword({
    required String email,
    required String password,
  }) async {}

  @override
  Stream<List<ChatMessage>> watchMessages({required String chatId}) =>
      const Stream<List<ChatMessage>>.empty();

  @override
  Future<String?> getProfilePhotoUrl(String uid) async => null;

  @override
  Future<void> updateProfilePhoto(File imageFile) async {}

  @override
  Future<String> createGroup(String name) async => 'abc123';

  @override
  Future<void> joinGroup(String groupCode) async {}

  @override
  Stream<List<Chat>> watchUserChats() =>
      Stream.value([Chat(id: 'general', otherUser: const User(id: 'general', name: 'General', avatar: '💬', isOnline: true), messages: const [], lastMessageTime: DateTime.now(), hasUnread: false)]);

  @override
  Future<bool> isAdmin() async => false;

  @override
  Stream<List<Map<String, dynamic>>> watchActiveUsers() =>
      const Stream.empty();

  @override
  Future<List<Map<String, dynamic>>> findUsersByPhones(List<String> phones) async =>
      [];

  @override
  Future<String?> getCurrentUserCode() async => null;

  @override
  Future<Map<String, dynamic>?> findUserByCode(String code) async => null;

  @override
  Future<void> deleteMessage({required String chatId, required String messageId}) async {}
  
  @override
  Future<String> startCall({required String receiverId, required bool isVideo}) async => 'call_123';
  
  @override
  Stream<Map<String, dynamic>?> watchIncomingCalls() => const Stream<Map<String, dynamic>?>.empty();
  
  @override
  Future<void> answerCall(String callId) async {}
  
  @override
  Future<void> endCall(String callId) async {}
}
