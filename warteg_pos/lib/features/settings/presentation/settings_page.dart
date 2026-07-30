import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../shared/providers.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        children: [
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
    );
  }
}
