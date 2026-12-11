import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/core.dart';
import '../../data/data.dart';
import '../chat/chat_pages.dart';

class ClientShell extends StatefulWidget {
  const ClientShell({super.key});
  @override
  State<ClientShell> createState() => _ClientShellState();
}

class _ClientShellState extends State<ClientShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: LazyIndexedStack(index: _i, children: const [
          ClientHomePage(),
          TrainersPage(),
          ProgressPage(),
          ChatListPage(),
          ClientProfilePage(),
        ]),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _i,
          onDestinationSelected: (i) => setState(() => _i = i),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home'),
            NavigationDestination(
                icon: Icon(Icons.search_rounded),
                selectedIcon: Icon(Icons.manage_search_rounded),
                label: 'Trainers'),
            NavigationDestination(
                icon: Icon(Icons.show_chart_rounded),
                selectedIcon: Icon(Icons.insights_rounded),
                label: 'Progress'),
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
      ),
    );
  }
}

String _greeting() {
  final h = DateTime.now().hour;
  if (h < 12) return 'Good morning';
  if (h < 17) return 'Good afternoon';
  return 'Good evening';
}

final activePlanProvider = Provider<PlanModel?>((ref) {
  final subs = (ref.watch(clientSubsProvider).valueOrNull ?? const <SubscriptionModel>[])
      .where((s) => s.isActive);
  final ids = subs.map((s) => s.trainerId).toSet();
  final plans = (ref.watch(clientPlansProvider).valueOrNull ?? const <PlanModel>[])
      .where((p) => ids.contains(p.trainerId))
      .toList();
  return plans.isEmpty ? null : plans.first;
});

/// Daily targets: the trainer's plan when there is one, otherwise an estimate.
final targetsProvider = Provider<Targets?>((ref) {
  final me = ref.watch(currentUserProvider).valueOrNull;
  if (me == null) return null;
  final plan = ref.watch(activePlanProvider);
  return plan == null ? Nutrition.targets(me) : Nutrition.forPlan(plan, me);
});

const _mealIcons = {
  'breakfast': Icons.free_breakfast_rounded,
  'lunch': Icons.lunch_dining_rounded,
  'dinner': Icons.dinner_dining_rounded,
  'snack': Icons.bakery_dining_rounded,
};

void _openMealSheet(BuildContext context, String uid, {String? meal}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => _MealSheet(uid: uid, initialMeal: meal ?? Meals.byTime()),
  );
}

Future<void> _addWater(BuildContext context, WidgetRef ref, String uid, int ml) async {
  try {
    await ref.read(dbProvider).addWater(uid, dateKey(), ml);
  } catch (e) {
    if (context.mounted) toast(context, friendlyError(e), error: true);
  }
}

Future<void> _customWater(BuildContext context, WidgetRef ref, String uid) async {
  final ml = await showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    builder: (_) => const _WaterSheet(),
  );
  if (ml == null || !context.mounted) return;
  await _addWater(context, ref, uid, ml);
}

// =================================================================== HOME
class ClientHomePage extends ConsumerWidget {
  const ClientHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    if (me == null) return const LoadingView();

    final logs = ref.watch(logsProvider(me.uid)).valueOrNull ?? const <DailyLog>[];
    final key = dateKey();
    final today = logs.firstWhere((l) => l.key == key, orElse: () => DailyLog.empty(key));
    final t = ref.watch(targetsProvider) ?? Nutrition.targets(me);
    final subs = (ref.watch(clientSubsProvider).valueOrNull ?? const <SubscriptionModel>[])
        .where((s) => s.isActive)
        .toList();
    final plan = ref.watch(activePlanProvider);
    final doneCount =
        plan == null ? 0 : plan.workouts.where((w) => today.done.contains(w.name)).length;
    final remaining = t.calories - today.calories;
    final streak = currentStreak(logs);
    final db = ref.read(dbProvider);

