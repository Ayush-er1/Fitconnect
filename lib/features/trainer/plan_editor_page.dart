import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/core.dart';
import '../../data/data.dart';

class PlanEditorArgs {
  const PlanEditorArgs({required this.clientId, required this.clientName, this.existing});
  final String clientId, clientName;
  final PlanModel? existing;
}

class _Template {
  const _Template(this.name, this.goal, this.workouts);
  final String name, goal;
  final List<WorkoutItem> workouts;
}

const _templates = [
  _Template('Fat loss', 'lose_fat', [
    WorkoutItem('Brisk walk or light jog', 1, '30 min'),
    WorkoutItem('Bodyweight squats', 3, '15'),
    WorkoutItem('Push-ups', 3, '10-12'),
    WorkoutItem('Jumping jacks', 3, '45 sec'),
    WorkoutItem('Plank', 3, '30-45 sec'),
  ]),
  _Template('Muscle gain', 'build_muscle', [
    WorkoutItem('Barbell squat', 4, '8-10'),
    WorkoutItem('Bench press', 4, '8-10'),
    WorkoutItem('Bent-over row', 4, '8-10'),
    WorkoutItem('Overhead press', 3, '10'),
    WorkoutItem('Romanian deadlift', 3, '10'),
  ]),
  _Template('Maintenance', 'stay_fit', [
    WorkoutItem('Goblet squat', 3, '12'),
    WorkoutItem('Dumbbell press', 3, '12'),
    WorkoutItem('Lat pulldown', 3, '12'),
    WorkoutItem('Plank', 3, '45 sec'),
    WorkoutItem('Easy jog', 1, '20 min'),
  ]),
];

class PlanEditorPage extends ConsumerStatefulWidget {
  const PlanEditorPage({super.key, required this.args});
  final PlanEditorArgs args;
  @override
  ConsumerState<PlanEditorPage> createState() => _PlanEditorPageState();
}

