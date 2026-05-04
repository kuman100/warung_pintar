import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/transaction_model.dart';

class PrinterService {
  BlueThermalPrinter bluetooth = BlueThermalPrinter.instance;

  // Helper Format Rupiah
  String formatRupiah(double number) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(number);
  }

  // FUNGSI CETAK VERSI BARU (Menerima TransactionModel)
  Future<void> printReceipt(
    TransactionModel trx,
    double received,
    double change,
  ) async {
    if ((await bluetooth.isConnected) != true) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    String shopName = prefs.getString('shop_name') ?? 'HOME CASHIER';
    String shopAddress = prefs.getString('shop_address') ?? 'Indonesia';

    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);
    List<int> bytes = [];

    // Header
    bytes += generator.text(
      shopName,
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    );
    bytes += generator.text(
      shopAddress,
      styles: const PosStyles(align: PosAlign.center),
    );
    bytes += generator.feed(1);
    bytes += generator.text(
      'Tgl: ${DateFormat('dd/MM/yyyy HH:mm').format(trx.timestamp)}',
    );
    bytes += generator.hr();

    // Items
    for (var item in trx.items) {
      String name = item['name'];
      int qty = item['qty'];
      // Pastikan konversi ke double aman
      double price = (item['price'] as num).toDouble();
      double subtotal = (item['subtotal'] as num).toDouble();

      bytes += generator.text(name, styles: const PosStyles(bold: true));
      bytes += generator.row([
        PosColumn(
          text: '$qty x ${NumberFormat('#,###').format(price)}',
          width: 8,
        ),
        PosColumn(
          text: NumberFormat('#,###').format(subtotal),
          width: 4,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    bytes += generator.hr();

    // Footer Angka
    bytes += generator.row([
      PosColumn(text: 'TOTAL', width: 6, styles: const PosStyles(bold: true)),
      PosColumn(
        text: formatRupiah(trx.totalPrice),
        width: 6,
        styles: const PosStyles(align: PosAlign.right, bold: true),
      ),
    ]);

    bytes += generator.row([
      PosColumn(text: 'Bayar', width: 6),
      PosColumn(
        text: formatRupiah(received),
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);

    bytes += generator.row([
      PosColumn(text: 'Kembali', width: 6),
      PosColumn(
        text: formatRupiah(change),
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);

    bytes += generator.feed(2);
    bytes += generator.text(
      'Terima Kasih',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    );
    bytes += generator.feed(2);

    try {
      await bluetooth.writeBytes(Uint8List.fromList(bytes));
    } catch (e) {
      // ignore print error
    }
  }
}
