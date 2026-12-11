import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/core.dart';
import '../../data/data.dart';
import '../chat/chat_pages.dart';
import '../common/plan_detail_page.dart';
import 'plan_editor_page.dart';

class TrainerShell extends StatefulWidget {
  const TrainerShell({super.key});
  @override
  State<TrainerShell> createState() => _TrainerShellState();
}

class _TrainerShellState extends State<TrainerShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: LazyIndexedStack(index: _i, children: const [
          TrainerDashboard(),
          TrainerClientsPage(),
          TrainerPlansPage(),
          ChatListPage(),
          TrainerProfilePage(),
        ]),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard_rounded),
              label: 'Overview'),
          NavigationDestination(
              icon: Icon(Icons.groups_outlined),
              selectedIcon: Icon(Icons.groups_rounded),
              label: 'Clients'),
          NavigationDestination(
              icon: Icon(Icons.assignment_outlined),
              selectedIcon: Icon(Icons.assignment_rounded),
              label: 'Plans'),
          NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline_rounded),
              selectedIcon: Icon(Icons.chat_bubble_rounded),
              label: 'Chat'),
          NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profile'),
        ],
      ),
    );
  }
}

// ============================================================== DASHBOARD
class TrainerDashboard extends ConsumerWidget {
  const TrainerDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    if (me == null) return const LoadingView();
    final trainer = ref.watch(trainerProvider(me.uid)).valueOrNull;
    final subs = (ref.watch(trainerSubsProvider).valueOrNull ?? const <SubscriptionModel>[])
        .where((s) => s.isActive)
        .toList();
    final plans = ref.watch(trainerPlansProvider).valueOrNull ?? const <PlanModel>[];
    int count(PlanStatus s) => plans.where((p) => p.status == s).length;
    final revenue = subs.fold<int>(0, (a, s) => a + s.priceNpr);

    return PageBody(children: [
      const SizedBox(height: 8),
      Row(children: [
        Avatar(me.name, size: 50),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('COACH DASHBOARD', style: AppText.eyebrow),
            const SizedBox(height: 3),
            Text('Hi, ${me.name.split(' ').first}',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h1),
          ]),
        ),
        if (trainer != null && trainer.verified)
          const Pill('Verified', icon: Icons.verified_rounded),
      ]),
      const SizedBox(height: 18),
      if (trainer != null && !trainer.verified)
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.warn.o(0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(children: [
            Icon(Icons.hourglass_top_rounded, color: AppColors.warn),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Your profile is awaiting admin verification. Complete your profile so '
                'clients can find you once approved.',
                style: TextStyle(color: AppColors.warn, height: 1.35),
              ),
            ),
          ]),
        ),
      Row(children: [
        Expanded(child: StatTile('Active clients', '${subs.length}', icon: Icons.groups_rounded)),
        const SizedBox(width: 12),
        Expanded(
          child: StatTile(
              'Rating',
              (trainer == null || trainer.ratingCount == 0)
                  ? 'New'
                  : trainer.rating.toStringAsFixed(1),
              icon: Icons.star_rounded,
              color: AppColors.fat),
        ),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: StatTile('Pending review', '${count(PlanStatus.pending)}',
              icon: Icons.hourglass_bottom_rounded, color: AppColors.warn),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StatTile('Monthly revenue', money(revenue),
              icon: Icons.payments_rounded, color: AppColors.info),
        ),
      ]),
      SectionTitle('Plans by status'),
      AppCard(
        child: SizedBox(
          height: 190,
          child: plans.isEmpty
              ? const EmptyState(icon: Icons.bar_chart_rounded, title: 'No plans yet')
              : _StatusChart(
                  values: [
                    count(PlanStatus.draft),
                    count(PlanStatus.pending),
                    count(PlanStatus.approved),
                    count(PlanStatus.rejected),
                  ],
                ),
        ),
      ),
    ]);
  }
}

class _StatusChart extends StatelessWidget {
  const _StatusChart({required this.values});
  final List<int> values;

