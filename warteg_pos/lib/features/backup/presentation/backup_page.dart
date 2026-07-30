import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../shared/providers.dart';

class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});

  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends ConsumerState<BackupPage> {
  String? _message;
  bool _busy = false;

  Future<void> _export() async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final file = await ref.read(backupRepoProvider).exportEncryptedZip();
      setState(() => _message = 'Backup tersimpan:\n${file.path}');
    } catch (e) {
      setState(() => _message = '$e');
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _list() async {
    final files = await ref.read(backupRepoProvider).listBackups();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Daftar Backup'),
        content: SizedBox(
          width: 420,
          child: files.isEmpty
              ? const Text('Belum ada backup')
              : ListView(
                  shrinkWrap: true,
                  children: [
                    for (final f in files)
                      ListTile(
                        title: Text(f.path.split(RegExp(r'[\\/]')).last),
                        onTap: () async {
                          try {
                            final json = await ref.read(backupRepoProvider).importEncryptedZip(f);
                            if (ctx.mounted) {
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Backup valid v${json['version']} · ${json['exportedAt']}',
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
                            }
                          }
                        },
                      ),
                  ],
                ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Backup')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Backup lokal: snapshot JSON di-ZIP lalu dienkripsi AES. '
              'Tidak membutuhkan internet.',
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _busy ? null : _export,
              icon: const Icon(Icons.cloud_upload_outlined),
              label: Text(_busy ? 'Mengekspor...' : 'Export Encrypted Backup'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _list,
              icon: const Icon(Icons.folder_open),
              label: const Text('Lihat / Validasi Import'),
            ),
            const SizedBox(height: 20),
            if (_message != null) SelectableText(_message!),
          ],
        ),
      ),
    );
  }
}
