import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/currency_format.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/big_button.dart';
import '../../../core/widgets/responsive_frame.dart';
import '../../../shared/providers.dart';
import '../data/dashboard_repository.dart';

class DashboardPage extends ConsumerWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final statsAsync = ref.watch(dashboardStatsProvider);
    final time = DateFormat('HH:mm').format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(dashboardStatsProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(dashboardStatsProvider),
        child: ResponsiveFrame(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
            Text('Kasir : ${session.user?.name ?? '-'}',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('Shift : ${session.shift == null ? '-' : 'Morning / Open'}'),
            Text('Jam : $time'),
            const SizedBox(height: 20),
            statsAsync.when(
              loading: () => const Center(child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              )),
              error: (e, _) => Text('Gagal memuat: $e'),
              data: (DashboardStats s) {
                final cols = Responsive.statCardColumns(context);
                final cards = [
                  _StatCard(title: 'Penjualan Hari Ini', value: formatRp(s.salesToday), color: const Color(0xFF1B5E20)),
                  _StatCard(title: 'Transaksi', value: '${s.transactionsToday}', color: const Color(0xFF1565C0)),
                  _StatCard(title: 'Produk Terjual', value: '${s.itemsSoldToday}', color: const Color(0xFFF9A825)),
                ];
                return LayoutBuilder(
                  builder: (context, c) {
                    final itemW = (c.maxWidth - (12 * (cols - 1))) / cols;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final card in cards)
                          SizedBox(width: cols == 1 ? c.maxWidth : itemW, child: card),
                      ],
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 24),
            BigButton(
              label: 'Mulai Kasir',
              icon: Icons.point_of_sale,
              onPressed: () => context.push('/pos'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.go('/home/catalog'),
                    icon: const Icon(Icons.inventory_2),
                    label: const Text('Produk'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.go('/home/report'),
                    icon: const Icon(Icons.bar_chart),
                    label: const Text('Laporan'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                final shift = session.shift;
                if (shift == null) return;
                final totals = await ref.read(shiftRepoProvider).paymentTotalsForShift(shift.id);
                final closed = await ref.read(shiftRepoProvider).closeShift(shift.id, totals: totals);
                session.setShift(null);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Shift ditutup. Cash ${formatRp(closed.cashTotal)}')),
                  );
                  context.go('/open-shift');
                }
              },
              icon: const Icon(Icons.stop_circle_outlined),
              label: const Text('Tutup Shift'),
            ),
          ],
          ),
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.title, required this.value, required this.color});
  final String title;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(value, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}