    return PageBody(children: [
      const SizedBox(height: 8),
      Row(children: [
        Avatar(me.name, size: 50),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_greeting().toUpperCase(), style: AppText.eyebrow),
            const SizedBox(height: 3),
            Text(me.name.split(' ').first,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h1),
          ]),
        ),
        Pill('$streak day streak', color: AppColors.warn, icon: Icons.local_fire_department_rounded),
      ]),
      const SizedBox(height: 6),
      Text('${DateFormat('EEEE, d MMM').format(DateTime.now())}  |  ${Goals.label(me.goal)}',
          style: AppText.caption.copyWith(fontSize: 13)),
      const SizedBox(height: 18),
      AppCard(
        padding: const EdgeInsets.all(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.lime.o(0.06), AppColors.card],
        ),
        borderColor: AppColors.lime.o(0.16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
            plan == null
                ? 'ESTIMATED DAILY TARGETS'
                : 'DAILY TARGETS FROM ${plan.trainerName.toUpperCase()}',
            style: AppText.eyebrow,
          ),
          const SizedBox(height: 18),
          Row(children: [
            ProgressRing(
              value: today.calories / t.calories,
              color: AppColors.lime,
              size: 124,
              stroke: 11,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('${remaining.abs()}', style: AppText.number.copyWith(fontSize: 24)),
                const SizedBox(height: 2),
                Text(remaining < 0 ? 'kcal over' : 'kcal left', style: AppText.caption),
              ]),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(children: [
                _MacroMini('Protein', today.protein, t.protein, AppColors.protein),
                const SizedBox(height: 14),
                _MacroMini('Carbs', today.carbs, t.carbs, AppColors.carbs),
                const SizedBox(height: 14),
                _MacroMini('Fat', today.fat, t.fat, AppColors.fat),
              ]),
            ),
          ]),
          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 14),
          Row(children: [
            _MiniStat('${today.calories}', 'Eaten (kcal)'),
            _MiniStat('${t.calories}', 'Goal (kcal)'),
            _MiniStat('${(today.water / 1000).toStringAsFixed(1)} L', 'Water'),
          ]),
        ]),
      ),
      SectionTitle('This week'),
      _WeekStrip(logs: logs),
      SectionTitle("Today's meals",
          trailing: TextButton.icon(
            onPressed: () => _openMealSheet(context, me.uid),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add'),
          )),
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Column(children: [
          for (var i = 0; i < Meals.keys.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            _MealRow(
              meal: Meals.keys[i],
              eaten: today.mealCalories(Meals.keys[i]),
              suggested: (t.calories * Meals.shares[Meals.keys[i]]!).round(),
              onAdd: () => _openMealSheet(context, me.uid, meal: Meals.keys[i]),
            ),
          ],
        ]),
      ),
      SectionTitle('Water',
          trailing: TextButton.icon(
            onPressed: () => _customWater(context, ref, me.uid),
            icon: const Icon(Icons.edit_rounded, size: 16),
            label: const Text('Custom'),
          )),
      AppCard(
        child: Column(children: [
          Row(children: [
            const Icon(Icons.water_drop_rounded, color: AppColors.water),
            const SizedBox(width: 10),
            Text('${(today.water / 1000).toStringAsFixed(2)} L',
                style: AppText.number.copyWith(fontSize: 18)),
            Text('  of ${(t.waterMl / 1000).toStringAsFixed(1)} L', style: AppText.caption),
          ]),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (today.water / t.waterMl).clamp(0.0, 1.0).toDouble(),
              minHeight: 8,
              color: AppColors.water,
              backgroundColor: AppColors.border,
            ),
          ),
          const SizedBox(height: 14),
          Row(children: [
            for (final ml in const [250, 500, 1000]) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _addWater(context, ref, me.uid, ml),
                  child: Text(ml >= 1000 ? '+1 L' : '+$ml ml'),
                ),
              ),
              if (ml != 1000) const SizedBox(width: 10),
            ],
          ]),
        ]),
      ),
      SectionTitle("Today's workout"),
      if (plan == null)
        AppCard(
          child: Row(children: [
            const Icon(Icons.fitness_center_rounded, color: AppColors.muted),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                subs.isEmpty
                    ? 'Subscribe to a trainer to get an admin-approved plan.'
                    : 'Your trainer is preparing your plan. It appears here once approved.',
                style: const TextStyle(color: AppColors.muted, height: 1.35),
              ),
            ),
          ]),
        )
      else
        AppCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(plan.title,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              const Pill('Approved', color: AppColors.lime, icon: Icons.verified_rounded),
            ]),
            const SizedBox(height: 4),
            Text('by ${plan.trainerName}',
                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: plan.workouts.isEmpty ? 0.0 : doneCount / plan.workouts.length,
                    minHeight: 6,
                    color: AppColors.lime,
                    backgroundColor: AppColors.border,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text('$doneCount / ${plan.workouts.length} done', style: AppText.caption),
            ]),
            const SizedBox(height: 8),
            for (final w in plan.workouts)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                value: today.done.contains(w.name),
                onChanged: (v) =>
                    db.setWorkoutDone(me.uid, key, w.name, v ?? false).catchError((e) {
                  if (context.mounted) toast(context, friendlyError(e), error: true);
                }),
                title: Text(w.name),
                subtitle: Text('${w.sets} sets x ${w.reps}',
                    style: const TextStyle(color: AppColors.muted)),
              ),
            TextButton(
              onPressed: () => context.push('/plan/${plan.id}'),
              child: const Text('View full plan'),
            ),
          ]),
        ),
      if (subs.isNotEmpty) ...[
        SectionTitle('Your trainer'),
        for (final s in subs)
          AppCard(
            onTap: () => context.push('/trainer-profile/${s.trainerId}'),
            child: Row(children: [
              Avatar(s.trainerName),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.trainerName, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('Active until ${shortDate(s.endsAt)}',
                      style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                ]),
              ),
              IconButton(
                icon: const Icon(Icons.chat_bubble_rounded, color: AppColors.lime),
                onPressed: () => context.push('/chat/${s.id}'),
              ),
            ]),
          ),
      ],
      const SizedBox(height: 16),
      const _TipCard(),
      const SizedBox(height: 12),
      const Text(
        'Estimates only. Not medical advice.',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.muted, fontSize: 11.5),
      ),
    ]);
  }
}

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.logs});
  final List<DailyLog> logs;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final days = [for (var i = 6; i >= 0; i--) now.subtract(Duration(days: i))];
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Row(children: [
        for (final d in days)
          Expanded(
            child: Builder(builder: (_) {
              final k = dateKey(d);
              final active = logs.any((l) => l.key == k && l.hasActivity);
              final today = k == dateKey(now);
              return Column(children: [
                Text(letters[d.weekday - 1],
                    style: AppText.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        color: today ? AppColors.lime : AppColors.muted)),
                const SizedBox(height: 8),
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: active ? AppColors.lime : Colors.transparent,
                    border: Border.all(
                        color: active
                            ? AppColors.lime
                            : (today ? AppColors.lime.o(0.6) : AppColors.border),
                        width: 1.5),
                  ),
                  child: active
                      ? const Icon(Icons.check_rounded, size: 18, color: AppColors.bg)
                      : Text('${d.day}', style: AppText.caption.copyWith(fontSize: 12)),
                ),
              ]);
            }),
          ),
      ]),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard();

  static const _tips = [
    'Drink a glass of water before every meal. It helps you eat just enough.',
    'Aim for protein at every meal to stay full and protect muscle.',
    'Sleep 7 to 9 hours. Recovery is when your body actually gets stronger.',
    'A 10-minute walk after dinner helps digestion and sleep.',
    'Log meals right after eating. It takes seconds and keeps you honest.',
    'Progress is not a straight line. Weekly averages matter more than one day.',
    'Warm up for 5 minutes before lifting to protect your joints.',
    'Prep tomorrow\'s meals tonight so a busy day does not derail you.',
    'Small habits repeated daily beat big efforts once in a while.',
    'Stretch for a few minutes after training to stay mobile.',
  ];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final day = now.difference(DateTime(now.year, 1, 1)).inDays;
    return AppCard(
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.warn.o(0.14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.lightbulb_rounded, size: 20, color: AppColors.warn),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('TIP OF THE DAY', style: AppText.eyebrow),
            const SizedBox(height: 6),
            Text(_tips[day % _tips.length], style: AppText.body.copyWith(height: 1.4)),
          ]),
        ),
      ]),
    );
  }
}

