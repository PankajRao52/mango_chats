
import 'package:flutter/material.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';

class MessageInput extends StatefulWidget {
  final TextEditingController controller;
  final Function(String) onSend;
  final VoidCallback? onAttach;

  const MessageInput({
    super.key,
    required this.controller,
    required this.onSend,
    this.onAttach, 
  });

  @override
  State<MessageInput> createState() => _MessageInputState();
}

class _MessageInputState extends State<MessageInput> {
  bool _isEmpty = true;
  bool _showEmojiPicker = false;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_updateButtonState);
    _focusNode.addListener(() {
      if (_focusNode.hasFocus) {
        setState(() {
          _showEmojiPicker = false;
        });
      }
    });
  }

  void _updateButtonState() {
    setState(() {
      _isEmpty = widget.controller.text.isEmpty;
    });
  }

  void _handleSend() {
    final text = widget.controller.text.trim();
    if (text.isNotEmpty) {
      widget.onSend(text);
      setState(() {
        _showEmojiPicker = false;
      });
    }
  }

  void _toggleEmojiPicker() {
    setState(() {
      _showEmojiPicker = !_showEmojiPicker;
      if (_showEmojiPicker) {
        FocusScope.of(context).unfocus();
      } else {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB),
              border: Border(
                top: BorderSide(
                  color: Color(0xFFFFFFFF).withValues(alpha: 0.1),
                  width: 1,
                ),
              ),
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final showSecondaryActions = constraints.maxWidth >= 360;
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.add_circle_outline),
                      onPressed: widget.onAttach,
                      color: Color(0xFFFFFFFF).withValues(alpha: 0.7),
                    ),
                    if (showSecondaryActions)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          _showEmojiPicker
                              ? Icons.keyboard
                              : Icons.emoji_emotions_outlined,
                        ),
                        onPressed: _toggleEmojiPicker,
                        color: Color(0xFFFFFFFF).withValues(alpha: 0.7),
                      ),
                    Expanded(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: 44,
                          maxHeight: 120,
                        ),
                        child: TextField(
                          focusNode: _focusNode,
                          controller: widget.controller,
                          minLines: 1,
                          maxLines: 4,
                          keyboardType: TextInputType.multiline,
                          textInputAction: TextInputAction.newline,
                          decoration: InputDecoration(
                            hintText: 'Type a message…',
                            hintStyle: TextStyle(
                              color: Color(0xFFFFFFFF).withValues(alpha: 0.55),
                            ),
                            filled: true,
                            fillColor: Color(
                              0xFFFFFFFF,
                            ).withValues(alpha: 0.06),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: BorderSide(
                                color: Color(
                                  0xFFFFFFFF,
                                ).withValues(alpha: 0.12),
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: BorderSide(
                                color: Color(
                                  0xFFFFFFFF,
                                ).withValues(alpha: 0.12),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: BorderSide(
                                color: const Color(
                                  0xFF38BDF8,
                                ).withValues(alpha: 0.55),
                                width: 1.4,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                          style: const TextStyle(
                            color: Color(0xFFFFFFFF),
                            fontSize: 14.5,
                          ),
                          cursorColor: const Color(0xFF38BDF8),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    InkResponse(
                      onTap: _isEmpty ? null : _handleSend,
                      radius: 26,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _isEmpty
                              ? Color(0xFFFFFFFF).withValues(alpha: 0.12)
                              : const Color(0xFF2563EB),
                          shape: BoxShape.circle,
                          boxShadow: _isEmpty
                              ? const []
                              : [
                                  BoxShadow(
                                    color: const Color(
                                      0xFF38BDF8,
                                    ).withValues(alpha: 0.18),
                                    blurRadius: 14,
                                    spreadRadius: 0,
                                  ),
                                ],
                        ),
                        child: Icon(
                          Icons.send_rounded,
                          size: 20,
                          color: _isEmpty
                              ? Color(0xFFFFFFFF).withValues(alpha: 0.45)
                              : Color(0xFFFFFFFF),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          if (_showEmojiPicker)
            SizedBox(
              height: 250,
              child: EmojiPicker(
                textEditingController: widget.controller,
                config: Config(
                  height: 250,
                  checkPlatformCompatibility: true,
                  emojiViewConfig: EmojiViewConfig(
                    backgroundColor: const Color(0xFF0F172A),
                    buttonMode: ButtonMode.MATERIAL,
                  ),
                  categoryViewConfig: const CategoryViewConfig(
                    iconColorSelected: Color(0xFF2563EB),
                    indicatorColor: Color(0xFF2563EB),
                    backgroundColor: Color(0xFF1E293B),
                  ),
                  bottomActionBarConfig: const BottomActionBarConfig(
                    enabled: false,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    widget.controller.removeListener(_updateButtonState);
    super.dispose();
  }
}
