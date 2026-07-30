import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/currency_format.dart';
import '../../../core/widgets/big_button.dart';
import '../../../shared/providers.dart';

class OpenShiftPage extends ConsumerStatefulWidget {
  const OpenShiftPage({super.key});

  @override
  ConsumerState<OpenShiftPage> createState() => _OpenShiftPageState();
}

class _OpenShiftPageState extends ConsumerState<OpenShiftPage> {
  final _modalCtrl = TextEditingController(text: '500000');
  bool _busy = false;

  @override
  void dispose() {
    _modalCtrl.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final user = ref.read(sessionProvider).user;
    if (user == null) return;
    setState(() => _busy = true);
    final modal = parseRp(_modalCtrl.text);
    final shift = await ref.read(shiftRepoProvider).openShift(cashier: user, modal: modal);
    ref.read(sessionProvider).setShift(shift);
    setState(() => _busy = false);
    if (mounted) context.go('/home/dashboard');
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(sessionProvider).user;
    return Scaffold(
      appBar: AppBar(title: const Text('Buka Shift')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Kasir: ${user?.name ?? '-'}', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                const Text('Masukkan modal kas awal sebelum mulai transaksi.'),
                const SizedBox(height: 24),
                TextField(
                  controller: _modalCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Modal Awal',
                    prefixText: 'Rp ',
                  ),
                  style: const TextStyle(fontSize: 22),
                ),
                const Spacer(),
                BigButton(
                  label: _busy ? 'Membuka...' : 'Buka Shift',
                  icon: Icons.play_arrow_rounded,
                  onPressed: _busy ? null : _open,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