class _MacroMini extends StatelessWidget {
  const _MacroMini(this.label, this.value, this.target, this.color);
  final String label;
  final int value, target;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = target == 0 ? 0.0 : (value / target).clamp(0.0, 1.0).toDouble();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(label, style: AppText.caption.copyWith(fontWeight: FontWeight.w600)),
        const Spacer(),
        Text('$value / $target g',
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600)),
      ]),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(
          value: p,
          minHeight: 6,
          color: color,
          backgroundColor: AppColors.border,
        ),
      ),
    ]);
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.value, this.label);
  final String value, label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(children: [
        Text(value, style: AppText.h3),
        const SizedBox(height: 2),
        Text(label, style: AppText.caption),
      ]),
    );
  }
}

class _MealRow extends StatelessWidget {
  const _MealRow(
      {required this.meal, required this.eaten, required this.suggested, required this.onAdd});
  final String meal;
  final int eaten, suggested;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final logged = eaten > 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: (logged ? AppColors.lime : AppColors.muted).o(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(_mealIcons[meal], size: 20, color: logged ? AppColors.lime : AppColors.muted),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(Meals.labels[meal]!, style: AppText.h3.copyWith(fontSize: 14.5)),
            const SizedBox(height: 2),
            Text(logged ? '$eaten kcal logged' : 'Suggested ~$suggested kcal',
                style: AppText.caption),
          ]),
        ),
        IconButton(
          onPressed: onAdd,
          icon: const Icon(Icons.add_circle_rounded, color: AppColors.lime),
        ),
      ]),
    );
  }
}

