/// User model for chat participants.
class User {
  final String id;
  final String name;
  final String avatar;
  final bool isOnline;

  const User({
    required this.id,
    required this.name,
    required this.avatar,
    required this.isOnline,
  });
}

/// A single chat message.
class ChatMessage {
  final String id;
  final String userId;
  final String userName;
  final String userAvatar;
  final String message;
  final String? imageUrl;
  final DateTime timestamp;
  final bool isCurrentUser;
  final bool isDelivered;
  final bool isRead;

  const ChatMessage({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userAvatar,
    required this.message,
    this.imageUrl,
    required this.timestamp,
    required this.isCurrentUser,
    required this.isDelivered,
    required this.isRead,
  });
}

/// A chat conversation with another user.
class Chat {
  final String id;
  final User otherUser;
  final List<ChatMessage> messages;
  final DateTime lastMessageTime;
  final bool hasUnread;

  const Chat({
    required this.id,
    required this.otherUser,
    required this.messages,
    required this.lastMessageTime,
    required this.hasUnread,
  });
}
