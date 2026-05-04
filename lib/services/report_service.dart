import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart'; // Hapus 'hide Border' jika tidak error, atau biarkan
import 'package:intl/intl.dart';
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';

class ReportService {
  Future<void> exportToExcel(
    List<QueryDocumentSnapshot> docs,
    DateTimeRange range,
  ) async {
    var excel = Excel.createExcel();
    Sheet sheetObject = excel['Laporan Penjualan'];
    excel.delete('Sheet1'); // Hapus sheet default

    // Header Style
    CellStyle headerStyle = CellStyle(
      bold: true,
      horizontalAlign: HorizontalAlign.Center,
      backgroundColorHex: ExcelColor.fromHexString("#CCCCCC"),
    );

    // Header
    List<String> headers = [
      'No',
      'Tanggal',
      'Jam',
      'Total Belanja',
      'Profit',
      'Item',
    ];
    sheetObject.appendRow(headers.map((e) => TextCellValue(e)).toList());

    // Isi Data
    int i = 1;
    for (var doc in docs) {
      var data = doc.data() as Map<String, dynamic>;
      DateTime date = (data['timestamp'] as Timestamp).toDate();
      String itemsStr = (data['items'] as List)
          .map((e) => "${e['name']} (${e['qty']})")
          .join(", ");

      List<CellValue> row = [
        IntCellValue(i),
        TextCellValue(DateFormat('dd/MM/yyyy').format(date)),
        TextCellValue(DateFormat('HH:mm').format(date)),
        DoubleCellValue((data['total_price'] as num).toDouble()),
        DoubleCellValue((data['total_profit'] as num?)?.toDouble() ?? 0),
        TextCellValue(itemsStr),
      ];
      sheetObject.appendRow(row);
      i++;
    }

    // Simpan File
    var fileBytes = excel.save();
    var directory = await getApplicationDocumentsDirectory();

    String fileName =
        "Laporan_${DateFormat('ddMMyyyy').format(range.start)}_${DateFormat('ddMMyyyy').format(range.end)}.xlsx";
    File file = File('${directory.path}/$fileName')
      ..createSync(recursive: true)
      ..writeAsBytesSync(fileBytes!);

    // Buka File Otomatis
    OpenFile.open(file.path);
  }
}