class _WaterSheet extends StatefulWidget {
  const _WaterSheet();
  @override
  State<_WaterSheet> createState() => _WaterSheetState();
}

class _WaterSheetState extends State<_WaterSheet> {
  final _ctrl = TextEditingController();
  String? _err;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _save() {
    final n = int.tryParse(_ctrl.text.trim());
    if (n == null || n < 1 || n > 5000) {
      setState(() => _err = 'Enter 1 to 5000 ml');
      return;
    }
    Navigator.pop(context, n);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 8, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Add water', style: AppText.h2),
        const SizedBox(height: 16),
        TextField(
          controller: _ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: 'Amount (ml)', errorText: _err),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: 18),
        PrimaryButton(label: 'Add', onPressed: _save),
      ]),
    );
  }
}

class _MealSheet extends ConsumerStatefulWidget {
  const _MealSheet({required this.uid, required this.initialMeal});
  final String uid;
  final String initialMeal;
  @override
  ConsumerState<_MealSheet> createState() => _MealSheetState();
}

class _MealSheetState extends ConsumerState<_MealSheet> {
  final _form = GlobalKey<FormState>();
  final _cal = TextEditingController();
  final _p = TextEditingController();
  final _c = TextEditingController();
  final _f = TextEditingController();
  late String _meal = widget.initialMeal;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_cal, _p, _c, _f]) {
      c.dispose();
    }
    super.dispose();
  }

  int _n(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  String? _opt(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final n = int.tryParse(v.trim());
    return (n == null || n < 0 || n > 5000) ? 'Invalid' : null;
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(dbProvider).addIntake(widget.uid, dateKey(),
          cal: _n(_cal), protein: _n(_p), carbs: _n(_c), fat: _n(_f), meal: _meal);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) toast(context, friendlyError(e), error: true);
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
      child: Form(
        key: _form,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text('Log a meal', style: AppText.h2),
          ),
          const SizedBox(height: 14),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final k in Meals.keys)
              ChoiceChip(
                avatar: Icon(_mealIcons[k], size: 16),
                label: Text(Meals.labels[k]!),
                selected: _meal == k,
                onSelected: (_) => setState(() => _meal = k),
              ),
          ]),
          const SizedBox(height: 16),
          TextFormField(
            controller: _cal,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Calories (kcal)'),
            validator: (v) {
              final n = int.tryParse((v ?? '').trim());
              return (n == null || n <= 0 || n > 5000) ? 'Enter calories (1-5000)' : null;
            },
          ),
          const SizedBox(height: 12),
          Row(children: [
            for (final e in [('Protein g', _p), ('Carbs g', _c), ('Fat g', _f)]) ...[
              Expanded(
                child: TextFormField(
                  controller: e.$2,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: e.$1),
                  validator: _opt,
                ),
              ),
              if (e.$1 != 'Fat g') const SizedBox(width: 10),
            ],
          ]),
          const SizedBox(height: 18),
          PrimaryButton(label: 'Add', loading: _saving, onPressed: _save),
        ]),
      ),
    );
  }
}

