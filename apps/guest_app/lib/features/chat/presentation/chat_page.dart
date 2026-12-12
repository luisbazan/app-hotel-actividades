import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../injection.dart';
import '../../../l10n/app_localizations.dart';

/// Chat huésped ↔ guía/lodge (RF-H14). Envíos pasan por el puerto
/// MessagingRepository — encola offline y sincroniza luego.
class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.thread});

  /// 'guide' | 'lodge'
  final String thread;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _input = TextEditingController();
  bool _sending = false;

  MessageThread get _thread =>
      widget.thread == 'lodge' ? MessageThread.lodge : MessageThread.guide;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final stayId =
        getIt<GuestSessionHolder>().session?.stayId ?? '';
    final result = await getIt<SendMessageQueued>()(Message(
      id: '${stayId}_${DateTime.now().millisecondsSinceEpoch}',
      stayId: stayId,
      thread: _thread,
      senderRole: SenderRole.guest,
      senderId: stayId,
      text: text,
      createdAt: DateTime.now(),
    ));
    if (!mounted) return;
    if (result.isErr) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.failureOrNull?.message ?? "Error")),
      );
    } else {
      _input.clear();
    }
    setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final stayId =
        getIt<GuestSessionHolder>().session?.stayId ?? '';
    final fmt = DateFormat.Hm();
    final title = _thread == MessageThread.lodge
        ? l10n.chatWithLodge
        : l10n.chatWithGuide;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<Result<List<Message>>>(
              stream: getIt<MessagingRepository>()
                  .watchThread(stayId, _thread),
              builder: (context, snapshot) {
                final messages =
                    snapshot.data?.valueOrNull ?? <Message>[];
                if (!snapshot.hasData &&
                    snapshot.connectionState ==
                        ConnectionState.waiting) {
                  // Skeleton de burbujas mientras carga el historial.
                  return ListView(
                    padding: const EdgeInsets.all(VvSpacing.md),
                    children: const [
                      Align(
                          alignment: Alignment.centerLeft,
                          child: VvSkeleton(
                              width: 180, height: 40,
                              radius: VvRadii.card)),
                      SizedBox(height: VvSpacing.sm),
                      Align(
                          alignment: Alignment.centerRight,
                          child: VvSkeleton(
                              width: 140, height: 40,
                              radius: VvRadii.card)),
                      SizedBox(height: VvSpacing.sm),
                      Align(
                          alignment: Alignment.centerLeft,
                          child: VvSkeleton(
                              width: 200, height: 40,
                              radius: VvRadii.card)),
                    ],
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(VvSpacing.md),
                  itemCount: messages.length,
                  itemBuilder: (context, i) =>
                      _Bubble(message: messages[i], fmt: fmt),
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(VvSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: l10n.typeMessage,
                        filled: true,
                        fillColor: VvColors.surface,
                        border: OutlineInputBorder(
                          borderRadius:
                              BorderRadius.circular(VvRadii.chip),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding:
                            const EdgeInsets.symmetric(
                                horizontal: VvSpacing.md),
                      ),
                    ),
                  ),
                  const SizedBox(width: VvSpacing.sm),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.fmt});

  final Message message;
  final DateFormat fmt;

  @override
  Widget build(BuildContext context) {
    final mine = message.senderRole == SenderRole.guest;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: VvSpacing.sm),
        padding: const EdgeInsets.symmetric(
            horizontal: VvSpacing.md, vertical: VvSpacing.sm),
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: mine ? VvColors.primary : VvColors.surface,
          borderRadius: BorderRadius.circular(VvRadii.card),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              message.text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: mine ? VvColors.onPrimary : VvColors.text),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  fmt.format(message.createdAt),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: mine
                          ? VvColors.onPrimary.withValues(alpha: 0.7)
                          : VvColors.textMuted,
                      fontSize: 10),
                ),
                if (message.queuedOffline) ...[
                  const SizedBox(width: 4),
                  Icon(Icons.cloud_off_outlined,
                      size: 10,
                      color: mine
                          ? VvColors.onPrimary.withValues(alpha: 0.7)
                          : VvColors.textMuted),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
