import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/core.dart';
import '../../data/data.dart';

/// First-run profile for clients (also used for "Edit profile").
class ClientSetupPage extends ConsumerStatefulWidget {
  const ClientSetupPage({super.key});
  @override
  ConsumerState<ClientSetupPage> createState() => _ClientSetupPageState();
}

class _ClientSetupPageState extends ConsumerState<ClientSetupPage> {
  final _form = GlobalKey<FormState>();
  final _age = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();
  String _gender = 'male', _goal = 'stay_fit', _activity = 'moderate';
  bool _loaded = false, _saving = false;

  @override
  void dispose() {
    _age.dispose();
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  void _load(UserModel u) {
    if (_loaded) return;
    _loaded = true;
    _gender = u.gender;
    _goal = u.goal;
    _activity = u.activity;
    if (u.profileComplete) {
      _age.text = u.age.toString();
      _height.text = u.heightCm.round().toString();
      _weight.text = u.weightKg.toStringAsFixed(1);
    }
  }

  Future<void> _save(UserModel u) async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final db = ref.read(dbProvider);
      final kg = double.parse(_weight.text.trim());
      await db.updateUser(u.uid, {
        'age': int.parse(_age.text.trim()),
        'heightCm': double.parse(_height.text.trim()),
        'weightKg': kg,
        'gender': _gender,
        'goal': _goal,
        'activity': _activity,
        'profileComplete': true,
      });
      await db.logWeight(u.uid, dateKey(), kg);
      if (!mounted) return;
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/client');
      }
    } catch (e) {
      if (mounted) toast(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    if (me == null) return const Scaffold(body: LoadingView());
    _load(me);

    return Scaffold(
      appBar: AppBar(
        title: Text(me.profileComplete ? 'Edit profile' : 'About you'),
        actions: [
          if (!me.profileComplete)
            TextButton(
              onPressed: () => ref.read(authServiceProvider).signOut(),
              child: const Text('Sign out'),
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 28), children: [
            PageTitle(me.profileComplete ? 'Edit profile' : 'About you',
                subtitle: 'We use this to calculate your daily calorie and macro targets.'),
            const SizedBox(height: 20),
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Body', style: AppText.h3),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 'male', label: Text('Male')),
                      ButtonSegment(value: 'female', label: Text('Female')),
                    ],
                    selected: {_gender},
                    onSelectionChanged: (s) => setState(() => _gender = s.first),
                  ),
                ),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(
                    child: TextFormField(
                      controller: _age,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Age'),
                      validator: vNum('Age', 13, 90),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _height,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Height (cm)'),
                      validator: vNum('Height', 100, 230),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _weight,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Weight (kg)'),
                      validator: vNum('Weight', 30, 250),
                    ),
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Main goal', style: AppText.h3),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final e in Goals.labels.entries)
                    ChoiceChip(
                      label: Text(e.value),
                      selected: _goal == e.key,
                      onSelected: (_) => setState(() => _goal = e.key),
                    ),
                ]),
              ]),
            ),
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Activity level', style: AppText.h3),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final e in Activity.labels.entries)
                    ChoiceChip(
                      label: Text(e.value),
                      selected: _activity == e.key,
                      onSelected: (_) => setState(() => _activity = e.key),
                    ),
                ]),
              ]),
            ),
            const SizedBox(height: 16),
            const Text(
              'Targets are general estimates, not medical advice. Check with a '
              'doctor before starting any new diet or exercise programme.',
              style: TextStyle(color: AppColors.muted, fontSize: 12.5, height: 1.4),
            ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: me.profileComplete ? 'Save changes' : 'Continue',
              icon: Icons.check_rounded,
              loading: _saving,
              onPressed: () => _save(me),
            ),
          ]),
        ),
      ),
    );
  }
}
