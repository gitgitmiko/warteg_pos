import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/currency_format.dart';
import '../../../shared/providers.dart';

class KitchenPage extends ConsumerWidget {
  const KitchenPage({super.key});

  String _statusLabel(String status) {
    return switch (status) {
      OrderStatus.cooking => 'Memasak',
      OrderStatus.ready => 'Siap',
      OrderStatus.completed => 'Selesai',
      _ => status,
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(kitchenOrdersProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Kitchen Display')),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e', style: TextStyle(color: cs.error))),
        data: (orders) {
          if (orders.isEmpty) {
            return Center(
              child: Text(
                'Tidak ada order dapur',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(color: cs.onSurface),
              ),
            );
          }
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
                  final cardColor = cooking ? cs.tertiaryContainer : cs.primaryContainer;
                  final onCardColor = cooking ? cs.onTertiaryContainer : cs.onPrimaryContainer;

                  return Card(
                    color: cardColor,
                    elevation: 0,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Order #${o.id}',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: onCardColor),
                          ),
                          Text(o.invoice, style: TextStyle(color: onCardColor)),
                          if (o.diningTableName != null)
                            Text('Meja ${o.diningTableName}', style: TextStyle(color: onCardColor)),
                          Divider(color: onCardColor.withValues(alpha: 0.3)),
                          Expanded(
                            child: ListView(
                              children: [
                                for (final it in items)
                                  Text(
                                    '${it.qty} ${it.productName}${it.note == null ? '' : ' (${it.note})'}',
                                    style: TextStyle(fontSize: 16, color: onCardColor),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            'Status: ${_statusLabel(o.kitchenStatus ?? OrderStatus.cooking)}',
                            style: TextStyle(fontWeight: FontWeight.w600, color: onCardColor),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: onCardColor,
                                    side: BorderSide(color: onCardColor.withValues(alpha: 0.5)),
                                  ),
                                  onPressed: () => ref
                                      .read(kitchenRepoProvider)
                                      .setKitchenStatus(o.id, OrderStatus.cooking),
                                  child: const Text('Cooking'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: onCardColor,
                                    foregroundColor: cardColor,
                                  ),
                                  onPressed: () => ref
                                      .read(kitchenRepoProvider)
                                      .setKitchenStatus(o.id, OrderStatus.ready),
                                  child: const Text('Ready'),
                                ),
                              ),
                            ],
                          ),
                          TextButton(
                            style: TextButton.styleFrom(foregroundColor: onCardColor),
                            onPressed: () async {
                              final bytes =
                                  await ref.read(printerServiceProvider).buildKotBytes(order: o, items: items);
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
