import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../theme/app_theme.dart';
import '../models/transaction_model.dart';
import '../services/printer_service.dart';
import '../services/transaction_service.dart';
import '../widgets/sales_chart.dart'; // Pastikan widget grafik sudah ada

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final PrinterService _printerService = PrinterService();
  final TransactionService _trxService = TransactionService();

  DateTimeRange? _selectedDateRange;

  // Data Grafik (Senin - Minggu)
  Map<int, double> _chartData = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0};

  @override
  void initState() {
    super.initState();
    // Default Filter: Hari Ini (Supaya langsung relevan saat dibuka)
    DateTime now = DateTime.now();
    _selectedDateRange = DateTimeRange(
      start: DateTime(now.year, now.month, now.day),
      end: DateTime(now.year, now.month, now.day, 23, 59, 59),
    );
  }

  String formatRupiah(double val) => NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  ).format(val);
  String formatDate(DateTime date) =>
      DateFormat('dd MMM yyyy, HH:mm').format(date);

  Future<void> _pickDateRange() async {
    DateTimeRange? newRange = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: _selectedDateRange,
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(primary: AppTheme.primary),
        ),
        child: child!,
      ),
    );

    if (newRange != null) {
      setState(() {
        // Set waktu agar mencakup jam 00:00 sampai 23:59 di range yang dipilih
        _selectedDateRange = DateTimeRange(
          start: DateTime(
            newRange.start.year,
            newRange.start.month,
            newRange.start.day,
          ),
          end: DateTime(
            newRange.end.year,
            newRange.end.month,
            newRange.end.day,
            23,
            59,
            59,
          ),
        );
      });
    }
  }

  // --- LOGIKA BARU: GRAFIK MENGIKUTI FILTER ---
  void _processChartData(List<QueryDocumentSnapshot> docs) {
    // Reset data grafik setiap kali filter berubah
    Map<int, double> tempData = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0};

    for (var doc in docs) {
      DateTime date = (doc['timestamp'] as Timestamp).toDate();
      int weekday = date.weekday; // 1=Senin, 7=Minggu

      // Akumulasi total per hari (Senin, Selasa, dst)
      tempData[weekday] =
          (tempData[weekday] ?? 0) + (doc['total_price'] as num).toDouble();
    }

    // Update chart data
    // Kita tidak perlu setState di sini karena fungsi ini dipanggil di dalam build method
    // sebelum widget grafik dirender.
    _chartData = tempData;
  }

  // --- FITUR CETAK ULANG (REPRINT) ---
  Future<void> _reprint(DocumentSnapshot doc) async {
    try {
      var data = doc.data() as Map<String, dynamic>;

      // Buat ulang objek TransactionModel dari data Firebase
      TransactionModel trx = TransactionModel(
        id: doc.id,
        items: List<Map<String, dynamic>>.from(data['items']),
        totalPrice: (data['total_price'] as num).toDouble(),
        totalProfit: (data['total_profit'] as num?)?.toDouble() ?? 0,
        timestamp: (data['timestamp'] as Timestamp).toDate(),
      );

      // Cetak Struk (Asumsi Uang Pas karena data bayar tidak disimpan)
      await _printerService.printReceipt(trx, trx.totalPrice, 0);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Sedang mencetak ulang..."),
          backgroundColor: AppTheme.success,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Gagal print: $e"),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text(
          "Laporan Penjualan",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0,
        actions: [
          // Indikator Tanggal yang Dipilih
          Center(
            child: InkWell(
              onTap: _pickDateRange,
              child: Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.primary.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_month,
                      size: 16,
                      color: AppTheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _selectedDateRange == null
                          ? "Semua Waktu"
                          : "${DateFormat('dd MMM').format(_selectedDateRange!.start)} - ${DateFormat('dd MMM').format(_selectedDateRange!.end)}",
                      style: const TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _trxService.getTransactionsStream(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());

          var allDocs = snapshot.data!.docs;

          // 1. FILTER DATA (Sesuai Tanggal Pilihan)
          var filteredDocs = allDocs.where((doc) {
            DateTime date = (doc['timestamp'] as Timestamp).toDate();
            if (_selectedDateRange == null) return true;
            return date.isAfter(_selectedDateRange!.start) &&
                date.isBefore(_selectedDateRange!.end);
          }).toList();

          // 2. OLAH DATA UNTUK GRAFIK (Dari data yang sudah difilter)
          _processChartData(filteredDocs);

          // 3. HITUNG RINGKASAN
          double totalOmzet = 0;
          double totalProfit = 0;
          for (var doc in filteredDocs) {
            var d = doc.data() as Map<String, dynamic>;
            totalOmzet += (d['total_price'] as num).toDouble();
            totalProfit += (d['total_profit'] as num?)?.toDouble() ?? 0;
          }

          return Column(
            children: [
              // BAGIAN ATAS: GRAFIK & RINGKASAN
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Grafik
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Analisa Hari Sibuk (Berdasarkan Filter)",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 140,
                      child: filteredDocs.isEmpty
                          ? Center(
                              child: Text(
                                "Tidak ada data di tanggal ini",
                                style: TextStyle(color: Colors.grey.shade400),
                              ),
                            )
                          : SalesChart(weeklyData: _chartData),
                    ),
                    const SizedBox(height: 15),
                    // Kotak Ringkasan
                    Row(
                      children: [
                        _summaryBox(
                          "Total Omzet",
                          formatRupiah(totalOmzet),
                          AppTheme.primary,
                          Icons.payments,
                        ),
                        const SizedBox(width: 10),
                        _summaryBox(
                          "Total Profit",
                          formatRupiah(totalProfit),
                          AppTheme.success,
                          Icons.trending_up,
                        ),
                        const SizedBox(width: 10),
                        _summaryBox(
                          "Transaksi",
                          "${filteredDocs.length} Trx",
                          Colors.orange,
                          Icons.receipt_long,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // BAGIAN BAWAH: LIST TRANSAKSI
              Expanded(
                child: filteredDocs.isEmpty
                    ? const Center(child: Text("Belum ada penjualan."))
                    : ListView.builder(
                        padding: const EdgeInsets.only(top: 10, bottom: 20),
                        itemCount: filteredDocs.length,
                        itemBuilder: (context, index) {
                          var doc = filteredDocs[index];
                          var data = doc.data() as Map<String, dynamic>;
                          DateTime date = (data['timestamp'] as Timestamp)
                              .toDate();

                          return Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            elevation: 0,
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                              side: BorderSide(color: Colors.grey.shade200),
                            ),
                            child: ExpansionTile(
                              tilePadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 4,
                              ),
                              leading: Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.primary.withValues(
                                    alpha: 0.1,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.receipt_outlined,
                                  color: AppTheme.primary,
                                  size: 20,
                                ),
                              ),
                              title: Text(
                                formatRupiah(
                                  (data['total_price'] as num).toDouble(),
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                formatDate(date),
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    border: Border(
                                      top: BorderSide(
                                        color: Colors.grey.shade200,
                                      ),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Daftar Item
                                      const Text(
                                        "Rincian Pesanan:",
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      ...(data['items'] as List).map(
                                        (item) => Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 4,
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                "${item['qty']}x ${item['name']}",
                                                style: const TextStyle(
                                                  fontSize: 13,
                                                ),
                                              ),
                                              Text(
                                                formatRupiah(
                                                  (item['subtotal'] as num)
                                                      .toDouble(),
                                                ),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const Divider(height: 20),

                                      // Tombol Aksi (Print & Hapus)
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          // TOMBOL CETAK ULANG (FITUR BARU)
                                          OutlinedButton.icon(
                                            onPressed: () => _reprint(doc),
                                            icon: const Icon(
                                              Icons.print,
                                              size: 16,
                                            ),
                                            label: const Text("Cetak Struk"),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: AppTheme.primary,
                                              side: const BorderSide(
                                                color: AppTheme.primary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          // TOMBOL HAPUS
                                          TextButton.icon(
                                            onPressed: () {
                                              showDialog(
                                                context: context,
                                                builder: (ctx) => AlertDialog(
                                                  title: const Text(
                                                    "Hapus Riwayat?",
                                                  ),
                                                  content: const Text(
                                                    "Data penjualan ini akan dihapus permanen. Stok barang tidak akan kembali.",
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.pop(ctx),
                                                      child: const Text(
                                                        "Batal",
                                                      ),
                                                    ),
                                                    TextButton(
                                                      onPressed: () {
                                                        _trxService
                                                            .deleteTransaction(
                                                              doc.id,
                                                            );
                                                        Navigator.pop(ctx);
                                                      },
                                                      child: const Text(
                                                        "Hapus",
                                                        style: TextStyle(
                                                          color: Colors.red,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              );
                                            },
                                            icon: const Icon(
                                              Icons.delete_outline,
                                              size: 18,
                                              color: Colors.red,
                                            ),
                                            label: const Text(
                                              "Hapus",
                                              style: TextStyle(
                                                color: Colors.red,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _summaryBox(String title, String value, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(color: color, fontSize: 10),
              textAlign: TextAlign.center,
            ),
            Text(
              value,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
