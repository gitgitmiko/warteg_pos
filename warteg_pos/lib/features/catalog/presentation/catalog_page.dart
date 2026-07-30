import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/database/app_database.dart';
import '../../../core/utils/currency_format.dart';
import '../../../shared/providers.dart';

class CatalogPage extends ConsumerStatefulWidget {
  const CatalogPage({super.key});

  @override
  ConsumerState<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends ConsumerState<CatalogPage> with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _editProduct([Product? product]) async {
    final name = TextEditingController(text: product?.name ?? '');
    final price = TextEditingController(text: product?.price.toString() ?? '');
    final stock = TextEditingController(text: product?.stock.toString() ?? '0');
    final barcode = TextEditingController(text: product?.barcode ?? '');
    final categories = await ref.read(catalogRepoProvider).allCategories();
    int? categoryId = product?.categoryId ?? (categories.isNotEmpty ? categories.first.id : null);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(product == null ? 'Tambah Produk' : 'Edit Produk'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama')),
                const SizedBox(height: 8),
                TextField(controller: price, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga')),
                const SizedBox(height: 8),
                TextField(controller: stock, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stok')),
                const SizedBox(height: 8),
                TextField(controller: barcode, decoration: const InputDecoration(labelText: 'Barcode')),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: categoryId,
                  items: [
                    for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) => setLocal(() => categoryId = v),
                  decoration: const InputDecoration(labelText: 'Kategori'),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final code = await Navigator.of(context).push<String>(
                      MaterialPageRoute(builder: (_) => const _BarcodeScanPage()),
                    );
                    if (code != null) barcode.text = code;
                  },
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Scan Barcode'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );

    if (ok != true) return;
    await ref.read(catalogRepoProvider).upsertProduct(
          id: product?.id,
          name: name.text.trim(),
          price: parseRp(price.text),
          stock: int.tryParse(stock.text) ?? 0,
          barcode: barcode.text.trim().isEmpty ? null : barcode.text.trim(),
          categoryId: categoryId,
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Produk disimpan')));
    }
  }

  Future<void> _editCategory([Category? category]) async {
    final name = TextEditingController(text: category?.name ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(category == null ? 'Tambah Kategori' : 'Edit Kategori'),
        content: TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    await ref.read(catalogRepoProvider).upsertCategory(id: category?.id, name: name.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoriesProvider);
    final products = ref.watch(productsProvider((categoryId: null, query: _search.text)));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Master Produk'),
        bottom: TabBar(controller: _tabs, tabs: const [
          Tab(text: 'Produk'),
          Tab(text: 'Kategori'),
        ]),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: () async {
              final code = await Navigator.of(context).push<String>(
                MaterialPageRoute(builder: (_) => const _BarcodeScanPage()),
              );
              if (code == null) return;
              final p = await ref.read(catalogRepoProvider).byBarcode(code);
              if (!mounted) return;
              if (p == null) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Barcode $code tidak ditemukan')));
              } else {
                _editProduct(p);
              }
            },
          ),
          IconButton(
            tooltip: 'Tambah',
            icon: const Icon(Icons.add),
            onPressed: () {
              if (_tabs.index == 0) {
                _editProduct();
              } else {
                _editCategory();
              }
            },
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  controller: _search,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Cari produk / barcode',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              Expanded(
                child: products.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('$e')),
                  data: (list) => ListView.separated(
                    padding: const EdgeInsets.only(bottom: 88),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (_, i) {
                      final p = list[i];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        title: Text(p.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                        subtitle: Text('${formatRp(p.price)} · Stok ${p.stock}${p.barcode == null ? '' : ' · ${p.barcode}'}'),
                        trailing: IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => _editProduct(p),
                        ),
                        onLongPress: () async {
                          await ref.read(catalogRepoProvider).deactivateProduct(p.id);
                        },
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          cats.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('$e')),
            data: (list) => ListView.separated(
              padding: const EdgeInsets.only(bottom: 88),
              itemCount: list.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final c = list[i];
                return ListTile(
                  title: Text(c.name, style: const TextStyle(fontSize: 18)),
                  trailing: IconButton(icon: const Icon(Icons.edit), onPressed: () => _editCategory(c)),
                  onLongPress: () => ref.read(catalogRepoProvider).deactivateCategory(c.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BarcodeScanPage extends StatefulWidget {
  const _BarcodeScanPage();

  @override
  State<_BarcodeScanPage> createState() => _BarcodeScanPageState();
}

class _BarcodeScanPageState extends State<_BarcodeScanPage> {
  bool _done = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Barcode')),
      body: MobileScanner(
        onDetect: (capture) {
          if (_done) return;
          final code = capture.barcodes.firstOrNull?.rawValue;
          if (code == null) return;
          _done = true;
          Navigator.pop(context, code);
        },
      ),
    );
  }
}
