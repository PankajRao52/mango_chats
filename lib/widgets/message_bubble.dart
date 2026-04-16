import 'package:flutter/material.dart';
import '../models/models.dart';
import 'package:intl/intl.dart';

import 'avatar_widget.dart';

class MessageBubble extends StatelessWidget {
  final ChatMessage message;

  const MessageBubble({super.key, required this.message});

  String _formatTime(DateTime dateTime) {
    return DateFormat('HH:mm').format(dateTime);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxBubbleWidth = (constraints.maxWidth * 0.75).clamp(
          120.0,
          400.0,
        );
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: message.isCurrentUser
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!message.isCurrentUser) ...[
                AvatarWidget(avatar: message.userAvatar, radius: 16),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Column(
                  crossAxisAlignment: message.isCurrentUser
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      constraints: BoxConstraints(maxWidth: maxBubbleWidth),
                      decoration: BoxDecoration(
                        color: message.isCurrentUser
                            ? const Color(0xFF2563EB)
                            : const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (message.imageUrl != null) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                message.imageUrl!,
                                width: maxBubbleWidth - 32,
                                fit: BoxFit.cover,
                              ),
                            ),
                            if (message.message.isNotEmpty)
                              const SizedBox(height: 8),
                          ],
                          if (message.message.isNotEmpty)
                            Text(
                              message.message,
                              style: const TextStyle(
                                color: Color(0xFFFFFFFF),
                                fontSize: 14,
                              ),
                              softWrap: true,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: message.isCurrentUser
                          ? MainAxisAlignment.end
                          : MainAxisAlignment.start,
                      children: [
                        Text(
                          _formatTime(message.timestamp),
                          style: TextStyle(
                            color: const Color(0xFF94A3B8),
                            fontSize: 11,
                          ),
                        ),
                        if (message.isCurrentUser) ...[
                          const SizedBox(width: 4),
                          Icon(
                            message.isRead
                                ? Icons.done_all
                                : (message.isDelivered
                                      ? Icons.done_all
                                      : Icons.done),
                            size: 14,
                            color: message.isRead
                                ? const Color(0xFF2563EB)
                                : const Color(0xFF94A3B8),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (message.isCurrentUser) const SizedBox(width: 8),
            ],
          ),
        );
      },
    );
  }
}
