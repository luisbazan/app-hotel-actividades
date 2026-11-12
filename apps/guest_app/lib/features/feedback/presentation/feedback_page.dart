import 'package:core/core.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../injection.dart';
import '../../../l10n/app_localizations.dart';

/// Feedback 1-tap post-actividad (RF-H18, P3).
class FeedbackPage extends StatefulWidget {
  const FeedbackPage({super.key, required this.scheduledActivityId});

  final String scheduledActivityId;

  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  int? _rating;
  bool _sending = false;
  bool _sent = false;
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating == null || _sending) return;
    setState(() => _sending = true);
    final stayId =
        getIt<GuestSessionHolder>().session?.stayId ?? '';
    final result = await getIt<SubmitFeedback>()(
      stayId: stayId,
      scheduledActivityId: widget.scheduledActivityId,
      rating: FeedbackRating.values[_rating!],
      comment: _comment.text.trim(),
    );
    if (!mounted) return;
    if (result.isErr) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.failureOrNull?.message ?? "Error")),
      );
      setState(() => _sending = false);
      return;
    }
    setState(() {
      _sent = true;
      _sending = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(VvSpacing.lg),
          child: _sent
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.favorite,
                          color: VvColors.primary, size: 48),
                      const SizedBox(height: VvSpacing.md),
                      Text(l10n.feedbackSent,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme.titleLarge),
                      const SizedBox(height: VvSpacing.lg),
                      FilledButton(
                        onPressed: () => context.go('/today'),
                        child: Text(l10n.navToday),
                      ),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.rateExperience,
                        textAlign: TextAlign.center,
                        style: Theme.of(context)
                            .textTheme.displayMedium),
                    const SizedBox(height: VvSpacing.xl),
                    VvRatingRow(
                      labels: [
                        l10n.ratingPoor,
                        l10n.ratingNeutral,
                        l10n.ratingGood,
                        l10n.ratingExcellent,
                      ],
                      selected: _rating,
                      onSelected: (i) => setState(() => _rating = i),
                    ),
                    const SizedBox(height: VvSpacing.lg),
                    TextField(
                      controller: _comment,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: l10n.commentHint,
                        filled: true,
                        fillColor: VvColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                              VvRadii.field),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed:
                          _rating == null || _sending ? null : _submit,
                      child: _sending
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: VvColors.onPrimary),
                            )
                          : Text(l10n.send),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
