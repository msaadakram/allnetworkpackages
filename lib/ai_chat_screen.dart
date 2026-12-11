import 'package:flutter/material.dart';

import 'ai_chat_api.dart';
import 'app_theme.dart';
import 'premium_ui.dart';
import 'tool_widgets.dart';

/// AI assistant chat, proxied by the SIM database backend
/// (the AI provider key stays on the server, never in the app).
class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<AiChatMessage> _messages = [
    const AiChatMessage(
      role: 'assistant',
      content:
          'Assalam-o-Alaikum! I can help with Jazz, Zong, Telenor, Ufone '
          'and PTCL packages — offers, prices, validity and activation '
          'codes. What would you like to know?',
    ),
  ];

  bool _sending = false;

  static const _suggestions = [
    'Best monthly internet offer',
    'Jazz weekly bundle price',
    'How to check remaining balance?',
    'Zong call offers',
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || _sending) return;

    setState(() {
      _sending = true;
      _messages.add(AiChatMessage(role: 'user', content: text));
    });
    _controller.clear();
    _scrollToBottom();

    try {
      final history = _messages.length > 20
          ? _messages.sublist(_messages.length - 20)
          : List<AiChatMessage>.of(_messages);
      final reply = await AiChatApi.send(
        messages: history,
        appContext: const {'app': 'All Network Packages'},
      );
      if (!mounted) return;
      setState(() {
        _sending = false;
        _messages.add(
          AiChatMessage(role: 'assistant', content: reply.reply),
        );
      });
    } on AiChatException catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _messages.add(
          AiChatMessage(
            role: 'assistant',
            content: error.notConfigured
                ? 'AI chat is not configured yet. Please try again later.'
                : error.message,
          ),
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _messages.add(
          const AiChatMessage(
            role: 'assistant',
            content:
                'Sorry, the AI could not answer right now. '
                'Check your internet connection and try again.',
          ),
        );
      });
    }
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: 'AI Assistant',
      subtitle: 'Ask about any network package',
      child: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
              itemCount: _messages.length + (_sending ? 1 : 0),
              itemBuilder: (context, index) {
                if (index >= _messages.length) {
                  return const Padding(
                    padding: EdgeInsets.only(top: 12),
                    child: Center(child: PremiumLoadingIndicator(size: 36)),
                  );
                }
                final message = _messages[index];
                final isUser = message.role == 'user';
                return Align(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 520),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: isUser
                          ? AppColors.primary
                          : AppColors.surfaceBright,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: SelectableText(
                      message.content,
                      style: TextStyle(
                        color: isUser ? Colors.white : AppColors.textPrimary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              itemCount: _suggestions.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final suggestion = _suggestions[index];
                return ActionChip(
                  label: Text(suggestion),
                  onPressed: _sending ? null : () => _send(suggestion),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
            child: Row(
              children: [
                Expanded(
                  child: PremiumTextField(
                    controller: _controller,
                    hintText: 'Ask about a package…',
                    prefixIcon: Icons.smart_toy_rounded,
                    textInputAction: TextInputAction.send,
                    onSubmitted: _send,
                  ),
                ),
                const SizedBox(width: 10),
                PremiumIconButton(
                  icon: Icons.send_rounded,
                  tooltip: 'Send',
                  onPressed: _sending
                      ? null
                      : () => _send(_controller.text),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