// =============================================================== TRAINERS
class TrainersPage extends ConsumerStatefulWidget {
  const TrainersPage({super.key});
  @override
  ConsumerState<TrainersPage> createState() => _TrainersPageState();
}

class _TrainersPageState extends ConsumerState<TrainersPage> {
  String _q = '';
  String? _goal;

  static const _goalToSpecialty = {
    'lose_fat': 'Weight loss',
    'build_muscle': 'Muscle gain',
    'stay_fit': 'Home workouts',
    'endurance': 'Endurance',
  };

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(trainersProvider);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
        child: PageTitle('Find a trainer', subtitle: 'Verified coaches with admin-approved plans'),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
        child: TextField(
          onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
          decoration: const InputDecoration(
            hintText: 'Search by name or specialty',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
      ),
      SizedBox(
        height: 44,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                  label: const Text('All'),
                  selected: _goal == null,
                  onSelected: (_) => setState(() => _goal = null)),
            ),
            for (final e in Goals.labels.entries)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(e.value),
                  selected: _goal == e.key,
                  onSelected: (_) => setState(() => _goal = e.key),
                ),
              ),
          ],
        ),
      ),
      Expanded(
        child: async.ui((all) {
          var list = all.where((t) => t.verified).toList();
          if (_goal != null) {
            final spec = _goalToSpecialty[_goal];
            list = list.where((t) => t.specialties.contains(spec)).toList();
          }
          if (_q.isNotEmpty) {
            list = list
                .where((t) =>
                    t.name.toLowerCase().contains(_q) ||
                    t.specialties.any((s) => s.toLowerCase().contains(_q)))
                .toList();
          }
          list.sort((a, b) => b.rating.compareTo(a.rating));
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.person_search_rounded,
              title: 'No trainers found',
              message: 'Try a different search or goal filter.',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => TrainerCard(trainer: list[i]),
          );
        }),
      ),
    ]);
  }
}

class TrainerCard extends StatelessWidget {
  const TrainerCard({super.key, required this.trainer});
  final TrainerModel trainer;

  @override
  Widget build(BuildContext context) {
    final t = trainer;
    return FadeSlide(
      child: AppCard(
        onTap: () => context.push('/trainer-profile/${t.uid}'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Avatar(t.name, size: 56),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Flexible(
                    child: Text(t.name,
                        overflow: TextOverflow.ellipsis, style: AppText.h2.copyWith(fontSize: 16)),
                  ),
                  const SizedBox(width: 6),
                  if (t.verified)
                    const Icon(Icons.verified_rounded, size: 17, color: AppColors.lime),
                ]),
                const SizedBox(height: 4),
                Text(
                  t.experienceYears > 0 ? '${t.experienceYears} years of coaching' : 'Certified coach',
                  style: AppText.caption.copyWith(fontSize: 12.5),
                ),
              ]),
            ),
          ]),
          if (t.specialties.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(spacing: 6, runSpacing: 6, children: [
              for (final s in t.specialties.take(3)) _Tag(s),
            ]),
          ],
          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 12),
          Row(children: [
            const Icon(Icons.star_rounded, size: 18, color: AppColors.fat),
            const SizedBox(width: 4),
            Text(t.ratingCount == 0 ? 'New' : t.rating.toStringAsFixed(1),
                style: const TextStyle(fontWeight: FontWeight.w700)),
            if (t.ratingCount > 0)
              Text(' (${t.ratingCount})',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            const Spacer(),
            Text(money(t.priceNpr),
                style: AppText.number.copyWith(fontSize: 16, color: AppColors.lime)),
            const Text(' /month', style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ]),
        ]),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(label,
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.text)),
    );
  }
}

