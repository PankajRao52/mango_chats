import 'dart:io';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../models/models.dart';
import '../services/app_backend.dart';
import '../screens/admin_screen.dart';
import '../screens/contacts_screen.dart';
import '../screens/group_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/settings_screen.dart';
import '../widgets/chat_list_item.dart';
import '../widgets/message_bubble.dart';
import '../widgets/message_input.dart';
import '../widgets/user_profile_menu.dart';
import '../widgets/avatar_widget.dart';
import '../screens/call_screen.dart';
import '../screens/incoming_call_screen.dart';

class ChatScreen extends StatefulWidget {
  final AppBackend backend;

  const ChatScreen({super.key, required this.backend});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late TextEditingController messageController;
  Chat? selectedChat;
  bool _showChatListOnNarrow = true;
  String? _userPhotoUrl;
  bool _isAdmin = false;
  int _unreadNotificationCount = 0;
  StreamSubscription? _incomingCallSub;

  @override
  void initState() {
    super.initState();
    messageController = TextEditingController();
    _loadUserPhoto();
    _checkAdmin();

    // Listen to in-app foreground messages
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    // Listen for incoming calls dynamically
    _incomingCallSub = widget.backend.watchIncomingCalls().listen((callData) {
      if (callData != null && mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => IncomingCallScreen(
              backend: widget.backend,
              callId: callData['callId'],
              callerName: callData['callerName'] ?? 'Someone',
              isVideoCall: callData['callType'] == 'video',
            ),
          ),
        );
      }
    });
  }

  void _handleForegroundMessage(RemoteMessage message) {
    if (!mounted) return;
    setState(() {
      _unreadNotificationCount++;
    });

    final title = message.notification?.title ?? 'New Message';
    final body = message.notification?.body ?? 'You have a new message';

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF2563EB),
        margin: const EdgeInsets.only(top: 16, left: 16, right: 16, bottom: 80),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        elevation: 10,
        content: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.chat_bubble, color: Colors.white, size: 28),
                if (_unreadNotificationCount > 0)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                        color: Colors.redAccent,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$_unreadNotificationCount',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    body,
                    style: const TextStyle(color: Colors.white70),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: 'DISMISS',
          textColor: const Color(0xFF38BDF8),
          onPressed: () {
            setState(() {
              _unreadNotificationCount = 0;
            });
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
          },
        ),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  @override
  void dispose() {
    messageController.dispose();
    _incomingCallSub?.cancel();
    super.dispose();
  }

  Future<void> _loadUserPhoto() async {
    final uid = widget.backend.currentUser()?.uid;
    if (uid == null) return;
    final url = await widget.backend.getProfilePhotoUrl(uid);
    if (mounted) setState(() => _userPhotoUrl = url);
  }

  Future<void> _checkAdmin() async {
    final admin = await widget.backend.isAdmin();
    if (mounted) setState(() => _isAdmin = admin);
  }

  void _selectChat(Chat chat) {
    setState(() {
      selectedChat = chat;
      _showChatListOnNarrow = false;
    });
  }

  void _openGroupScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => GroupScreen(backend: widget.backend)),
    ).then((_) => _loadUserPhoto());
  }

  void _openContactsScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ContactsScreen(backend: widget.backend),
      ),
    );
  }

  void _openAdminScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AdminScreen(backend: widget.backend)),
    );
  }

  void _showAdminLoginPrompt() {
    final idController = TextEditingController();
    final passController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E293B),
          title: const Text(
            'Admin Portal Login',
            style: TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: idController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Admin ID',
                  labelStyle: TextStyle(color: Colors.white54),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.white24),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: passController,
                obscureText: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Password',
                  labelStyle: TextStyle(color: Colors.white54),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.white24),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.white54),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
              ),
              onPressed: () {
                if (idController.text.trim() == 'admin_mango' &&
                    passController.text == 'MangoAdmin2026!') {
                  Navigator.pop(context);
                  _openAdminScreen();
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Invalid ID or Password'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              },
              child: const Text('Login', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _openProfileScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProfileScreen(backend: widget.backend)),
    ).then((_) => _loadUserPhoto());
  }

  void _openSettingsScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  String _displayName(AuthUser? u) {
    final dn = u?.displayName?.trim();
    if (dn != null && dn.isNotEmpty) return dn;
    final email = u?.email?.trim();
    if (email != null && email.isNotEmpty) return email.split('@').first;
    return 'You';
  }

  void _openProfileMenu() {
    final user = widget.backend.currentUser();
    UserProfileMenu.show(
      context,
      userName: _displayName(user),
      userAvatar: _userPhotoUrl ?? '👤',
      isOnline: true,
      onAction: (action) async {
        switch (action) {
          case UserProfileMenuAction.chats:
            // Already on chats
            break;
          case UserProfileMenuAction.groups:
            _openGroupScreen();
            break;
          case UserProfileMenuAction.calls:
            _openContactsScreen(); // Represents calls dashboard for now
            break;
          case UserProfileMenuAction.profile:
            _openProfileScreen();
            break;
          case UserProfileMenuAction.admin:
            _showAdminLoginPrompt();
            break;
          case UserProfileMenuAction.settings:
            _openSettingsScreen();
            break;
          case UserProfileMenuAction.logout:
            await widget.backend.signOut();
            break;
        }
      },
    );
  }

  Future<void> _sendMessage(String text) async {
    final chat = selectedChat;
    if (chat == null) return;
    await widget.backend.sendMessage(chatId: chat.id, text: text);
    messageController.clear();
  }

  Future<void> _sendImage() async {
    final chat = selectedChat;
    if (chat == null) return;
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (picked != null) {
      await widget.backend.sendMediaMessage(
        chatId: chat.id,
        file: File(picked.path),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.backend.currentUser();
    return StreamBuilder<List<Chat>>(
      stream: widget.backend.watchUserChats(),
      builder: (context, chatSnap) {
        final chats =
            chatSnap.data ??
            [
              Chat(
                id: widget.backend.generalChatId(),
                otherUser: const User(
                  id: 'general',
                  name: 'Global Chat',
                  avatar: '🌐',
                  isOnline: true,
                ),
                messages: const [],
                lastMessageTime: DateTime.now(),
                hasUnread: false,
              ),
            ];
        final current = selectedChat ?? chats.first;
        if (selectedChat == null ||
            !chats.any((c) => c.id == selectedChat!.id)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) setState(() => selectedChat = chats.first);
          });
        }

        return PopScope(
          canPop: _showChatListOnNarrow || MediaQuery.sizeOf(context).width >= 820,
          onPopInvokedWithResult: (didPop, result) {
            if (didPop) return;
            if (!_showChatListOnNarrow && MediaQuery.sizeOf(context).width < 820) {
              setState(() => _showChatListOnNarrow = true);
            }
          },
          child: Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            floatingActionButton: _showChatListOnNarrow
                ? FloatingActionButton(
                    onPressed: _openContactsScreen,
                    backgroundColor: const Color(0xFF2563EB),
                    child: const Icon(
                      Icons.chat_bubble,
                      color: Color(0xFFFFFFFF),
                    ),
                  )
                : null,
            body: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final isNarrow = width < 820;

              final sidebar = _Sidebar(
                userName: _displayName(user),
                userAvatar: _userPhotoUrl ?? '👤',
                onOpenMenu: _openProfileMenu,
                chats: chats,
                selectedChatId: current.id,
                onSelectChat: _selectChat,
                onCreateGroup: _openGroupScreen,
                onContacts: _openContactsScreen,
                onAdmin: _isAdmin ? _openAdminScreen : null,
              );

              final conversation = _Conversation(
                chat: current,
                isNarrow: isNarrow,
                onBack: () => setState(() => _showChatListOnNarrow = true),
                messagesStream: widget.backend.watchMessages(
                  chatId: current.id,
                ),
                messageController: messageController,
                onSend: _sendMessage,
                onAttach: _sendImage,
                backend: widget.backend,
              );

              if (!isNarrow) {
                return Row(
                  children: [
                    SizedBox(width: 320, child: sidebar),
                    const VerticalDivider(
                      width: 1,
                      thickness: 1,
                      color: Color(0xFF1E293B),
                    ),
                    Expanded(child: conversation),
                  ],
                );
              }

              return AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (Widget child, Animation<double> animation) {
                  return SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(1.0, 0.0),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  );
                },
                child: _showChatListOnNarrow
                    ? KeyedSubtree(
                        key: const ValueKey('sidebar'),
                        child: sidebar,
                      )
                    : KeyedSubtree(
                        key: const ValueKey('conv'),
                        child: conversation,
                      ),
              );
            },
          ),
        ),
      );
    },
  );
}
}

