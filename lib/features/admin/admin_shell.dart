import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/core.dart';
import '../../data/data.dart';
import '../common/settings_page.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});
  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: LazyIndexedStack(index: _i, children: const [
          AdminOverview(),
          AdminApprovals(),
          AdminTrainers(),
          AccountTab(),
        ]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_rounded), label: 'Overview'),
          NavigationDestination(icon: Icon(Icons.rule_rounded), label: 'Approvals'),
          NavigationDestination(icon: Icon(Icons.verified_user_rounded), label: 'Trainers'),
          NavigationDestination(icon: Icon(Icons.person_rounded), label: 'Account'),
        ],
      ),
    );
  }
}

class AdminOverview extends ConsumerWidget {
  const AdminOverview({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = ref.watch(adminCountsProvider).valueOrNull;
    final pending = ref.watch(pendingPlansProvider).valueOrNull ?? const <PlanModel>[];
    final trainers = ref.watch(trainersProvider).valueOrNull ?? const <TrainerModel>[];
    final unverified = trainers.where((t) => !t.verified).length;

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(adminCountsProvider),
      child: PageBody(children: [
        const SizedBox(height: 8),
        const PageTitle('Admin'),
        const Text('Keep FitConnect safe and trusted.',
            style: TextStyle(color: AppColors.muted)),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: StatTile('Plans to review', '${pending.length}',
                icon: Icons.rule_rounded, color: AppColors.warn),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StatTile('Trainers to verify', '$unverified',
                icon: Icons.verified_user_rounded, color: AppColors.info),
          ),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: StatTile('Total users', '${counts?['users'] ?? '-'}', icon: Icons.people_rounded),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: StatTile('Subscriptions', '${counts?['subscriptions'] ?? '-'}',
                icon: Icons.card_membership_rounded, color: AppColors.protein),
          ),
        ]),
        SectionTitle('Demo tools'),
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text(
              'Load five verified sample trainers for demos and Play Store screenshots.',
              style: TextStyle(color: AppColors.muted, height: 1.4),
            ),
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'Load demo trainers',
              icon: Icons.cloud_upload_rounded,
              outlined: true,
              onPressed: () async {
                try {
                  await ref.read(dbProvider).seedDemoTrainers();
                  if (context.mounted) toast(context, 'Demo trainers loaded');
                } catch (e) {
                  if (context.mounted) toast(context, friendlyError(e), error: true);
                }
              },
            ),
          ]),
        ),
        const SizedBox(height: 8),
        const Text('Pull down to refresh counts.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted, fontSize: 12)),
      ]),
    );
  }
}

class AdminApprovals extends ConsumerWidget {
  const AdminApprovals({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(pendingPlansProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: PageTitle('Approval queue'),
      ),
      Expanded(
        child: async.ui((plans) {
          if (plans.isEmpty) {
            return const EmptyState(
              icon: Icons.task_alt_rounded,
              title: 'All caught up',
              message: 'No plans are waiting for review.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            itemCount: plans.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final p = plans[i];
              final lowCal = p.calories < 1500;
              return AppCard(
                onTap: () => context.push('/plan/${p.id}'),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text(p.title,
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                  ]),
                  const SizedBox(height: 4),
                  Text('${p.trainerName}  ->  ${p.clientName}',
                      style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    Pill('${p.calories} kcal',
                        color: lowCal ? AppColors.danger : AppColors.lime,
                        icon: lowCal ? Icons.warning_amber_rounded : null),
                    Pill(Goals.label(p.goal), color: AppColors.info),
                    Pill('${p.workouts.length} exercises', color: AppColors.muted),
                  ]),
                ]),
              );
            },
          );
        }),
      ),
    ]);
  }
}

class AdminTrainers extends ConsumerWidget {
  const AdminTrainers({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(trainersProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: PageTitle('Trainer verification'),
      ),
      Expanded(
        child: async.ui((list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.person_search_rounded,
              title: 'No trainers yet',
              message: 'Trainers appear here after they sign up.',
            );
          }
          final sorted = [...list]..sort((a, b) {
              if (a.verified != b.verified) return a.verified ? 1 : -1;
              return a.name.compareTo(b.name);
            });
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            itemCount: sorted.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final t = sorted[i];
              return AppCard(
                onTap: () => context.push('/trainer-profile/${t.uid}'),
                child: Row(children: [
                  Avatar(t.name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(t.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(
                        t.specialties.isEmpty
                            ? 'Profile incomplete'
                            : t.specialties.take(2).join(', '),
                        style: const TextStyle(color: AppColors.muted, fontSize: 12.5),
                      ),
                    ]),
                  ),
                  Switch(
                    value: t.verified,
                    activeColor: AppColors.lime,
                    onChanged: (v) async {
                      try {
                        await ref.read(dbProvider).setVerified(t.uid, v);
                      } catch (e) {
                        if (context.mounted) toast(context, friendlyError(e), error: true);
                      }
                    },
                  ),
                ]),
              );
            },
          );
        }),
      ),
    ]);
  }
}
