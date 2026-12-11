import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/core.dart';
import '../../data/data.dart';

/// Mock payment screen. No real money moves - swap `_pay` for the eSewa /
/// Khalti SDK when you integrate real payments (see README roadmap).
class CheckoutPage extends ConsumerStatefulWidget {
  const CheckoutPage({super.key, required this.trainerId});
  final String trainerId;
  @override
  ConsumerState<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends ConsumerState<CheckoutPage> {
  String _method = PaymentMethods.all.first;
  bool _paying = false;

  Future<void> _pay(UserModel me, TrainerModel t) async {
    setState(() => _paying = true);
    try {
      await Future.delayed(const Duration(milliseconds: 1600)); // simulate gateway
      final now = DateTime.now();
      final sub = SubscriptionModel(
        id: SubscriptionModel.idFor(me.uid, t.uid),
        clientId: me.uid,
        clientName: me.name,
        trainerId: t.uid,
        trainerName: t.name,
        priceNpr: t.priceNpr,
        method: _method,
        txnId: 'DEMO${now.millisecondsSinceEpoch}',
        status: 'active',
        startedAt: now,
        endsAt: now.add(const Duration(days: 30)),
      );
      await ref.read(dbProvider).subscribe(sub);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (c) => AlertDialog(
          backgroundColor: AppColors.surface,
          icon: const Icon(Icons.check_circle_rounded, color: AppColors.lime, size: 56),
          title: const Text('Subscribed!'),
          content: Text('You are now training with ${t.name}. Say hello in chat.',
              textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Open chat')),
          ],
        ),
      );
      if (mounted) {
        context.go('/client');
        context.push('/chat/${sub.id}');
      }
    } catch (e) {
      if (mounted) toast(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(currentUserProvider).valueOrNull;
    final async = ref.watch(trainerProvider(widget.trainerId));

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: async.ui((t) {
        if (t == null || me == null) {
          return const EmptyState(icon: Icons.error_outline_rounded, title: 'Trainer not found');
        }
        return PageBody(children: [
          AppCard(
            child: Row(children: [
              Avatar(t.name, size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(t.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const Text('30-day coaching subscription',
                      style: TextStyle(color: AppColors.muted, fontSize: 13)),
                ]),
              ),
              Text(money(t.priceNpr),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            ]),
          ),
          SectionTitle('Payment method'),
          for (final m in PaymentMethods.all)
            AppCard(
              margin: const EdgeInsets.only(bottom: 10),
              borderColor: _method == m ? AppColors.lime : null,
              onTap: () => setState(() => _method = m),
              child: Row(children: [
                Icon(m == 'Card' ? Icons.credit_card_rounded : Icons.account_balance_wallet_rounded,
                    color: _method == m ? AppColors.lime : AppColors.muted),
                const SizedBox(width: 14),
                Expanded(child: Text(m, style: const TextStyle(fontWeight: FontWeight.w700))),
                if (_method == m) const Icon(Icons.check_circle_rounded, color: AppColors.lime),
              ]),
            ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.warn.o(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(children: [
              Icon(Icons.info_outline_rounded, color: AppColors.warn),
              SizedBox(width: 12),
              Expanded(
                child: Text('Demo payment: no real money is charged.',
                    style: TextStyle(color: AppColors.warn)),
              ),
            ]),
          ),
          const SizedBox(height: 22),
          Row(children: [
            const Text('Total', style: TextStyle(color: AppColors.muted, fontSize: 16)),
            const Spacer(),
            Text(money(t.priceNpr),
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'Pay ${money(t.priceNpr)}',
            loading: _paying,
            onPressed: () => _pay(me, t),
          ),
        ]);
      }),
    );
  }
}
