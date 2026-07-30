import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/currency_format.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/widgets/big_button.dart';
import '../../../shared/providers.dart';
import '../data/order_repository.dart';
import 'cart_controller.dart';

final cartProvider = ChangeNotifierProvider<CartNotifier>((ref) => CartNotifier());

class PosPage extends ConsumerStatefulWidget {
  const PosPage({super.key});

  @override
  ConsumerState<PosPage> createState() => _PosPageState();
}

class _PosPageState extends ConsumerState<PosPage> {
  int? _categoryId;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadTaxSettings());
  }

  Future<void> _loadTaxSettings() async {
    final settings = await ref.read(settingsRepoProvider).taxSettings();
    ref.read(cartProvider).loadTaxSettings(enabled: settings.enabled, rate: settings.rate);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _addProduct(Product product) async {
    final mods = await ref.read(catalogRepoProvider).modifiersFor(product.id);
    List<CartModifier> selected = [];
    String? note;

    if (mods.isNotEmpty) {
      final chosen = <int>{};
      final noteCtrl = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            title: Text(product.name),
            content: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final m in mods)
                    CheckboxListTile(
                      value: chosen.contains(m.id),
                      title: Text('${m.name} (+${formatRp(m.price)})'),
                      onChanged: (v) => setLocal(() {
                        if (v == true) {
                          chosen.add(m.id);
                        } else {
                          chosen.remove(m.id);
                        }
                      }),
                    ),
                  TextField(
                    controller: noteCtrl,
                    decoration: const InputDecoration(labelText: 'Catatan (Pedas/Tidak Pedas)'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Tambah')),
            ],
          ),
        ),
      );
      if (ok != true) return;
      selected = mods.where((m) => chosen.contains(m.id)).map((m) => CartModifier(name: m.name, price: m.price)).toList();
      note = noteCtrl.text.trim().isEmpty ? null : noteCtrl.text.trim();
    }

    ref.read(cartProvider).addProduct(
          productId: product.id,
          name: product.name,
          price: product.price,
          modifiers: selected,
          note: note,
        );
  }

  Future<void> _showModeSheet() async {
    final cart = ref.read(cartProvider);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.takeout_dining),
              title: const Text('Take Away'),
              onTap: () {
                cart.setMode(OrderModes.takeAway);
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.table_restaurant),
              title: const Text('Dine In'),
              onTap: () async {
                Navigator.pop(ctx);
                await _pickTable();
              },
            ),
            ListTile(
              leading: const Icon(Icons.delivery_dining),
              title: const Text('Delivery'),
              onTap: () async {
                Navigator.pop(ctx);
                await _deliveryForm();
              },
            ),
            ListTile(
              leading: const Icon(Icons.pause_circle),
              title: const Text('Hold Order'),
              onTap: () async {
                Navigator.pop(ctx);
                await _holdOrder();
              },
            ),
            ListTile(
              leading: const Icon(Icons.playlist_add_check),
              title: const Text('Buka Hold'),
              onTap: () async {
                Navigator.pop(ctx);
                await _openHeld();
              },
            ),
            ListTile(
              leading: const Icon(Icons.call_split),
              title: const Text('Split Bill'),
              onTap: () {
                Navigator.pop(ctx);
                _splitBill();
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickTable() async {
    final tables = await ref.read(catalogRepoProvider).tables();
    if (!mounted) return;
    final selected = await showDialog<RestaurantTable>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pilih Meja'),
        content: SizedBox(
          width: 420,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in tables)
                ChoiceChip(
                  label: Text('${t.name}\n${t.status == TableStatus.empty ? 'Kosong' : 'Terisi'}'),
                  selected: false,
                  selectedColor: Colors.green,
                  backgroundColor: t.status == TableStatus.empty ? Colors.green.shade100 : Colors.red.shade100,
                  onSelected: (_) => Navigator.pop(ctx, t),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected != null) {
      ref.read(cartProvider).setTable(selected.id, selected.name);
      await ref.read(catalogRepoProvider).setTableStatus(selected.id, TableStatus.occupied);
    }
  }

  Future<void> _deliveryForm() async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final address = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delivery'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama')),
            TextField(controller: phone, decoration: const InputDecoration(labelText: 'No HP')),
            TextField(controller: address, decoration: const InputDecoration(labelText: 'Alamat')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('OK')),
        ],
      ),
    );
    if (ok == true) {
      ref.read(cartProvider).setDelivery(name: name.text, phone: phone.text, address: address.text);
    }
  }

  Future<void> _holdOrder() async {
    final cart = ref.read(cartProvider);
    if (cart.state.items.isEmpty) return;
    final label = TextEditingController(text: cart.state.tableName ?? 'Hold');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hold Order'),
        content: TextField(controller: label, decoration: const InputDecoration(labelText: 'Label (Meja/Nama)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok != true) return;
    final session = ref.read(sessionProvider);
    await ref.read(orderRepoProvider).holdOrder(
          items: cart.state.items,
          cashier: session.user!,
          shift: session.shift!,
          holdLabel: label.text,
          orderMode: cart.state.orderMode,
          tableId: cart.state.tableId,
          tableName: cart.state.tableName,
          discount: cart.state.discount,
          applyTax: cart.state.applyTax,
          taxRate: cart.state.taxRate,
        );
    cart.clear();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Order di-hold')));
    }
  }

  Future<void> _openHeld() async {
    final held = await ref.read(orderRepoProvider).heldOrders();
    if (!mounted) return;
    final order = await showDialog<Order>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hold Orders'),
        content: SizedBox(
          width: 400,
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final o in held)
                ListTile(
                  title: Text(o.holdLabel ?? o.invoice),
                  subtitle: Text(formatRp(o.total)),
                  onTap: () => Navigator.pop(ctx, o),
                ),
            ],
          ),
        ),
      ),
    );
    if (order == null) return;
    final items = await ref.read(orderRepoProvider).cartFromHeld(order.id);
    ref.read(cartProvider).loadHeld(
          orderId: order.id,
          items: items,
          orderMode: order.orderMode,
          tableId: order.tableId,
          tableName: order.diningTableName,
          discount: order.discount,
        );
    await ref.read(orderRepoProvider).cancelHeld(order.id);
  }

  void _splitBill() {
    final cart = ref.read(cartProvider);
    if (cart.state.items.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Split Bill'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < cart.state.items.length; i++)
                Row(
                  children: [
                    Expanded(child: Text(cart.state.items[i].name)),
                    DropdownButton<int>(
                      value: cart.state.items[i].splitGroup,
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('Bill A')),
                        DropdownMenuItem(value: 1, child: Text('Bill B')),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        cart.setSplitGroup(i, v);
                        (ctx as Element).markNeedsBuild();
                      },
                    ),
                  ],
                ),
            ],
          ),
        ),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
  }

  Widget _categoryPane(List<Category> cats) {
    return ListView(
      children: [
        ListTile(
          selected: _categoryId == null,
          title: const Text('Semua', style: TextStyle(fontSize: 18)),
          onTap: () => setState(() => _categoryId = null),
        ),
        for (final c in cats)
          ListTile(
            selected: _categoryId == c.id,
            title: Text(c.name, style: const TextStyle(fontSize: 18)),
            onTap: () => setState(() => _categoryId = c.id),
          ),
      ],
    );
  }

  Widget _productPane(List<Product> products, CartState cart) {
    final tileExtent = Responsive.productTileExtent(context);
    return GridView.builder(
      padding: EdgeInsets.all(context.pagePadding * 0.75),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: tileExtent,
        childAspectRatio: context.isExpandedLayout ? 1.1 : 1.05,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: products.length,
      itemBuilder: (_, i) {
        final p = products[i];
        final qty = cart.items
            .where((item) => item.productId == p.id)
            .fold(0, (sum, item) => sum + item.qty);
        return Material(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _addProduct(p),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          p.name,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        formatRp(p.price),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text('Stok ${p.stock}', style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                if (qty > 0)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: CircleAvatar(
                      radius: 14,
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      child: Text(
                        '$qty',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _cartItemTile(int index, CartItem item) {
    final subtitle = [
      if (item.modifiers.isNotEmpty) item.modifiers.map((m) => m.name).join(', '),
      if (item.note != null) item.note!,
      if (item.splitGroup > 0) 'Bill ${item.splitGroup == 0 ? 'A' : 'B'}',
    ].where((e) => e.isNotEmpty).join(' · ');

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  formatRp(item.lineTotal),
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                _qtyButton(
                  icon: Icons.remove,
                  onPressed: () => ref.read(cartProvider).updateQty(index, item.qty - 1),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '${item.qty}',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                ),
                _qtyButton(
                  icon: Icons.add,
                  onPressed: () => ref.read(cartProvider).updateQty(index, item.qty + 1),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _qtyButton({required IconData icon, required VoidCallback onPressed}) {
    return Material(
      color: Theme.of(context).colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: AppConstants.minTouchTarget,
          height: AppConstants.minTouchTarget,
          child: Icon(icon, size: 22),
        ),
      ),
    );
  }

  Future<void> _openCartSheet() async {
    if (ref.read(cartProvider).state.items.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Consumer(
        builder: (context, ref, _) {
          final cart = ref.watch(cartProvider).state;
          if (cart.items.isEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (Navigator.canPop(ctx)) Navigator.pop(ctx);
            });
            return const SizedBox.shrink();
          }

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            minChildSize: 0.45,
            maxChildSize: 0.92,
            builder: (_, scrollCtrl) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Row(
                    children: [
                      Text('Keranjang (${cart.items.length} item)', style: Theme.of(context).textTheme.titleLarge),
                      const Spacer(),
                      IconButton(
                        onPressed: () {
                          ref.read(cartProvider).clear();
                          Navigator.pop(ctx);
                        },
                        icon: const Icon(Icons.delete_sweep_outlined),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: scrollCtrl,
                    itemCount: cart.items.length,
                    itemBuilder: (_, i) => _cartItemTile(i, cart.items[i]),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + MediaQuery.paddingOf(context).bottom),
                  child: Column(
                    children: [
                      _row('TOTAL', formatRp(cart.total), bold: true),
                      const SizedBox(height: 10),
                      BigButton(
                        label: 'Bayar',
                        icon: Icons.payments,
                        onPressed: () {
                          Navigator.pop(ctx);
                          context.push('/payment');
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _mobileCartBar(CartState cart) {
    final itemCount = cart.items.fold<int>(0, (s, i) => s + i.qty);
    return Material(
      elevation: 10,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: _openCartSheet,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('$itemCount item dipilih', style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(formatRp(cart.total), style: Theme.of(context).textTheme.titleMedium),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _openCartSheet,
                icon: const Icon(Icons.shopping_cart_outlined),
                label: const Text('Keranjang'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () => context.push('/payment'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(88, AppConstants.minTouchTarget),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                child: const Text('Bayar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cartPane(CartState cart) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${cart.orderMode.replaceAll('_', ' ').toUpperCase()}'
                  '${cart.tableName == null ? '' : ' · ${cart.tableName}'}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(onPressed: _showModeSheet, icon: const Icon(Icons.more_horiz)),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: cart.items.length,
            itemBuilder: (_, i) => _cartItemTile(i, cart.items[i]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              _row('Subtotal', formatRp(cart.subtotal)),
              Row(
                children: [
                  const Expanded(child: Text('Diskon')),
                  SizedBox(
                    width: 120,
                    child: TextField(
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(isDense: true, hintText: '0'),
                      onChanged: (v) => ref.read(cartProvider).setDiscount(parseRp(v)),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        'PPN (${(cart.taxRate * 100).toStringAsFixed(0)}%)',
                        style: const TextStyle(fontSize: 16),
                      ),
                      value: cart.applyTax,
                      onChanged: (v) => ref.read(cartProvider).setApplyTax(v),
                    ),
                  ),
                  Text(formatRp(cart.tax), style: const TextStyle(fontSize: 16)),
                ],
              ),
              _row('TOTAL', formatRp(cart.total), bold: true),
              const SizedBox(height: 8),
              BigButton(
                label: 'Bayar',
                icon: Icons.payments,
                onPressed: cart.items.isEmpty ? null : () => context.push('/payment'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _categoryChips(List<Category> cats) {
    return SizedBox(
      height: context.isPhoneLayout ? 56 : 60,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: context.pagePadding * 0.75, vertical: 6),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('Semua'),
              selected: _categoryId == null,
              onSelected: (_) => setState(() => _categoryId = null),
            ),
          ),
          for (final c in cats)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(c.name),
                selected: _categoryId == c.id,
                onSelected: (_) => setState(() => _categoryId = c.id),
              ),
            ),
        ],
      ),
    );
  }

  Widget _phoneBody(List<Category> cats, List<Product> products, CartState cart) {
    return Column(
      children: [
        _categoryChips(cats),
        Expanded(child: _productPane(products, cart)),
        if (cart.items.isNotEmpty) _mobileCartBar(cart),
      ],
    );
  }

  Widget _tabletBody(List<Category> cats, List<Product> products, CartState cart) {
    return Column(
      children: [
        _categoryChips(cats),
        Expanded(
          child: Row(
            children: [
              Expanded(child: _productPane(products, cart)),
              const VerticalDivider(width: 1),
              SizedBox(width: Responsive.cartPaneWidth(context), child: _cartPane(cart)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _expandedBody(List<Category> cats, List<Product> products, CartState cart) {
    return Row(
      children: [
        SizedBox(width: Responsive.categoryPaneWidth(context), child: _categoryPane(cats)),
        const VerticalDivider(width: 1),
        Expanded(flex: 3, child: _productPane(products, cart)),
        const VerticalDivider(width: 1),
        SizedBox(width: Responsive.cartPaneWidth(context), child: _cartPane(cart)),
      ],
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style = TextStyle(fontSize: bold ? 20 : 16, fontWeight: bold ? FontWeight.w800 : FontWeight.w500);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(taxSettingsProvider, (prev, next) {
      next.whenData((settings) {
        ref.read(cartProvider).loadTaxSettings(enabled: settings.enabled, rate: settings.rate);
      });
    });

    final cats = ref.watch(categoriesProvider).valueOrNull ?? [];
    final products = ref.watch(productsProvider((categoryId: _categoryId, query: _search.text))).valueOrNull ?? [];
    final cart = ref.watch(cartProvider).state;
    final layout = context.screenLayout;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kasir POS'),
        actions: [
          IconButton(onPressed: _showModeSheet, icon: const Icon(Icons.tune)),
          IconButton(onPressed: () => ref.read(cartProvider).clear(), icon: const Icon(Icons.delete_sweep_outlined)),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(context.pagePadding * 0.75, 8, context.pagePadding * 0.75, 0),
            child: TextField(
              controller: _search,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Cari menu'),
              onChanged: (_) => setState(() {}),
            ),
          ),
          Expanded(
            child: switch (layout) {
              ScreenLayout.phone => _phoneBody(cats, products, cart),
              ScreenLayout.tablet => _tabletBody(cats, products, cart),
              ScreenLayout.expanded => _expandedBody(cats, products, cart),
            },
          ),
        ],
      ),
    );
  }
}