// ================================================================ PROGRESS
class ProgressPage extends ConsumerWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    if (me == null) return const LoadingView();
    final weights = ref.watch(weightsProvider(me.uid)).valueOrNull ?? const <WeightEntry>[];
    final logs = ref.watch(logsProvider(me.uid)).valueOrNull ?? const <DailyLog>[];
    final t = ref.watch(targetsProvider) ?? Nutrition.targets(me);
    final bmi = Nutrition.bmi(me.weightKg, me.heightCm);
    final start = weights.isEmpty ? me.weightKg : weights.first.kg;
    final change = me.weightKg - start;
    final cutoff = dateKey(DateTime.now().subtract(const Duration(days: 6)));
    final week = logs.where((l) => l.key.compareTo(cutoff) >= 0).toList();
    final loggedDays = week.where((l) => l.calories > 0).toList();
    final avgCal = loggedDays.isEmpty
        ? 0
        : (loggedDays.map((l) => l.calories).reduce((a, b) => a + b) / loggedDays.length).round();
    final activeDays = week.where((l) => l.hasActivity).length;

    return PageBody(children: [
      const SizedBox(height: 12),
      const PageTitle('Progress', subtitle: 'Your weight, calories and consistency'),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: StatTile('Current', '${me.weightKg.toStringAsFixed(1)} kg',
            icon: Icons.monitor_weight_rounded)),
        const SizedBox(width: 12),
        Expanded(
          child: StatTile(
            'Change',
            '${change >= 0 ? '+' : ''}${change.toStringAsFixed(1)} kg',
            icon: change <= 0 ? Icons.trending_down_rounded : Icons.trending_up_rounded,
            color: AppColors.info,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StatTile('BMI ${Nutrition.bmiLabel(bmi)}', bmi.toStringAsFixed(1),
              icon: Icons.favorite_rounded, color: AppColors.protein),
        ),
      ]),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(
          child: StatTile('Avg calories (7d)', avgCal == 0 ? '-' : '$avgCal',
              icon: Icons.local_fire_department_rounded, color: AppColors.warn),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StatTile('Active days', '$activeDays / 7',
              icon: Icons.event_available_rounded, color: AppColors.info),
        ),
      ]),
      SectionTitle('Body weight', trailing: TextButton.icon(
        onPressed: () => _logWeight(context, ref, me),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: const Text('Log'),
      )),
      AppCard(
        child: SizedBox(
          height: 200,
          child: weights.length < 2
              ? const EmptyState(
                  icon: Icons.show_chart_rounded,
                  title: 'Log your weight',
                  message: 'Add at least two entries to see your trend.')
              : _WeightChart(weights: weights),
        ),
      ),
      SectionTitle('Calories - last 7 days'),
      AppCard(child: SizedBox(height: 200, child: _CaloriesChart(logs: logs, target: t.calories))),
      const SizedBox(height: 8),
      Text('Target: ${t.calories} kcal per day',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
    ]);
  }

  Future<void> _logWeight(BuildContext context, WidgetRef ref, UserModel me) async {
    final ctrl = TextEditingController(text: me.weightKg.toStringAsFixed(1));
    final kg = await showDialog<double>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text("Log today's weight"),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Weight (kg)'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c),
              style: TextButton.styleFrom(foregroundColor: AppColors.muted),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.trim());
              if (v != null && v >= 30 && v <= 250) Navigator.pop(c, v);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (kg == null) return;
    try {
      await ref.read(dbProvider).logWeight(me.uid, dateKey(), kg);
    } catch (e) {
      if (context.mounted) toast(context, friendlyError(e), error: true);
    }
  }
}

class _WeightChart extends StatelessWidget {
  const _WeightChart({required this.weights});
  final List<WeightEntry> weights;

