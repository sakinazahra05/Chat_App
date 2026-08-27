import 'dart:async';

import 'package:flutter/material.dart';

class ChatInputField extends StatefulWidget {
  final void Function(String text) onSend;
  final void Function(bool isTyping) onTypingChanged;

  const ChatInputField({
    super.key,
    required this.onSend,
    required this.onTypingChanged,
  });

  @override
  State<ChatInputField> createState() => _ChatInputFieldState();
}

class _ChatInputFieldState extends State<ChatInputField> {
  final TextEditingController _controller =
  TextEditingController();

  Timer? _typingTimer;
  bool _isTyping = false;

  void _handleChange(String value) {
    if (!_isTyping) {
      _isTyping = true;
      widget.onTypingChanged(true);
    }

    _typingTimer?.cancel();

    _typingTimer = Timer(
      const Duration(seconds: 2),
          () {
        if (!mounted) return;

        _isTyping = false;
        widget.onTypingChanged(false);
      },
    );
  }

  void _send() {
    final text = _controller.text.trim();

    if (text.isEmpty) return;

    widget.onSend(text);

    _controller.clear();

    _typingTimer?.cancel();
    _isTyping = false;
    widget.onTypingChanged(false);
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 8,
      ),
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 5,
                onChanged: _handleChange,
                decoration: const InputDecoration(
                  hintText: 'Message',
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 22,
              backgroundColor: Color(0xFF075E54),
              child: IconButton(
                icon: const Icon(
                  Icons.send,
                  color: Colors.white,
                  size: 20,
                ),
                onPressed: _send,
              ),
            ),
          ],
        ),
      ),
    );
  }
}