  @override
  Widget build(BuildContext context) {
    const labels = ['Draft', 'Pending', 'Approved', 'Changes'];
    const colors = [AppColors.muted, AppColors.warn, AppColors.lime, AppColors.danger];
    final maxV = values.reduce((a, b) => a > b ? a : b);
    return BarChart(BarChartData(
      maxY: (maxV + 1).toDouble(),
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (v, m) => Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(labels[v.toInt()],
                  style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
            ),
          ),
        ),
      ),
      barGroups: [
        for (var i = 0; i < values.length; i++)
          BarChartGroupData(x: i, barRods: [
            BarChartRodData(
              toY: values[i].toDouble(),
              color: colors[i],
              width: 26,
              borderRadius: BorderRadius.circular(6),
            ),
          ], showingTooltipIndicators: values[i] > 0 ? [0] : []),
      ],
      barTouchData: BarTouchData(
        enabled: false,
        touchTooltipData: BarTouchTooltipData(
          getTooltipColor: (_) => Colors.transparent,
          tooltipPadding: EdgeInsets.zero,
          getTooltipItem: (group, gi, rod, ri) => BarTooltipItem(
            '${rod.toY.toInt()}',
            const TextStyle(color: AppColors.text, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    ));
  }
}

// ================================================================ CLIENTS
class TrainerClientsPage extends ConsumerWidget {
  const TrainerClientsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(trainerSubsProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
        child: PageTitle('Clients'),
      ),
      Expanded(
        child: async.ui((all) {
          final subs = all.where((s) => s.isActive).toList();
          if (subs.isEmpty) {
            return const EmptyState(
              icon: Icons.groups_outlined,
              title: 'No clients yet',
              message: 'Once your profile is verified, clients can subscribe to you.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            itemCount: subs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final s = subs[i];
              return AppCard(
                onTap: () => context.push('/client-detail/${s.clientId}'),
                child: Row(children: [
                  Avatar(s.clientName),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(s.clientName, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('Until ${shortDate(s.endsAt)}',
                          style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                    ]),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                ]),
              );
            },
          );
        }),
      ),
    ]);
  }
}

// ================================================================== PLANS
class TrainerPlansPage extends ConsumerWidget {
  const TrainerPlansPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(trainerPlansProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
        child: Row(children: [
          const Expanded(
            child: PageTitle('Plans'),
          ),
          FilledButton.icon(
            onPressed: () => _newPlan(context, ref),
            icon: const Icon(Icons.add_rounded),
            label: const Text('New'),
          ),
        ]),
      ),
      Expanded(
        child: async.ui((plans) {
          if (plans.isEmpty) {
            return const EmptyState(
              icon: Icons.assignment_outlined,
              title: 'No plans yet',
              message: 'Create a diet and workout plan for one of your clients and submit it for review.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            itemCount: plans.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) {
              final p = plans[i];
              return AppCard(
                onTap: () => context.push('/plan/${p.id}'),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(p.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text('For ${p.clientName}  |  ${p.calories} kcal',
                          style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                    ]),
                  ),
                  Pill(statusLabel(p.status), color: statusColor(p.status)),
                ]),
              );
            },
          );
        }),
      ),
    ]);
  }

  Future<void> _newPlan(BuildContext context, WidgetRef ref) async {
    final subs = (ref.read(trainerSubsProvider).valueOrNull ?? const <SubscriptionModel>[])
        .where((s) => s.isActive)
        .toList();
    if (subs.isEmpty) {
      toast(context, 'You need an active client before creating a plan.');
      return;
    }
    final chosen = await showModalBottomSheet<SubscriptionModel>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text('Choose a client',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          for (final s in subs)
            ListTile(
              leading: Avatar(s.clientName, size: 40),
              title: Text(s.clientName),
              onTap: () => Navigator.pop(c, s),
            ),
          const SizedBox(height: 12),
        ]),
      ),
    );
    if (chosen != null && context.mounted) {
      context.push('/plan-editor',
          extra: PlanEditorArgs(clientId: chosen.clientId, clientName: chosen.clientName));
    }
  }
}

// ================================================================ PROFILE
class TrainerProfilePage extends ConsumerWidget {
  const TrainerProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    final t = me == null ? null : ref.watch(trainerProvider(me.uid)).valueOrNull;
    if (me == null || t == null) return const LoadingView();
    final clients = (ref.watch(trainerSubsProvider).valueOrNull ?? const <SubscriptionModel>[])
        .where((s) => s.isActive)
        .length;

