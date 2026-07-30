import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../../../shared/providers.dart';

class PrinterPage extends ConsumerStatefulWidget {
  const PrinterPage({super.key});

  @override
  ConsumerState<PrinterPage> createState() => _PrinterPageState();
}

class _PrinterPageState extends ConsumerState<PrinterPage> {
  List<BluetoothInfo> _devices = [];
  bool _loading = false;
  String? _status;

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _status = null;
    });
    try {
      final enabled = await ref.read(printerServiceProvider).isBluetoothEnabled();
      if (!enabled) {
        setState(() => _status = 'Bluetooth belum aktif');
      } else {
        _devices = await ref.read(printerServiceProvider).pairedDevices();
      }
    } catch (e) {
      _status = '$e';
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final printer = ref.watch(printerServiceProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Printer'),
        actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Koneksi: ${printer.connectionType.toUpperCase()}'),
          Text('Device: ${printer.connectedMac ?? '-'}'),
          if (_status != null) Text(_status!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          const SizedBox(height: 12),
          const Text('Bluetooth (paired)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18)),
          if (_loading) const LinearProgressIndicator(),
          for (final d in _devices)
            ListTile(
              title: Text(d.name),
              subtitle: Text(d.macAdress),
              trailing: FilledButton(
                onPressed: () async {
                  final ok = await printer.connectBluetooth(d.macAdress);
                  setState(() => _status = ok ? 'Terhubung ${d.name}' : 'Gagal konek');
                },
                child: const Text('Hubungkan'),
              ),
            ),
          const Divider(),
          ListTile(
            title: const Text('USB OTG (stub)'),
            subtitle: const Text('Siap dihubungkan ke channel native Android'),
            trailing: OutlinedButton(
              onPressed: () async {
                await printer.connectUsbStub('USB-Printer-1');
                setState(() => _status = 'USB stub aktif');
              },
              child: const Text('Pakai USB'),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => printer.disconnect(),
            child: const Text('Putuskan'),
          ),
        ],
      ),
    );
  }
}
