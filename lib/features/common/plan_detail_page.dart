import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/core.dart';
import '../../data/data.dart';
import '../trainer/plan_editor_page.dart';

Color statusColor(PlanStatus s) => switch (s) {
      PlanStatus.draft => AppColors.muted,
      PlanStatus.pending => AppColors.warn,
      PlanStatus.approved => AppColors.lime,
      PlanStatus.rejected => AppColors.danger,
    };

String statusLabel(PlanStatus s) => switch (s) {
      PlanStatus.draft => 'Draft',
      PlanStatus.pending => 'Pending review',
      PlanStatus.approved => 'Approved',
      PlanStatus.rejected => 'Changes requested',
    };

/// Read-only plan view. Admins also get Approve / Reject; trainers can edit
/// drafts and rejected plans.
class PlanDetailPage extends ConsumerWidget {
  const PlanDetailPage({super.key, required this.planId});
  final String planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(planProvider(planId));
    final me = ref.watch(currentUserProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Plan')),
      body: async.ui((p) {
        if (p == null || me == null) {
          return const EmptyState(icon: Icons.description_outlined, title: 'Plan not found');
        }
        final isAdmin = me.role == UserRole.admin;
        final isOwner = me.uid == p.trainerId;
        return Column(children: [
          Expanded(
            child: PageBody(children: [
              Row(children: [
                Expanded(
                  child: Text(p.title,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                ),
                Pill(statusLabel(p.status), color: statusColor(p.status)),
              ]),
              const SizedBox(height: 6),
              Text('${p.trainerName}  ->  ${p.clientName}   |   ${Goals.label(p.goal)}',
                  style: const TextStyle(color: AppColors.muted)),
              if (p.adminNote.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: statusColor(p.status).o(0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Admin note', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(p.adminNote),
                  ]),
                ),
              ],
              SectionTitle('Daily nutrition'),
              Row(children: [
                Expanded(child: StatTile('Calories', '${p.calories}', icon: Icons.bolt_rounded)),
                const SizedBox(width: 10),
                Expanded(
                    child: StatTile('Protein g', '${p.protein}',
                        icon: Icons.egg_alt_rounded, color: AppColors.protein)),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: StatTile('Carbs g', '${p.carbs}',
                        icon: Icons.grain_rounded, color: AppColors.carbs)),
                const SizedBox(width: 10),
                Expanded(
                    child: StatTile('Fat g', '${p.fat}',
                        icon: Icons.opacity_rounded, color: AppColors.fat)),
              ]),
              if (p.waterMl > 0) ...[
                const SizedBox(height: 10),
                StatTile('Water per day', '${(p.waterMl / 1000).toStringAsFixed(1)} L',
                    icon: Icons.water_drop_rounded, color: AppColors.water),
              ],
              SectionTitle('Workouts'),
              for (final w in p.workouts)
                AppCard(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    const Icon(Icons.fitness_center_rounded, color: AppColors.lime),
                    const SizedBox(width: 14),
                    Expanded(
                        child: Text(w.name, style: const TextStyle(fontWeight: FontWeight.w700))),
                    Text('${w.sets} x ${w.reps}', style: const TextStyle(color: AppColors.muted)),
                  ]),
                ),
            ]),
          ),
          if ((isAdmin && p.status == PlanStatus.pending) || (isOwner && p.editable))
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: isAdmin
                    ? Row(children: [
                        Expanded(
                          child: PrimaryButton(
                            label: 'Reject',
                            danger: true,
                            onPressed: () => _review(context, ref, p, false),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: PrimaryButton(
                            label: 'Approve',
                            onPressed: () => _review(context, ref, p, true),
                          ),
                        ),
                      ])
                    : PrimaryButton(
                        label: 'Edit plan',
                        icon: Icons.edit_rounded,
                        onPressed: () => context.push('/plan-editor',
                            extra: PlanEditorArgs(
                                clientId: p.clientId, clientName: p.clientName, existing: p)),
                      ),
              ),
            ),
        ]);
      }),
    );
  }

  Future<void> _review(BuildContext context, WidgetRef ref, PlanModel p, bool approve) async {
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text(approve ? 'Approve plan?' : 'Request changes'),
        content: TextField(
          controller: note,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: approve ? 'Optional note for the trainer' : 'Explain what must change',
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              style: TextButton.styleFrom(foregroundColor: AppColors.muted),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (!approve && note.text.trim().isEmpty) return; // note required on reject
              Navigator.pop(c, true);
            },
            child: Text(approve ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
    final text = note.text.trim();
    if (ok != true) return;
    try {
      await ref.read(dbProvider).reviewPlan(p.id, approve, text);
      if (context.mounted) {
        toast(context, approve ? 'Plan approved' : 'Plan sent back to trainer');
        context.pop();
      }
    } catch (e) {
      if (context.mounted) toast(context, friendlyError(e), error: true);
    }
  }
}
