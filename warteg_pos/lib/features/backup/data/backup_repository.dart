import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';

class BackupRepository {
  BackupRepository(this._db);

  final AppDatabase _db;

  Future<File> exportEncryptedZip({String? password}) async {
    final pwd = password ?? AppConstants.backupPasswordDefault;
    final docs = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(docs.path, 'backups'));
    if (!await backupDir.exists()) await backupDir.create(recursive: true);

    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final outFile = File(p.join(backupDir.path, 'warteg_backup_$stamp.zip.aes'));

    // Export lightweight JSON snapshot (lebih portabel daripada raw sqlite path).
    final categories = await _db.select(_db.categories).get();
    final products = await _db.select(_db.products).get();
    final orders = await _db.select(_db.orders).get();
    final items = await _db.select(_db.orderItems).get();
    final payments = await _db.select(_db.payments).get();
    final users = await _db.select(_db.users).get();
    final shifts = await _db.select(_db.shifts).get();
    final tables = await _db.select(_db.restaurantTables).get();

    final payload = jsonEncode({
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'categories': categories.map((e) => e.toJson()).toList(),
      'products': products.map((e) => e.toJson()).toList(),
      'orders': orders.map((e) => e.toJson()).toList(),
      'orderItems': items.map((e) => e.toJson()).toList(),
      'payments': payments.map((e) => e.toJson()).toList(),
      'users': users.map((e) => e.toJson()).toList(),
      'shifts': shifts.map((e) => e.toJson()).toList(),
      'tables': tables.map((e) => e.toJson()).toList(),
    });

    final archive = Archive();
    final bytes = utf8.encode(payload);
    archive.addFile(ArchiveFile('snapshot.json', bytes.length, bytes));
    final zipBytes = ZipEncoder().encode(archive);
    final key = enc.Key.fromUtf8(_padKey(pwd));
    final iv = enc.IV.fromSecureRandom(16);
    final encrypter = enc.Encrypter(enc.AES(key));
    final encrypted = encrypter.encryptBytes(zipBytes, iv: iv);

    final out = BytesBuilder();
    out.add(iv.bytes);
    out.add(encrypted.bytes);
    await outFile.writeAsBytes(out.toBytes(), flush: true);
    return outFile;
  }

  Future<Map<String, dynamic>> importEncryptedZip(File file, {String? password}) async {
    final pwd = password ?? AppConstants.backupPasswordDefault;
    final raw = await file.readAsBytes();
    if (raw.length < 17) throw StateError('File backup tidak valid');

    final iv = enc.IV(Uint8List.fromList(raw.sublist(0, 16)));
    final cipher = enc.Encrypted(Uint8List.fromList(raw.sublist(16)));
    final key = enc.Key.fromUtf8(_padKey(pwd));
    final encrypter = enc.Encrypter(enc.AES(key));
    final zipBytes = encrypter.decryptBytes(cipher, iv: iv);

    final archive = ZipDecoder().decodeBytes(zipBytes);
    final snapshot = archive.findFile('snapshot.json');
    if (snapshot == null) throw StateError('snapshot.json tidak ditemukan');
    final json = jsonDecode(utf8.decode(snapshot.content as List<int>)) as Map<String, dynamic>;
    return json;
  }

  String _padKey(String password) {
    final raw = password.padRight(32, '0');
    return raw.substring(0, 32);
  }

  Future<List<File>> listBackups() async {
    final docs = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(docs.path, 'backups'));
    if (!await backupDir.exists()) return [];
    final files = await backupDir
        .list()
        .where((e) => e is File && e.path.endsWith('.aes'))
        .cast<File>()
        .toList();
    files.sort((a, b) => b.path.compareTo(a.path));
    return files;
  }
}
