import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/core.dart';
import '../../data/data.dart';

/// Shared by clients and trainers (tab content, no Scaffold).
class ChatListPage extends ConsumerWidget {
  const ChatListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(uidProvider);
    final async = ref.watch(chatsProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: PageTitle('Messages'),
      ),
      Expanded(
        child: async.ui((chats) {
          if (chats.isEmpty) {
            return const EmptyState(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'No conversations yet',
              message: 'Chats start automatically when a client subscribes to a trainer.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            itemCount: chats.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final c = chats[i];
              final name = c.otherName(uid ?? '');
              return AppCard(
                onTap: () => context.push('/chat/${c.id}'),
                child: Row(children: [
                  Avatar(name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name, style: AppText.h3.copyWith(fontSize: 14.5)),
                      const SizedBox(height: 2),
                      Text(c.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                    ]),
                  ),
                  Text(DateFormat('d MMM').format(c.lastAt),
                      style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                ]),
              );
            },
          );
        }),
      ),
    ]);
  }
}

class ChatPage extends ConsumerStatefulWidget {
  const ChatPage({super.key, required this.chatId});
  final String chatId;
  @override
  ConsumerState<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends ConsumerState<ChatPage> {
  final _ctrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send(String uid) async {
    final text = _ctrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _ctrl.clear();
    try {
      await ref.read(dbProvider).sendMessage(widget.chatId, uid, text);
    } catch (e) {
      if (mounted) {
        _ctrl.text = text;
        toast(context, friendlyError(e), error: true);
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(uidProvider) ?? '';
    final chat = ref.watch(chatProvider(widget.chatId)).valueOrNull;
    final msgs = ref.watch(messagesProvider(widget.chatId));
    final title = chat?.otherName(uid) ?? 'Chat';

    return Scaffold(
      appBar: AppBar(
        title: Row(children: [
          Avatar(title, size: 34),
          const SizedBox(width: 10),
          Flexible(child: Text(title, overflow: TextOverflow.ellipsis)),
        ]),
      ),
      body: Column(children: [
        Expanded(
          child: msgs.ui((list) {
            if (list.isEmpty) {
              return const EmptyState(
                icon: Icons.waving_hand_rounded,
                title: 'Say hello',
                message: 'Ask about your plan, your schedule or your goals.',
              );
            }
            return ListView.builder(
              reverse: true,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              itemCount: list.length,
              itemBuilder: (_, i) => _Bubble(msg: list[i], mine: list[i].senderId == uid),
            );
          }),
        ),
        DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  minLines: 1,
                  maxLines: 4,
                  maxLength: 1000,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(hintText: 'Message', counterText: ''),
                  onSubmitted: (_) => _send(uid),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sending ? null : () => _send(uid),
                style: IconButton.styleFrom(
                    backgroundColor: AppColors.lime, foregroundColor: AppColors.bg),
                icon: const Icon(Icons.send_rounded),
              ),
            ]),
          ),
        ),
        ),
      ]),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.msg, required this.mine});
  final MessageModel msg;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        decoration: BoxDecoration(
          color: mine ? null : AppColors.cardHi,
          gradient: mine
              ? const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.lime, Color(0xFFABD600)],
                )
              : null,
          border: mine ? null : Border.all(color: AppColors.border),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(msg.text,
              style: TextStyle(color: mine ? AppColors.bg : AppColors.text, height: 1.3)),
          const SizedBox(height: 3),
          Text(DateFormat('h:mm a').format(msg.createdAt),
              style: TextStyle(
                  fontSize: 10.5, color: mine ? AppColors.bg.o(0.6) : AppColors.muted)),
        ]),
      ),
    );
  }
}
