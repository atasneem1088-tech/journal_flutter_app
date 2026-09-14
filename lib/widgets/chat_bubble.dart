import 'package:flutter/material.dart';

import '../models/message_model.dart';

class ChatBubble extends StatelessWidget {
  final MessageModel message;
  final bool isMe;

  const ChatBubble({
    super.key,
    required this.message,
    required this.isMe,
  });

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour > 12
        ? dateTime.hour - 12
        : dateTime.hour == 0
            ? 12
            : dateTime.hour;

    final minute = dateTime.minute.toString().padLeft(2, '0');

    final period = dateTime.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    final Color bubbleColor = isMe
        ? (isDark
            ? const Color(0xFF66534A)
            : const Color(0xFFE8DED3))
        : (isDark
            ? const Color(0xFF302A27)
            : Colors.white);

    final Color textColor = isDark
        ? Colors.white
        : const Color(0xFF302A27);

    final Color timeColor = isDark
        ? Colors.white70
        : const Color(0xFF817872);

    return Align(
      alignment:
          isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth:
              MediaQuery.of(context).size.width * 0.78,
        ),
        margin: EdgeInsets.only(
          left: isMe ? 55 : 12,
          right: isMe ? 12 : 55,
          top: 4,
          bottom: 4,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(
              isMe ? 18 : 4,
            ),
            bottomRight: Radius.circular(
              isMe ? 4 : 18,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Flexible(
              child: Text(
                message.text,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.35,
                  color: textColor,
                ),
              ),
            ),

            const SizedBox(width: 8),

            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatTime(message.createdAt),
                  style: TextStyle(
                    fontSize: 10,
                    color: timeColor,
                  ),
                ),

                if (isMe) ...[
                  const SizedBox(width: 3),

                  Icon(
                    message.isRead
                        ? Icons.done_all
                        : Icons.done,
                    size: 15,
                    color: message.isRead
                        ? const Color(0xFF6B8E8E)
                        : timeColor,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}