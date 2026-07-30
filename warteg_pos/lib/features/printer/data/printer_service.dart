import 'dart:convert';

import 'dart:async';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:intl/intl.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/currency_format.dart';

class PrinterService {
  String? connectedMac;
  String connectionType = 'bluetooth'; // bluetooth | usb

  Future<bool> isBluetoothEnabled() => PrintBluetoothThermal.bluetoothEnabled;

  Future<List<BluetoothInfo>> pairedDevices() => PrintBluetoothThermal.pairedBluetooths;

  Future<bool> connectBluetooth(String mac) async {
    final ok = await PrintBluetoothThermal.connect(macPrinterAddress: mac);
    if (ok) {
      connectedMac = mac;
      connectionType = 'bluetooth';
    }
    return ok;
  }

  Future<void> disconnect() async {
    await PrintBluetoothThermal.disconnect;
    connectedMac = null;
  }

  /// USB OTG: stub siap dihubungkan ke plugin native / platform channel.
  Future<bool> connectUsbStub(String deviceName) async {
    connectionType = 'usb';
    connectedMac = deviceName;
    return true;
  }

  Future<List<int>> buildReceiptBytes({
    required Order order,
    required List<OrderItem> items,
    required Payment? payment,
    String storeName = AppConstants.storeName,
  }) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);
    final dt = DateFormat('dd/MM/yyyy HH:mm').format(order.paidAt ?? order.createdAt);

    List<int> bytes = [];
    bytes += generator.reset();
    bytes += generator.text(storeName,
        styles: const PosStyles(align: PosAlign.center, bold: true, height: PosTextSize.size2));
    bytes += generator.text('Offline POS', styles: const PosStyles(align: PosAlign.center));
    bytes += generator.hr();
    bytes += generator.text('No: ${order.invoice}');
    bytes += generator.text('Tgl: $dt');
    bytes += generator.text('Kasir: ${order.cashierName}');
    if (order.diningTableName != null) bytes += generator.text('Meja: ${order.diningTableName}');
    if (order.orderMode == OrderModes.delivery) {
      bytes += generator.text('Delivery: ${order.customerName ?? '-'}');
      bytes += generator.text(order.customerAddress ?? '');
    }
    bytes += generator.hr();

    for (final item in items) {
      bytes += generator.text('${item.qty}x ${item.productName}');
      if (item.note != null && item.note!.isNotEmpty) {
        bytes += generator.text('  * ${item.note}');
      }
      final mods = jsonDecode(item.modifiersJson) as List;
      for (final m in mods) {
        bytes += generator.text('  + ${m['name']}');
      }
      bytes += generator.text(formatRp(item.subtotal), styles: const PosStyles(align: PosAlign.right));
    }

    bytes += generator.hr();
    bytes += generator.text('Subtotal ${formatRp(order.subtotal)}');
    if (order.discount > 0) bytes += generator.text('Diskon -${formatRp(order.discount)}');
    if (order.tax > 0) bytes += generator.text('PPN ${formatRp(order.tax)}');
    bytes += generator.text('TOTAL ${formatRp(order.total)}',
        styles: const PosStyles(bold: true, height: PosTextSize.size2));
    if (payment != null) {
      bytes += generator.text('Bayar: ${payment.paymentType.toUpperCase()}');
      if (payment.paymentType == PaymentTypes.cash) {
        bytes += generator.text('Tunai ${formatRp(payment.cashReceived)}');
        bytes += generator.text('Kembali ${formatRp(payment.changeAmount)}');
      }
    }
    bytes += generator.hr();
    bytes += generator.text('QRIS / Non-Tunai dicatat offline',
        styles: const PosStyles(align: PosAlign.center));
    bytes += generator.text('Terima kasih!', styles: const PosStyles(align: PosAlign.center));
    bytes += generator.feed(2);
    bytes += generator.cut();
    bytes += generator.drawer(); // cash drawer kick
    return bytes;
  }

  Future<List<int>> buildKotBytes({
    required Order order,
    required List<OrderItem> items,
  }) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);
    List<int> bytes = [];
    bytes += generator.reset();
    bytes += generator.text('KITCHEN ORDER',
        styles: const PosStyles(align: PosAlign.center, bold: true, height: PosTextSize.size2));
    bytes += generator.text(order.invoice, styles: const PosStyles(align: PosAlign.center));
    bytes += generator.text(order.orderMode.replaceAll('_', ' ').toUpperCase());
    if (order.diningTableName != null) bytes += generator.text('MEJA ${order.diningTableName}');
    bytes += generator.hr();
    for (final item in items) {
      bytes += generator.text('${item.qty}x ${item.productName}',
          styles: const PosStyles(bold: true, height: PosTextSize.size2));
      if (item.note != null) bytes += generator.text('  ${item.note}');
    }
    bytes += generator.feed(2);
    bytes += generator.cut();
    return bytes;
  }

  Future<bool> printBytes(List<int> bytes) async {
    try {
      return await _printBytes(bytes).timeout(
        const Duration(seconds: 5),
        onTimeout: () => false,
      );
    } catch (_) {
      return false;
    }
  }

  Future<bool> _printBytes(List<int> bytes) async {
    if (connectionType == 'usb') {
      return connectedMac != null;
    }
    final connected = await PrintBluetoothThermal.connectionStatus
        .timeout(const Duration(seconds: 3), onTimeout: () => false);
    if (!connected) return false;
    return PrintBluetoothThermal.writeBytes(bytes)
        .timeout(const Duration(seconds: 5), onTimeout: () => false);
  }
}