class _Sidebar extends StatelessWidget {
  final String userName;
  final String userAvatar;
  final VoidCallback onOpenMenu;
  final List<Chat> chats;
  final String selectedChatId;
  final ValueChanged<Chat> onSelectChat;
  final VoidCallback onCreateGroup;
  final VoidCallback onContacts;
  final VoidCallback? onAdmin;

  const _Sidebar({
    required this.userName,
    required this.userAvatar,
    required this.onOpenMenu,
    required this.chats,
    required this.selectedChatId,
    required this.onSelectChat,
    required this.onCreateGroup,
    required this.onContacts,
    this.onAdmin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        children: [
          // Custom AppBar-like header
          Container(
            padding: const EdgeInsets.fromLTRB(16, 48, 16, 16),
            decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Mango Chats',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFFFFFFF),
                    letterSpacing: 0.5,
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.search,
                        color: Color(0xFFFFFFFF),
                        size: 26,
                      ),
                      onPressed: () {},
                    ),
                    const SizedBox(width: 12),
                    _GlowingMenuIcon(onTap: onOpenMenu),
                  ],
                ),
              ],
            ),
          ),
          // Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search chats...',
                hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                prefixIcon: const Icon(Icons.search, color: Color(0xFF94A3B8)),
                filled: true,
                fillColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1E293B) : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
              style: const TextStyle(color: Color(0xFFFFFFFF)),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              decoration: BoxDecoration(color: Theme.of(context).scaffoldBackgroundColor),
              child: ListView.separated(
                padding: const EdgeInsets.only(
                  top: 8,
                  bottom: 80,
                ), // bottom padding for FAB
                itemCount: chats.length,
                separatorBuilder: (context, index) => const Divider(
                  height: 1,
                  thickness: 1,
                  color: Color(0xFF1E293B),
                  indent: 72,
                ),
                itemBuilder: (context, index) {
                  final chat = chats[index];
                  final isSelected = chat.id == selectedChatId;
                  return ChatListItem(
                    chat: chat,
                    isSelected: isSelected,
                    onTap: () => onSelectChat(chat),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Conversation extends StatelessWidget {
  final Chat chat;
  final bool isNarrow;
  final VoidCallback onBack;
  final Stream<List<ChatMessage>> messagesStream;
  final TextEditingController messageController;
  final Future<void> Function(String) onSend;
  final VoidCallback onAttach;
  final AppBackend backend;

  const _Conversation({
    required this.chat,
    required this.isNarrow,
    required this.onBack,
    required this.messagesStream,
    required this.messageController,
    required this.onSend,
    required this.onAttach,
    required this.backend,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ConversationHeader(
          chat: chat,
          isNarrow: isNarrow,
          onBack: onBack,
          backend: backend,
        ),
        Expanded(
          child: Container(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: StreamBuilder<List<ChatMessage>>(
              stream: messagesStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Error loading messages:\n${snapshot.error}',
                        style: const TextStyle(color: Colors.redAccent),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final messages = snapshot.data ?? const <ChatMessage>[];
                final viewMessages = messages.reversed.toList(growable: false);
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  itemCount: viewMessages.length,
                  itemBuilder: (context, index) {
                    final message = viewMessages[index];
                    return GestureDetector(
                      onLongPress: () {
                        showModalBottomSheet(
                          context: context,
                          backgroundColor: Theme.of(context).cardColor,
                          shape: const RoundedRectangleBorder(
                            borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                          ),
                          builder: (ctx) => SafeArea(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  margin: const EdgeInsets.only(top: 10, bottom: 8),
                                  width: 36,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Colors.white24,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                ListTile(
                                  leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                                  title: const Text('Delete for Me', style: TextStyle(color: Colors.redAccent)),
                                  onTap: () async {
                                    Navigator.pop(ctx);
                                    try {
                                      await backend.deleteMessage(
                                        chatId: chat.id,
                                        messageId: message.id,
                                      );
                                    } catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Failed to delete: $e')),
                                        );
                                      }
                                    }
                                  },
                                ),
                                const SizedBox(height: 8),
                              ],
                            ),
                          ),
                        );
                      },
                      child: MessageBubble(message: message),
                    );
                  },
                );
              },
            ),
          ),
        ),
        MessageInput(
          controller: messageController,
          onSend: onSend,
          onAttach: onAttach,
        ),
      ],
    );
  }
}

