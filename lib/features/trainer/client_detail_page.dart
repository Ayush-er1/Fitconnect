import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/core.dart';
import '../../data/data.dart';
import 'plan_editor_page.dart';

/// A trainer's view of one subscribed client.
class ClientDetailPage extends ConsumerWidget {
  const ClientDetailPage({super.key, required this.clientId});
  final String clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trainerUid = ref.watch(uidProvider) ?? '';
    final async = ref.watch(userProvider(clientId));
    final logs = ref.watch(logsProvider(clientId)).valueOrNull ?? const <DailyLog>[];
    final weights = ref.watch(weightsProvider(clientId)).valueOrNull ?? const <WeightEntry>[];
    final clientPlans = (ref.watch(trainerPlansProvider).valueOrNull ?? const <PlanModel>[])
        .where((p) => p.clientId == clientId)
        .toList();

    return Scaffold(
      appBar: AppBar(),
      body: async.ui((u) {
        if (u == null) {
          return const EmptyState(icon: Icons.person_off_rounded, title: 'Client not found');
        }
        final t = clientPlans.isEmpty ? Nutrition.targets(u) : Nutrition.forPlan(clientPlans.first, u);
        final key = dateKey();
        final today = logs.firstWhere((l) => l.key == key, orElse: () => DailyLog.empty(key));
        final week = logs.take(7).toList();
        final logged = week.where((l) => l.calories > 0).toList();
        final avg = logged.isEmpty
            ? 0
            : (logged.map((l) => l.calories).reduce((a, b) => a + b) / logged.length).round();
        final workoutsDone = week.fold<int>(0, (a, l) => a + l.done.length);
        final startKg = weights.isEmpty ? u.weightKg : weights.first.kg;

        return PageBody(children: [
          Center(child: Avatar(u.name, size: 80)),
          const SizedBox(height: 10),
          Center(
              child: Text(u.name,
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700))),
          Center(child: Text(Goals.label(u.goal), style: const TextStyle(color: AppColors.muted))),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: StatTile('Weight', '${u.weightKg.toStringAsFixed(1)} kg')),
            const SizedBox(width: 12),
            Expanded(
              child: StatTile(
                'Since start',
                '${(u.weightKg - startKg) >= 0 ? '+' : ''}${(u.weightKg - startKg).toStringAsFixed(1)} kg',
                color: AppColors.info,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: StatTile('BMI', Nutrition.bmi(u.weightKg, u.heightCm).toStringAsFixed(1))),
          ]),
          SectionTitle('Last 7 days'),
          AppCard(
            child: Column(children: [
              _row('Days logged', '${logged.length} / 7'),
              _row('Avg calories', avg == 0 ? '-' : '$avg kcal'),
              _row('Target', '${t.calories} kcal'),
              _row('Workouts completed', '$workoutsDone'),
            ]),
          ),
          SectionTitle("Today's intake"),
          AppCard(
            child: Column(children: [
              for (final m in Meals.keys)
                _row(Meals.labels[m]!,
                    today.mealCalories(m) == 0 ? '-' : '${today.mealCalories(m)} kcal'),
              const Divider(height: 18),
              _row('Total', '${today.calories} / ${t.calories} kcal'),
              _row('Protein', '${today.protein} / ${t.protein} g'),
              _row('Carbs', '${today.carbs} / ${t.carbs} g'),
              _row('Fat', '${today.fat} / ${t.fat} g'),
              _row('Water', '${(today.water / 1000).toStringAsFixed(2)} / ${(t.waterMl / 1000).toStringAsFixed(1)} L'),
            ]),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'Create diet and workout plan',
            icon: Icons.add_task_rounded,
            onPressed: () => context.push('/plan-editor',
                extra: PlanEditorArgs(clientId: u.uid, clientName: u.name)),
          ),
          const SizedBox(height: 10),
          PrimaryButton(
            label: 'Message',
            icon: Icons.chat_bubble_rounded,
            outlined: true,
            onPressed: () => context.push('/chat/${SubscriptionModel.idFor(u.uid, trainerUid)}'),
          ),
        ]);
      }),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Text(k, style: const TextStyle(color: AppColors.muted)),
          const Spacer(),
          Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      );
}