  @override
  Widget build(BuildContext context) {
    final spots = [
      for (var i = 0; i < weights.length; i++) FlSpot(i.toDouble(), weights[i].kg),
    ];
    final ys = weights.map((w) => w.kg);
    final minY = ys.reduce((a, b) => a < b ? a : b) - 1;
    final maxY = ys.reduce((a, b) => a > b ? a : b) + 1;
    return LineChart(LineChartData(
      minY: minY,
      maxY: maxY,
      gridData: FlGridData(
        drawVerticalLine: false,
        getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.border, strokeWidth: 1),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 38,
            getTitlesWidget: (v, m) => Text(v.toStringAsFixed(0),
                style: const TextStyle(color: AppColors.muted, fontSize: 11)),
          ),
        ),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: (weights.length / 4).ceilToDouble().clamp(1, 100).toDouble(),
            getTitlesWidget: (v, m) {
              final i = v.toInt();
              if (i < 0 || i >= weights.length) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(shortDate(weights[i].date),
                    style: const TextStyle(color: AppColors.muted, fontSize: 10.5)),
              );
            },
          ),
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: spots,
          isCurved: true,
          barWidth: 3,
          color: AppColors.lime,
          dotData: const FlDotData(show: true),
          belowBarData: BarAreaData(show: true, color: AppColors.lime.o(0.1)),
        ),
      ],
    ));
  }
}

class _CaloriesChart extends StatelessWidget {
  const _CaloriesChart({required this.logs, required this.target});
  final List<DailyLog> logs;
  final int target;

  @override
  Widget build(BuildContext context) {
    final byKey = {for (final l in logs) l.key: l};
    final days = [for (var i = 6; i >= 0; i--) DateTime.now().subtract(Duration(days: i))];
    final maxY = [target.toDouble(), ...logs.map((l) => l.calories.toDouble())]
            .reduce((a, b) => a > b ? a : b) *
        1.2;
    return BarChart(BarChartData(
      maxY: maxY,
      gridData: FlGridData(
        drawVerticalLine: false,
        getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.border, strokeWidth: 1),
      ),
      borderData: FlBorderData(show: false),
      extraLinesData: ExtraLinesData(horizontalLines: [
        HorizontalLine(
          y: target.toDouble(),
          color: AppColors.warn,
          strokeWidth: 1.5,
          dashArray: [6, 4],
        ),
      ]),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            getTitlesWidget: (v, m) {
              final i = v.toInt();
              if (i < 0 || i >= days.length) return const SizedBox.shrink();
              const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(names[days[i].weekday - 1],
                    style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              );
            },
          ),
        ),
      ),
      barGroups: [
        for (var i = 0; i < days.length; i++)
          BarChartGroupData(x: i, barRods: [
            BarChartRodData(
              toY: (byKey[dateKey(days[i])]?.calories ?? 0).toDouble(),
              color: AppColors.lime,
              width: 18,
              borderRadius: BorderRadius.circular(6),
            ),
          ]),
      ],
    ));
  }
}

// ================================================================ PROFILE
class _BadgeData {
  const _BadgeData(this.icon, this.label, this.earned);
  final IconData icon;
  final String label;
  final bool earned;
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile(this.b);
  final _BadgeData b;

  @override
  Widget build(BuildContext context) {
    final c = b.earned ? AppColors.lime : AppColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      decoration: BoxDecoration(
        color: c.o(b.earned ? 0.10 : 0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.o(b.earned ? 0.35 : 0.2)),
      ),
      child: Column(children: [
        Icon(b.earned ? b.icon : Icons.lock_outline_rounded, size: 24, color: c),
        const SizedBox(height: 8),
        Text(b.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: AppText.caption.copyWith(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: b.earned ? AppColors.text : AppColors.muted)),
      ]),
    );
  }
}