class _PlanEditorPageState extends ConsumerState<PlanEditorPage> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _cal = TextEditingController();
  final _p = TextEditingController();
  final _c = TextEditingController();
  final _f = TextEditingController();
  final _w = TextEditingController();
  String _goal = 'stay_fit';
  List<WorkoutItem> _workouts = [];
  bool _saving = false;
  bool _prefilled = false;

  @override
  void initState() {
    super.initState();
    final e = widget.args.existing;
    if (e != null) {
      _title.text = e.title;
      _cal.text = '${e.calories}';
      _p.text = '${e.protein}';
      _c.text = '${e.carbs}';
      _f.text = '${e.fat}';
      if (e.waterMl > 0) _w.text = (e.waterMl / 1000).toStringAsFixed(1);
      _goal = e.goal;
      _workouts = [...e.workouts];
    }
    for (final c in [_cal, _p, _c, _f]) {
      c.addListener(() => setState(() {}));
    }
    if (e != null) _prefilled = true;
    // Start a new plan from the client's own calorie and macro targets.
    ref.listenManual<AsyncValue<UserModel?>>(
      userProvider(widget.args.clientId),
      (prev, next) => _prefill(next.valueOrNull),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _prefill(ref.read(userProvider(widget.args.clientId)).valueOrNull);
    });
  }

  void _prefill(UserModel? client) {
    if (client == null || _prefilled || !mounted) return;
    _prefilled = true;
    final tg = Nutrition.targets(client);
    setState(() {
      _goal = client.goal;
      if (_cal.text.trim().isEmpty) _cal.text = '${tg.calories}';
      if (_p.text.trim().isEmpty) _p.text = '${tg.protein}';
      if (_c.text.trim().isEmpty) _c.text = '${tg.carbs}';
      if (_f.text.trim().isEmpty) _f.text = '${tg.fat}';
      if (_w.text.trim().isEmpty) _w.text = (tg.waterMl / 1000).toStringAsFixed(1);
    });
  }

  @override
  void dispose() {
    for (final c in [_title, _cal, _p, _c, _f, _w]) {
      c.dispose();
    }
    super.dispose();
  }

  int _n(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;
  int _waterMl() => ((double.tryParse(_w.text.trim()) ?? 0) * 1000).round();

  void _applyTemplate(_Template t) {
    final client = ref.read(userProvider(widget.args.clientId)).valueOrNull;
    setState(() {
      _goal = t.goal;
      _workouts = [...t.workouts];
      if (_title.text.trim().isEmpty) _title.text = '${t.name} plan';
      if (client != null) {
        final tg = Nutrition.targets(client, goal: t.goal);
        _cal.text = '${tg.calories}';
        _p.text = '${tg.protein}';
        _c.text = '${tg.carbs}';
        _f.text = '${tg.fat}';
        _w.text = (tg.waterMl / 1000).toStringAsFixed(1);
      }
    });
  }

  Future<void> _addWorkout() async {
    final name = TextEditingController();
    final sets = TextEditingController(text: '3');
    final reps = TextEditingController(text: '10-12');
    final item = await showDialog<WorkoutItem>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Add exercise'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: name,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Exercise'),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: TextField(
                controller: sets,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Sets'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: reps,
                decoration: const InputDecoration(labelText: 'Reps / time'),
              ),
            ),
          ]),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c),
              style: TextButton.styleFrom(foregroundColor: AppColors.muted),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final s = int.tryParse(sets.text.trim());
              if (name.text.trim().isEmpty || s == null || s < 1 || s > 20) return;
              Navigator.pop(c, WorkoutItem(name.text.trim(), s, reps.text.trim()));
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (item != null) setState(() => _workouts.add(item));
  }

  Future<void> _save(UserModel me, PlanStatus status) async {
    if (_saving) return;
    if (_title.text.trim().isEmpty) _title.text = '${Goals.label(_goal)} plan';
    if (!_form.currentState!.validate()) {
      toast(context, 'Please fix the highlighted fields.', error: true);
      return;
    }
    if (_workouts.isEmpty) {
      toast(context, 'Add at least one exercise.', error: true);
      return;
    }
    if (_n(_cal) < 1200) {
      toast(context, 'Plans under 1,200 kcal/day are not allowed for safety.', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final db = ref.read(dbProvider);
      final e = widget.args.existing;
      final now = DateTime.now();
      await db.savePlan(PlanModel(
        id: e?.id ?? db.newPlanId(),
        trainerId: me.uid,
        trainerName: me.name,
        clientId: widget.args.clientId,
        clientName: widget.args.clientName,
        title: _title.text.trim(),
        goal: _goal,
        calories: _n(_cal),
        protein: _n(_p),
        carbs: _n(_c),
        fat: _n(_f),
        waterMl: _waterMl(),
        workouts: _workouts,
        status: status,
        adminNote: status == PlanStatus.pending ? '' : (e?.adminNote ?? ''),
        createdAt: e?.createdAt ?? now,
        updatedAt: now,
      ));
      if (!mounted) return;
      toast(context, status == PlanStatus.pending ? 'Submitted for admin review' : 'Draft saved');
      context.pop();
    } catch (err) {
      if (mounted) toast(context, friendlyError(err), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    if (me == null) return const Scaffold(body: LoadingView());
    final macroKcal = _n(_p) * 4 + _n(_c) * 4 + _n(_f) * 9;

    return Scaffold(
      appBar: AppBar(title: Text('Plan for ${widget.args.clientName.split(' ').first}')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(20), children: [
            PageTitle('New plan',
                subtitle: 'Set diet targets and workouts, then submit for admin review.'),
            const SizedBox(height: 20),
            Text('Start from a template', style: AppText.h3),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              for (final t in _templates)
                ActionChip(
                  label: Text(t.name),
                  avatar: const Icon(Icons.auto_awesome_rounded, size: 16, color: AppColors.lime),
                  onPressed: () => _applyTemplate(t),
                ),
            ]),
            const SizedBox(height: 18),
            TextFormField(
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Plan title'),
              validator: (v) => vRequired(v, 'Title'),
            ),
            const SizedBox(height: 14),
            const Text('Goal', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final e in Goals.labels.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: _goal == e.key,
                  onSelected: (_) => setState(() => _goal = e.key),
                ),
            ]),
            SectionTitle('Daily nutrition'),
            TextFormField(
              controller: _cal,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Calories (kcal)'),
              validator: vNum('Calories', 1200, 6000),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _p,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Protein g'),
                  validator: vOptNum('Protein', 0, 500),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _c,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Carbs g'),
                  validator: vOptNum('Carbs', 0, 900),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _f,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Fat g'),
                  validator: vOptNum('Fat', 0, 400),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            const SizedBox(height: 12),
            TextFormField(
              controller: _w,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                  labelText: 'Water per day (litres)', prefixIcon: Icon(Icons.water_drop_rounded)),
              validator: vOptNum('Water', 0.5, 8),
            ),
            const SizedBox(height: 8),
            Text('Macros add up to $macroKcal kcal',
                style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            SectionTitle('Workouts', trailing: TextButton.icon(
              onPressed: _addWorkout,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add'),
            )),
            if (_workouts.isEmpty)
              const Text('No exercises yet. Pick a template or add your own.',
                  style: TextStyle(color: AppColors.muted)),
            for (var i = 0; i < _workouts.length; i++)
              AppCard(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_workouts[i].name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${_workouts[i].sets} sets x ${_workouts[i].reps}',
                          style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                    ]),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: AppColors.muted),
                    onPressed: () => setState(() => _workouts.removeAt(i)),
                  ),
                ]),
              ),
            const SizedBox(height: 18),
            const Text(
              'Every plan is reviewed by an admin before your client can see it. Once approved, '
              'your client logs breakfast, lunch, dinner and water against these targets.',
              style: TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'Submit for review',
              icon: Icons.send_rounded,
              loading: _saving,
              onPressed: () => _save(me, PlanStatus.pending),
            ),
            const SizedBox(height: 10),
            PrimaryButton(
              label: 'Save as draft',
              outlined: true,
              onPressed: _saving ? null : () => _save(me, PlanStatus.draft),
            ),
          ]),
        ),
      ),
    );
  }
}
