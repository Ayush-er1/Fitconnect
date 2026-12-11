import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/core.dart';
import '../../data/data.dart';

class TrainerDetailPage extends ConsumerWidget {
  const TrainerDetailPage({super.key, required this.trainerId});
  final String trainerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(trainerProvider(trainerId));
    final me = ref.watch(currentUserProvider).valueOrNull;
    final subs = ref.watch(clientSubsProvider).valueOrNull ?? const <SubscriptionModel>[];
    final sub = subs.where((s) => s.trainerId == trainerId && s.isActive).firstOrNull;
    final reviews = ref.watch(reviewsProvider(trainerId)).valueOrNull ?? const <ReviewModel>[];

    return Scaffold(
      appBar: AppBar(),
      body: async.ui((t) {
        if (t == null) {
          return const EmptyState(icon: Icons.person_off_rounded, title: 'Trainer not found');
        }
        return Column(children: [
          Expanded(
            child: PageBody(children: [
              Center(child: Avatar(t.name, size: 88)),
              const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Flexible(
                  child: Text(t.name,
                      style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 6),
                if (t.verified)
                  const Icon(Icons.verified_rounded, color: AppColors.lime, size: 22),
              ]),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(
                  child: StatTile('Rating',
                      t.ratingCount == 0 ? 'New' : t.rating.toStringAsFixed(1),
                      icon: Icons.star_rounded, color: AppColors.fat),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatTile('Experience', '${t.experienceYears} yrs',
                      icon: Icons.workspace_premium_rounded, color: AppColors.info),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatTile('Per month', money(t.priceNpr), icon: Icons.payments_rounded),
                ),
              ]),
              SectionTitle('About'),
              Text(t.bio.isEmpty ? 'This trainer has not added a bio yet.' : t.bio,
                  style: const TextStyle(color: AppColors.muted, height: 1.5, fontSize: 15)),
              const SizedBox(height: 14),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final s in t.specialties) Pill(s, color: AppColors.info),
              ]),
              SectionTitle('Reviews (${reviews.length})',
                  trailing: sub == null || me == null
                      ? null
                      : TextButton(
                          onPressed: () => _review(context, ref, me, t),
                          child: const Text('Rate'),
                        )),
              if (reviews.isEmpty)
                const Text('No reviews yet.', style: TextStyle(color: AppColors.muted))
              else
                for (final r in reviews.take(10))
                  AppCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text(r.clientName, style: const TextStyle(fontWeight: FontWeight.w700)),
                        const Spacer(),
                        for (var i = 0; i < 5; i++)
                          Icon(i < r.rating ? Icons.star_rounded : Icons.star_outline_rounded,
                              size: 16, color: AppColors.fat),
                      ]),
                      if (r.comment.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(r.comment, style: const TextStyle(color: AppColors.muted)),
                      ],
                    ]),
                  ),
              if (sub != null)
                TextButton(
                  onPressed: () async {
                    final ok = await confirm(context, 'Cancel subscription?',
                        'You will lose access to new plans from ${t.name}. No refund in this demo.',
                        ok: 'Cancel it', danger: true);
                    if (ok) {
                      try {
                        await ref.read(dbProvider).cancelSubscription(sub.id);
                      } catch (e) {
                        if (context.mounted) toast(context, friendlyError(e), error: true);
                      }
                    }
                  },
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                  child: const Text('Cancel subscription'),
                ),
            ]),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: sub != null
                  ? PrimaryButton(
                      label: 'Message ${t.name.split(' ').first}',
                      icon: Icons.chat_bubble_rounded,
                      onPressed: () => context.push('/chat/${sub.id}'),
                    )
                  : PrimaryButton(
                      label: 'Subscribe  -  ${money(t.priceNpr)} / month',
                      onPressed: () => context.push('/checkout/${t.uid}'),
                    ),
            ),
          ),
        ]);
      }),
    );
  }

  Future<void> _review(BuildContext context, WidgetRef ref, UserModel me, TrainerModel t) async {
    var rating = 5;
    final comment = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setS) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text('Rate ${t.name.split(' ').first}'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  onPressed: () => setS(() => rating = i),
                  icon: Icon(i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: AppColors.fat, size: 30),
                ),
            ]),
            TextField(
              controller: comment,
              maxLines: 3,
              maxLength: 300,
              decoration: const InputDecoration(hintText: 'Share your experience (optional)'),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                style: TextButton.styleFrom(foregroundColor: AppColors.muted),
                child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Submit')),
          ],
        ),
      ),
    );
    final text = comment.text.trim();
    comment.dispose();
    if (ok != true) return;
    try {
      await ref.read(dbProvider).submitReview(
            trainerId: t.uid,
            clientId: me.uid,
            clientName: me.name,
            rating: rating,
            comment: text,
          );
      if (context.mounted) toast(context, 'Thanks for your review!');
    } catch (e) {
      if (context.mounted) toast(context, friendlyError(e), error: true);
    }
  }
}