    return PageBody(children: [
      const SizedBox(height: 8),
      const PageTitle('Profile'),
      const SizedBox(height: 16),
      AppCard(
        padding: const EdgeInsets.all(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.lime.o(0.06), AppColors.card],
        ),
        borderColor: AppColors.lime.o(0.16),
        child: Row(children: [
          Avatar(me.name, size: 72),
          const SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(me.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h2),
              const SizedBox(height: 2),
              Text(me.email, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 6, children: [
                t.verified
                    ? const Pill('Verified coach', icon: Icons.verified_rounded)
                    : const Pill('Pending verification', color: AppColors.warn),
                Pill('$clients active client${clients == 1 ? '' : 's'}', color: AppColors.info),
              ]),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: StatTile(
              'Rating', t.ratingCount == 0 ? 'New' : t.rating.toStringAsFixed(1),
              icon: Icons.star_rounded, color: AppColors.fat),
        ),
        const SizedBox(width: 12),
        Expanded(child: StatTile('Experience', '${t.experienceYears} yrs')),
        const SizedBox(width: 12),
        Expanded(child: StatTile('Per month', money(t.priceNpr), color: AppColors.info)),
      ]),
      SectionTitle('About'),
      AppCard(
        child: Text(
          t.bio.trim().isEmpty ? 'Add a short bio so clients know how you coach.' : t.bio,
          style: AppText.body.copyWith(
              height: 1.5, color: t.bio.trim().isEmpty ? AppColors.muted : AppColors.text),
        ),
      ),
      SectionTitle('Specialties'),
      if (t.specialties.isEmpty)
        Text('No specialties yet.', style: AppText.caption)
      else
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in t.specialties) Pill(s),
        ]),
      SectionTitle('Account'),
      MenuTile(Icons.edit_rounded, 'Edit public profile', 'Bio, price, experience, specialties',
          () => context.push('/trainer-edit')),
      MenuTile(Icons.settings_rounded, 'Settings', 'Account and app options',
          () => context.push('/settings')),
      MenuTile(Icons.privacy_tip_rounded, 'Privacy Policy', 'How your data is used',
          () => context.push('/privacy')),
      MenuTile(Icons.description_rounded, 'Terms of Service', 'The rules of using the app',
          () => context.push('/terms')),
      MenuTile(Icons.logout_rounded, 'Sign out', 'You can sign back in any time', () async {
        final ok = await confirm(context, 'Sign out?', 'You can sign back in at any time.',
            ok: 'Sign out');
        if (ok) await ref.read(authServiceProvider).signOut();
      }, color: AppColors.danger),
    ]);
  }
}

class TrainerEditProfilePage extends ConsumerStatefulWidget {
  const TrainerEditProfilePage({super.key});
  @override
  ConsumerState<TrainerEditProfilePage> createState() => _TrainerEditProfilePageState();
}

class _TrainerEditProfilePageState extends ConsumerState<TrainerEditProfilePage> {
  final _form = GlobalKey<FormState>();
  final _bio = TextEditingController();
  final _exp = TextEditingController();
  final _price = TextEditingController();
  final Set<String> _spec = {};
  bool _loaded = false, _saving = false;

  @override
  void dispose() {
    _bio.dispose();
    _exp.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save(String uid) async {
    if (_saving) return;
    if (!_form.currentState!.validate()) return;
    if (_spec.isEmpty) {
      toast(context, 'Pick at least one specialty.', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(dbProvider).updateTrainer(uid, {
        'bio': _bio.text.trim(),
        'experienceYears': int.parse(_exp.text.trim()),
        'priceNpr': int.parse(_price.text.trim()),
        'specialties': _spec.toList(),
      });
      if (!mounted) return;
      toast(context, 'Profile saved');
      context.pop();
    } catch (e) {
      if (mounted) {
        toast(context, friendlyError(e), error: true);
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    final t = me == null ? null : ref.watch(trainerProvider(me.uid)).valueOrNull;
    if (me == null || t == null) return const Scaffold(body: LoadingView());
    if (!_loaded) {
      _loaded = true;
      _bio.text = t.bio;
      _exp.text = '${t.experienceYears}';
      _price.text = '${t.priceNpr}';
      _spec.addAll(t.specialties);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 28), children: [
            const PageTitle('Public profile',
                subtitle: 'This is what clients see when they browse trainers.'),
            const SizedBox(height: 20),
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('About you', style: AppText.h3),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _bio,
                  maxLines: 4,
                  maxLength: 400,
                  decoration: const InputDecoration(labelText: 'Bio', alignLabelWithHint: true),
                  validator: (v) => vRequired(v, 'Bio'),
                ),
              ]),
            ),
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Experience and pricing', style: AppText.h3),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: TextFormField(
                      controller: _exp,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Experience (yrs)'),
                      validator: vNum('Experience', 0, 60),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Price / month (Rs)'),
                      validator: vNum('Price', 500, 100000),
                    ),
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Specialties', style: AppText.h3),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final s in kSpecialties)
                    FilterChip(
                      label: Text(s),
                      selected: _spec.contains(s),
                      onSelected: (v) => setState(() => v ? _spec.add(s) : _spec.remove(s)),
                    ),
                ]),
              ]),
            ),
            const SizedBox(height: 22),
            PrimaryButton(
              label: 'Save profile',
              icon: Icons.check_rounded,
              loading: _saving,
              onPressed: () => _save(me.uid),
            ),
          ]),
        ),
      ),
    );
  }
}
