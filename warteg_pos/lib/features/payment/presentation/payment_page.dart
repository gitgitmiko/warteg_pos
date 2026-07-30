import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/currency_format.dart';
import '../../../core/widgets/big_button.dart';
import '../../../core/widgets/responsive_frame.dart';
import '../../../core/utils/responsive.dart';
import '../../../shared/providers.dart';
import '../../pos/data/order_repository.dart';
import '../../pos/presentation/pos_page.dart';

class PaymentPage extends ConsumerStatefulWidget {
  const PaymentPage({super.key});

  @override
  ConsumerState<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends ConsumerState<PaymentPage> {
  String _type = PaymentTypes.cash;
  final _cashCtrl = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final total = ref.read(cartProvider).state.total;
      _cashCtrl.text = '$total';
    });
  }

  @override
  void dispose() {
    _cashCtrl.dispose();
    super.dispose();
  }

  Future<void> _pay() async {
    final cart = ref.read(cartProvider);
    final session = ref.read(sessionProvider);
    if (session.user == null || session.shift == null) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      // Jika dari hold, order held sudah di-cancel saat dibuka.
      final cash = _type == PaymentTypes.cash ? parseRp(_cashCtrl.text) : cart.state.total;
      final result = await ref.read(orderRepoProvider).checkout(
            items: cart.state.items,
            cashier: session.user!,
            shift: session.shift!,
            paymentType: _type,
            cashReceived: cash,
            discount: cart.state.discount,
            applyTax: cart.state.applyTax,
            taxRate: cart.state.taxRate,
            orderMode: cart.state.orderMode,
            tableId: cart.state.tableId,
            tableName: cart.state.tableName,
            customerName: cart.state.customerName,
            customerPhone: cart.state.customerPhone,
            customerAddress: cart.state.customerAddress,
            sync: ref.read(syncQueueProvider),
          );

      final items = await ref.read(orderRepoProvider).itemsOf(result.order.id);
      final bytes = await ref.read(printerServiceProvider).buildReceiptBytes(
            order: result.order,
            items: items,
            payment: result.payment,
          );

      cart.clear();
      ref.invalidate(dashboardStatsProvider);

      if (!mounted) return;

      // Cetak di background agar pembayaran tidak stuck jika printer belum terhubung.
      unawaited(_printReceiptAndKot(ref, result, items, bytes));

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Pembayaran Berhasil'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(result.order.invoice),
              Text('Total ${formatRp(result.order.total)}'),
              if (_type == PaymentTypes.cash) Text('Kembalian ${formatRp(result.payment.changeAmount)}'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await ref.read(printerServiceProvider).printBytes(bytes);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Perintah cetak dikirim ke printer')),
                  );
                }
              },
              child: const Text('Cetak Struk'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.go('/home/dashboard');
              },
              child: const Text('Selesai'),
            ),
            OutlinedButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.go('/pos');
              },
              child: const Text('Transaksi Baru'),
            ),
          ],
        ),
      );
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _printReceiptAndKot(
    WidgetRef ref,
    CheckoutResult result,
    List<OrderItem> items,
    List<int> bytes,
  ) async {
    try {
      await ref.read(printerServiceProvider).printBytes(bytes);
      final kot = await ref.read(printerServiceProvider).buildKotBytes(order: result.order, items: items);
      await ref.read(printerServiceProvider).printBytes(kot);
    } catch (_) {
      // Printer opsional — transaksi tetap tersimpan.
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider).state;
    final cash = parseRp(_cashCtrl.text);
    final change = _type == PaymentTypes.cash ? (cash - cart.total) : 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Pembayaran')),
      body: ResponsiveFrame(
        maxWidth: Responsive.formMaxWidth(context),
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
          Text(formatRp(cart.total),
              style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const Text('Pilih metode pembayaran'),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in [
                PaymentTypes.cash,
                PaymentTypes.qris,
                PaymentTypes.debit,
                PaymentTypes.transfer,
                PaymentTypes.hutang,
              ])
                ChoiceChip(
                  label: Text(t.toUpperCase()),
                  selected: _type == t,
                  onSelected: (_) => setState(() => _type = t),
                ),
            ],
          ),
          if (_type == PaymentTypes.cash) ...[
            const SizedBox(height: 20),
            TextField(
              controller: _cashCtrl,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
              decoration: const InputDecoration(labelText: 'Uang Tunai', prefixText: 'Rp '),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final q in [cart.total, 20000, 50000, 100000])
                  OutlinedButton(
                    onPressed: () => setState(() => _cashCtrl.text = '$q'),
                    child: Text(formatRp(q)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Kembalian ${formatRp(change < 0 ? 0 : change)}',
                style: Theme.of(context).textTheme.headlineSmall),
          ] else ...[
            const SizedBox(height: 20),
            Text('Pembayaran ${_type.toUpperCase()} dicatat offline (tanpa gateway).',
                style: Theme.of(context).textTheme.bodyLarge),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 28),
          BigButton(
            label: _busy ? 'Menyimpan...' : 'Bayar & Simpan',
            icon: Icons.check_circle,
            onPressed: _busy ? null : _pay,
          ),
        ],
        ),
      ),
    );
  }
}
