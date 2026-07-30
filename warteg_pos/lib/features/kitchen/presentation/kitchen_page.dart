import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/currency_format.dart';
import '../../../shared/providers.dart';

class KitchenPage extends ConsumerWidget {
  const KitchenPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(kitchenOrdersProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Kitchen Display')),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (orders) {
          if (orders.isEmpty) return const Center(child: Text('Tidak ada order dapur'));
          return GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 360,
              childAspectRatio: 0.95,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: orders.length,
            itemBuilder: (_, i) {
              final o = orders[i];
              return FutureBuilder(
                future: ref.read(kitchenRepoProvider).items(o.id),
                builder: (context, snap) {
                  final items = snap.data ?? <OrderItem>[];
                  final cooking = o.kitchenStatus == OrderStatus.cooking;
                  return Card(
                    color: cooking ? Colors.orange.shade50 : Colors.green.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Order #${o.id}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                          Text(o.invoice),
                          if (o.diningTableName != null) Text('Meja ${o.diningTableName}'),
                          const Divider(),
                          Expanded(
                            child: ListView(
                              children: [
                                for (final it in items) Text('${it.qty} ${it.productName}${it.note == null ? '' : ' (${it.note})'}'),
                              ],
                            ),
                          ),
                          Text('Status: ${o.kitchenStatus}'),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () => ref
                                      .read(kitchenRepoProvider)
                                      .setKitchenStatus(o.id, OrderStatus.cooking),
                                  child: const Text('Cooking'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton(
                                  onPressed: () => ref
                                      .read(kitchenRepoProvider)
                                      .setKitchenStatus(o.id, OrderStatus.ready),
                                  child: const Text('Ready'),
                                ),
                              ),
                            ],
                          ),
                          TextButton(
                            onPressed: () async {
                              final bytes = await ref.read(printerServiceProvider).buildKotBytes(order: o, items: items);
                              await ref.read(printerServiceProvider).printBytes(bytes);
                            },
                            child: Text('Cetak KOT · ${formatRp(o.total)}'),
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
