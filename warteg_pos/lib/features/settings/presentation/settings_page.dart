import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/responsive_frame.dart';
import '../../../shared/providers.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  final _taxRateCtrl = TextEditingController();
  bool _taxEnabled = true;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _taxRateCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final settings = await ref.read(settingsRepoProvider).taxSettings();
    if (!mounted) return;
    setState(() {
      _taxEnabled = settings.enabled;
      _taxRateCtrl.text = (settings.rate * 100).toStringAsFixed(0);
      _loading = false;
    });
  }

  Future<void> _saveTaxSettings() async {
    final parsed = double.tryParse(_taxRateCtrl.text.replaceAll(',', '.'));
    if (parsed == null || parsed < 0 || parsed > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tarif PPN harus antara 0–100%')),
      );
      return;
    }

    setState(() => _saving = true);
    final repo = ref.read(settingsRepoProvider);
    await repo.setTaxEnabled(_taxEnabled);
    await repo.setTaxRate(parsed / 100);
    ref.invalidate(taxSettingsProvider);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pengaturan PPN disimpan')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);

    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ResponsiveFrame(
        child: ListView(
          children: [
          const ListTile(
            title: Text('PPN / Pajak', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text('Atur apakah transaksi dikenakan PPN'),
          ),
          SwitchListTile(
            title: const Text('Aktifkan PPN'),
            subtitle: Text(_taxEnabled ? 'PPN dihitung di setiap transaksi' : 'Transaksi tanpa PPN'),
            value: _taxEnabled,
            onChanged: (v) => setState(() => _taxEnabled = v),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _taxRateCtrl,
              enabled: _taxEnabled,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Tarif PPN (%)',
                hintText: '11',
                suffixText: '%',
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              onPressed: _saving ? null : _saveTaxSettings,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save),
              label: Text(_saving ? 'Menyimpan...' : 'Simpan PPN'),
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.print),
            title: const Text('Printer Bluetooth / USB'),
            onTap: () => context.go('/home/printer'),
          ),
          ListTile(
            leading: const Icon(Icons.backup),
            title: const Text('Backup & Restore'),
            onTap: () => context.go('/home/backup'),
          ),
          ListTile(
            leading: const Icon(Icons.sync),
            title: const Text('Antrian Sync (offline)'),
            subtitle: const Text('Siap dikirim ke cloud ketika online'),
            onTap: () async {
              final pending = await ref.read(syncQueueProvider).pending();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('${pending.length} item menunggu sync')),
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.person),
            title: Text(session.user?.name ?? '-'),
            subtitle: Text('Role: ${session.user?.role ?? '-'}'),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Keluar'),
            onTap: () {
              session.clear();
              context.go('/login');
            },
          ),
        ],
        ),
      ),
    );
  }
}