class ClientProfilePage extends ConsumerWidget {
  const ClientProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    if (me == null) return const LoadingView();
    final t = ref.watch(targetsProvider) ?? Nutrition.targets(me);
    final logs = ref.watch(logsProvider(me.uid)).valueOrNull ?? const <DailyLog>[];
    final weights = ref.watch(weightsProvider(me.uid)).valueOrNull ?? const <WeightEntry>[];
    final streak = currentStreak(logs);
    final badges = [
      _BadgeData(Icons.flag_rounded, 'First log', logs.any((l) => l.hasActivity)),
      _BadgeData(Icons.local_fire_department_rounded, '3-day streak', streak >= 3),
      _BadgeData(Icons.whatshot_rounded, '7-day streak', streak >= 7),
      _BadgeData(Icons.water_drop_rounded, 'Hydrated', logs.any((l) => l.water >= t.waterMl)),
      _BadgeData(
          Icons.track_changes_rounded,
          'On target',
          logs.any((l) => l.calories >= t.calories * 0.9 && l.calories <= t.calories * 1.1)),
      _BadgeData(Icons.monitor_weight_rounded, 'Weighed in', weights.isNotEmpty),
    ];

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
              Text(me.name,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.h2),
              const SizedBox(height: 2),
              Text(me.email,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.caption),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 6, children: [
                Pill(Goals.label(me.goal), icon: Icons.flag_rounded),
                Pill('Since ${DateFormat('MMM yyyy').format(me.createdAt)}',
                    color: AppColors.info),
              ]),
            ]),
          ),
        ]),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: StatTile('Height', '${me.heightCm.round()} cm')),
        const SizedBox(width: 12),
        Expanded(child: StatTile('Weight', '${me.weightKg.toStringAsFixed(1)} kg')),
        const SizedBox(width: 12),
        Expanded(child: StatTile('Age', '${me.age}')),
      ]),
      SectionTitle('Achievements',
          trailing: Text('${badges.where((b) => b.earned).length} / ${badges.length}',
              style: AppText.caption)),
      for (var r = 0; r < badges.length; r += 3) ...[
        if (r > 0) const SizedBox(height: 10),
        Row(children: [
          for (var i = r; i < r + 3; i++) ...[
            Expanded(child: _BadgeTile(badges[i])),
            if (i != r + 2) const SizedBox(width: 10),
          ],
        ]),
      ],
      SectionTitle('Your daily targets'),
      AppCard(
        child: Column(children: [
          _kv('Calories', '${t.calories} kcal', AppColors.lime),
          _kv('Protein', '${t.protein} g', AppColors.protein),
          _kv('Carbs', '${t.carbs} g', AppColors.carbs),
          _kv('Fat', '${t.fat} g', AppColors.fat),
          _kv('Water', '${(t.waterMl / 1000).toStringAsFixed(1)} L', AppColors.water),
        ]),
      ),
      SectionTitle('Account'),
      _menu(Icons.edit_rounded, 'Edit profile', 'Age, height, weight, goal',
          () => context.push('/setup')),
      _menu(Icons.settings_rounded, 'Settings', 'Account and app options',
          () => context.push('/settings')),
      _menu(Icons.privacy_tip_rounded, 'Privacy Policy', 'How your data is used',
          () => context.push('/privacy')),
      _menu(Icons.description_rounded, 'Terms of Service', 'The rules of using the app',
          () => context.push('/terms')),
      _menu(Icons.logout_rounded, 'Sign out', 'You can sign back in any time', () async {
        final ok = await confirm(context, 'Sign out?', 'You can sign back in at any time.',
            ok: 'Sign out');
        if (ok) await ref.read(authServiceProvider).signOut();
      }, color: AppColors.danger),
    ]);
  }

  Widget _menu(IconData icon, String title, String sub, VoidCallback onTap, {Color? color}) {
    final c = color ?? AppColors.lime;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: c.o(0.12), borderRadius: BorderRadius.circular(12)),
          child: Icon(icon, size: 20, color: c),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: AppText.h3.copyWith(
                    fontSize: 14.5, color: color ?? AppColors.text)),
            const SizedBox(height: 2),
            Text(sub, style: AppText.caption),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
      ]),
    );
  }

  Widget _kv(String k, String v, Color dot) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          const SizedBox(width: 12),
          Text(k, style: const TextStyle(color: AppColors.muted)),
          const Spacer(),
          Text(v, style: AppText.h3.copyWith(fontSize: 14)),
        ]),
      );
}
