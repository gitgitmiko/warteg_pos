import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/utils/currency_format.dart';
import '../../../shared/providers.dart';

class HistoryPage extends ConsumerStatefulWidget {
  const HistoryPage({super.key});

  @override
  ConsumerState<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends ConsumerState<HistoryPage> {
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    final now = DateTime.now();
    final from = DateTime(now.year, now.month, now.day).subtract(const Duration(days: 30));
    _future = ref.read(historyRepoProvider).listOrders(from: from);
  }

  Future<void> _refund(int orderId) async {
    final pinCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Refund — PIN Supervisor'),
        content: TextField(
          controller: pinCtrl,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'PIN Supervisor'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Refund')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(paymentRepoProvider).refundOrder(
            orderId: orderId,
            supervisorPin: pinCtrl.text,
            actor: ref.read(sessionProvider).user!,
          );
      setState(_reload);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Refund berhasil')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Transaksi'),
        actions: [
          IconButton(onPressed: () => setState(_reload), icon: const Icon(Icons.refresh)),
        ],
      ),
      body: FutureBuilder(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final orders = snap.data!;
          if (orders.isEmpty) return const Center(child: Text('Belum ada transaksi'));
          return ListView.separated(
            itemCount: orders.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final o = orders[i];
              return ListTile(
                title: Text(o.invoice, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${o.status} · ${o.paymentType ?? '-'} · ${o.cashierName}'),
                trailing: Text(formatRp(o.total)),
                onTap: () async {
                  final items = await ref.read(historyRepoProvider).items(o.id);
                  if (!context.mounted) return;
                  await showModalBottomSheet<void>(
                    context: context,
                    showDragHandle: true,
                    builder: (ctx) => Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(o.invoice, style: Theme.of(ctx).textTheme.titleLarge),
                          for (final it in items) Text('${it.qty}x ${it.productName} — ${formatRp(it.subtotal)}'),
                          const SizedBox(height: 12),
                          if (o.status == OrderStatus.paid)
                            FilledButton(
                              onPressed: () {
                                Navigator.pop(ctx);
                                _refund(o.id);
                              },
                              child: const Text('Refund'),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
