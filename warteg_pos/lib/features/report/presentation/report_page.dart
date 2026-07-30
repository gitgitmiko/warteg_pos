import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/currency_format.dart';
import '../../../shared/providers.dart';

class ReportPage extends ConsumerStatefulWidget {
  const ReportPage({super.key});

  @override
  ConsumerState<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends ConsumerState<ReportPage> {
  bool _monthly = false;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final from = _monthly
        ? DateTime(now.year, now.month, 1)
        : DateTime(now.year, now.month, now.day);
    final to = _monthly
        ? DateTime(now.year, now.month + 1, 1)
        : from.add(const Duration(days: 1));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan'),
        actions: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Harian')),
              ButtonSegment(value: true, label: Text('Bulanan')),
            ],
            selected: {_monthly},
            onSelectionChanged: (s) => setState(() => _monthly = s.first),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder(
        future: Future.wait([
          ref.read(reportRepoProvider).summary(from: from, to: to),
          ref.read(reportRepoProvider).byCashier(from: from, to: to),
        ]),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final summary = snap.data![0] as dynamic;
          final byCashier = snap.data![1] as Map<String, int>;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Total Penjualan', style: Theme.of(context).textTheme.titleMedium),
              Text(formatRp(summary.totalSales),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
              Text('${summary.transactionCount} transaksi'),
              const SizedBox(height: 20),
              Text('Per Metode Bayar', style: Theme.of(context).textTheme.titleLarge),
              for (final e in (summary.byPayment as Map<String, int>).entries)
                ListTile(title: Text(e.key.toUpperCase()), trailing: Text(formatRp(e.value))),
              const SizedBox(height: 12),
              Text('Produk Terlaris', style: Theme.of(context).textTheme.titleLarge),
              for (final p in summary.topProducts)
                ListTile(title: Text(p.name), trailing: Text('${p.qty}')),
              const SizedBox(height: 12),
              Text('Jam Teramai', style: Theme.of(context).textTheme.titleLarge),
              for (final h in summary.busyHours)
                ListTile(title: Text('Jam ${h.hour}:00'), trailing: Text('${h.count} trx')),
              const SizedBox(height: 12),
              Text('Per Kasir', style: Theme.of(context).textTheme.titleLarge),
              for (final e in byCashier.entries)
                ListTile(title: Text(e.key), trailing: Text(formatRp(e.value))),
            ],
          );
        },
      ),
    );
  }
}