class _ConversationHeader extends StatelessWidget {
  final Chat chat;
  final bool isNarrow;
  final VoidCallback onBack;
  final AppBackend backend;

  const _ConversationHeader({
    required this.chat,
    required this.isNarrow,
    required this.onBack,
    required this.backend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 40, 12, 10),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: const Border(bottom: BorderSide(color: Color(0xFF1E293B), width: 1)),
      ),
      child: Row(
        children: [
          // ALWAYS show back arrow in conversation view
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back),
            color: Color(0xFFFFFFFF).withValues(alpha: 0.9),
            tooltip: 'Back',
          ),
          AvatarWidget(avatar: chat.otherUser.avatar, radius: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  chat.otherUser.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFFFFFFF),
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: chat.otherUser.isOnline
                            ? Colors.green
                            : Color(0xFF94A3B8),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      chat.otherUser.isOnline ? 'Online' : 'Offline',
                      style: TextStyle(
                        fontSize: 12,
                        color: Color(0xFFFFFFFF).withValues(alpha: 0.75),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.call_outlined),
            tooltip: 'Voice Call',
            color: Color(0xFFFFFFFF).withValues(alpha: 0.85),
            onPressed: () async {
              try {
                final callId = await backend.startCall(
                  receiverId: chat.otherUser.id,
                  isVideo: false,
                );
                final user = backend.currentUser();
                if (!context.mounted) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CallScreen(
                      callID: callId,
                      userID: user?.uid ?? 'unknown',
                      userName: user?.displayName ?? user?.email ?? 'User',
                      isVideoCall: false,
                    ),
                  ),
                );
              } catch (_) {}
            },
          ),
          IconButton(
            icon: const Icon(Icons.videocam_outlined),
            tooltip: 'Video Call',
            color: Color(0xFFFFFFFF).withValues(alpha: 0.85),
            onPressed: () async {
              try {
                final callId = await backend.startCall(
                  receiverId: chat.otherUser.id,
                  isVideo: true,
                );
                final user = backend.currentUser();
                if (!context.mounted) return;
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CallScreen(
                      callID: callId,
                      userID: user?.uid ?? 'unknown',
                      userName: user?.displayName ?? user?.email ?? 'User',
                      isVideoCall: true,
                    ),
                  ),
                );
              } catch (_) {}
            },
          ),
          IconButton(
            icon: const Icon(Icons.more_vert),
            onPressed: () {},
            color: Color(0xFFFFFFFF).withValues(alpha: 0.85),
            tooltip: 'More',
          ),
        ],
      ),
    );
  }
}

class _GlowingMenuIcon extends StatefulWidget {
  final VoidCallback onTap;
  const _GlowingMenuIcon({required this.onTap});

  @override
  State<_GlowingMenuIcon> createState() => _GlowingMenuIconState();
}

class _GlowingMenuIconState extends State<_GlowingMenuIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(
      begin: 8.0,
      end: 20.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _glowAnimation,
        builder: (context, child) {
          return Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF38BDF8), width: 2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF38BDF8).withValues(alpha: 0.8),
                  blurRadius: _glowAnimation.value,
                  spreadRadius: 2,
                ),
              ],
              image: const DecorationImage(
                image: AssetImage('assets/images/logo.jpg'),
                fit: BoxFit.cover,
              ),
            ),
          );
        },
      ),
    );
  }
}
