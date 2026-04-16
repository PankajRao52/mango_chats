import 'package:flutter/material.dart';

import 'avatar_widget.dart';

enum UserProfileMenuAction {
  chats,
  groups,
  calls,
  profile,
  admin,
  settings,
  logout,
}

class UserProfileMenu extends StatelessWidget {
  final String userName;
  final String userAvatar;
  final bool isOnline;
  final void Function(UserProfileMenuAction) onAction;

  const UserProfileMenu({
    super.key,
    required this.userName,
    required this.userAvatar,
    required this.isOnline,
    required this.onAction,
  });

  static Future<void> show(
    BuildContext context, {
    required String userName,
    required String userAvatar,
    required bool isOnline,
    required void Function(UserProfileMenuAction) onAction,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => UserProfileMenu(
        userName: userName,
        userAvatar: userAvatar,
        isOnline: isOnline,
        onAction: onAction,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF2563EB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Color(0xFFFFFFFF).withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Stack(
                  children: [
                    AvatarWidget(avatar: userAvatar, radius: 28),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isOnline ? Colors.green : Color(0xFF94A3B8),
                          border: Border.all(
                            color: const Color(0xFF2563EB),
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFFFFFF),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isOnline ? 'Online' : 'Offline',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Color(0xFFFFFFFF).withValues(alpha: 0.1)),
          _MenuTile(
            icon: Icons.chat_bubble_outline,
            label: 'Chats',
            onTap: () {
              Navigator.pop(context);
              onAction(UserProfileMenuAction.chats);
            },
          ),
          _MenuTile(
            icon: Icons.group_outlined,
            label: 'Groups',
            onTap: () {
              Navigator.pop(context);
              onAction(UserProfileMenuAction.groups);
            },
          ),
          _MenuTile(
            icon: Icons.call_outlined,
            label: 'Calls',
            onTap: () {
              Navigator.pop(context);
              onAction(UserProfileMenuAction.calls);
            },
          ),
          Divider(height: 1, color: Color(0xFFFFFFFF).withValues(alpha: 0.1)),
          _MenuTile(
            icon: Icons.person_outline,
            label: 'Profile',
            onTap: () {
              Navigator.pop(context);
              onAction(UserProfileMenuAction.profile);
            },
          ),
          _MenuTile(
            icon: Icons.admin_panel_settings_outlined,
            label: 'Admin Portal',
            onTap: () {
              Navigator.pop(context);
              onAction(UserProfileMenuAction.admin);
            },
          ),
          _MenuTile(
            icon: Icons.settings_outlined,
            label: 'Settings',
            onTap: () {
              Navigator.pop(context);
              onAction(UserProfileMenuAction.settings);
            },
          ),
          Divider(height: 1, color: Color(0xFFFFFFFF).withValues(alpha: 0.1)),
          _MenuTile(
            icon: Icons.logout,
            label: 'Log out',
            iconColor: Colors.redAccent,
            labelColor: Colors.redAccent,
            onTap: () {
              Navigator.pop(context);
              onAction(UserProfileMenuAction.logout);
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? labelColor;

  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
    this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    const defaultColor = Color(0xFF94A3B8);
    return ListTile(
      leading: Icon(icon, color: iconColor ?? defaultColor, size: 22),
      title: Text(
        label,
        style: TextStyle(
          color: labelColor ?? Color(0xFFFFFFFF),
          fontSize: 15,
          fontWeight: labelColor != null ? FontWeight.w600 : FontWeight.w500,
        ),
      ),
      onTap: onTap,
    );
  }
}
