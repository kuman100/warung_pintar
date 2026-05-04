import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

// Imports
import '../models/debt_model.dart';
import '../services/debt_service.dart';
import '../theme/app_theme.dart';

class DebtScreen extends StatefulWidget {
  const DebtScreen({super.key});

  @override
  State<DebtScreen> createState() => _DebtScreenState();
}

class _DebtScreenState extends State<DebtScreen> {
  final DebtService _debtService = DebtService(); // Panggil Service

  // Controller (Untuk Input)
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _payController = TextEditingController();

  // Helper Formatter
  String formatRupiah(double val) => NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  ).format(val);
  String formatDate(DateTime date) => DateFormat('d MMM yyyy').format(date);

  // --- 1. DIALOG TAMBAH UTANG ---
  void _showAddDebtDialog() {
    _nameController.clear();
    _amountController.clear();
    _noteController.clear();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          "Catat Utang Baru",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _inputField(_nameController, "Nama Pelanggan", Icons.person),
            const SizedBox(height: 10),
            _inputField(
              _amountController,
              "Jumlah Utang",
              Icons.money,
              isNumber: true,
            ),
            const SizedBox(height: 10),
            _inputField(_noteController, "Catatan (Opsional)", Icons.note),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primary),
            onPressed: () async {
              if (_nameController.text.isEmpty ||
                  _amountController.text.isEmpty)
                return;
              Navigator.pop(context);

              try {
                await _debtService.addDebt(
                  _nameController.text,
                  double.tryParse(_amountController.text) ?? 0,
                  _noteController.text,
                );
                if (!mounted) return;
                _showSnack("Utang berhasil dicatat", isSuccess: true);
              } catch (e) {
                _showSnack("Gagal: $e", isSuccess: false);
              }
            },
            child: const Text("SIMPAN", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // --- 2. DIALOG BAYAR ---
  void _showPaymentDialog(DebtModel debt, String docId) {
    _payController.clear();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "Bayar: ${debt.customerName}",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Sisa Hutang: ${formatRupiah(debt.amount)}",
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: AppTheme.error,
              ),
            ),
            const SizedBox(height: 15),
            _inputField(
              _payController,
              "Jumlah Bayar (Cicil)",
              Icons.payment,
              isNumber: true,
            ),
            const SizedBox(height: 10),
            ActionChip(
              label: const Text("LUNASIN SEMUA"),
              backgroundColor: AppTheme.success.withValues(
                alpha: 0.2,
              ), // Ganti withOpacity -> withValues
              avatar: const Icon(
                Icons.check,
                size: 16,
                color: AppTheme.success,
              ),
              onPressed: () =>
                  _payController.text = debt.amount.toStringAsFixed(0),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.success),
            onPressed: () async {
              double payment = double.tryParse(_payController.text) ?? 0;
              if (payment <= 0) return;
              Navigator.pop(context);

              try {
                await _debtService.payDebt(docId, debt, payment);
                if (!mounted) return;
                bool lunas = (debt.amount - payment) <= 0;
                _showSnack(
                  lunas ? "Hutang LUNAS!" : "Cicilan berhasil",
                  isSuccess: true,
                );
              } catch (e) {
                _showSnack("Gagal bayar: $e", isSuccess: false);
              }
            },
            child: const Text("BAYAR", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // --- 3. HAPUS DATA ---
  void _deleteData(String docId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text("Hapus Catatan?"),
        content: const Text("Data ini akan hilang permanen."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Batal"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.error),
            onPressed: () async {
              Navigator.pop(ctx);
              await _debtService.deleteDebt(docId);
            },
            child: const Text("HAPUS", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // Helper Widget Input
  Widget _inputField(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    bool isNumber = false,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppTheme.primary),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(
          vertical: 12,
          horizontal: 16,
        ),
      ),
    );
  }

  void _showSnack(String msg, {bool isSuccess = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isSuccess ? AppTheme.success : AppTheme.error,
      ),
    );
  }

  // --- UI UTAMA ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text(
          "Buku Kasbon",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor:
            Colors.orange.shade800, // Tetap Orange biar beda dgn Kasir
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _debtService.getDebtsStream(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());

          var docs = snapshot.data!.docs;
          if (docs.isEmpty)
            return const Center(child: Text("Tidak ada catatan hutang."));

          // Hitung Total Piutang
          double totalUnpaid = 0;
          for (var doc in docs) {
            var data = doc.data() as Map<String, dynamic>;
            if (data['is_paid'] == false)
              totalUnpaid += (data['amount'] as num).toDouble();
          }

          return Column(
            children: [
              // HEADER TOTAL
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                color: Colors.orange.shade50,
                child: Column(
                  children: [
                    Text(
                      "Total Uang di Luar",
                      style: TextStyle(color: Colors.orange.shade900),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      formatRupiah(totalUnpaid),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange.shade900,
                      ),
                    ),
                  ],
                ),
              ),

              // LIST HUTANG
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    var doc = docs[index];
                    DebtModel debt = DebtModel.fromSnapshot(doc);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: debt.isPaid
                              ? AppTheme.success
                              : AppTheme.error,
                          width: 1,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        leading: CircleAvatar(
                          backgroundColor: debt.isPaid
                              ? AppTheme.success.withValues(alpha: 0.1)
                              : AppTheme.error.withValues(alpha: 0.1),
                          child: Icon(
                            debt.isPaid ? Icons.check : Icons.priority_high,
                            color: debt.isPaid
                                ? AppTheme.success
                                : AppTheme.error,
                          ),
                        ),
                        title: Text(
                          debt.customerName,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              debt.isPaid
                                  ? "LUNAS"
                                  : "Sisa: ${formatRupiah(debt.amount)}",
                              style: TextStyle(
                                color: debt.isPaid
                                    ? AppTheme.success
                                    : AppTheme.error,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (debt.description.isNotEmpty)
                              Text(
                                debt.description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Colors.grey.shade600,
                                ),
                              ),
                            Text(
                              formatDate(debt.createdAt),
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey.shade400,
                              ),
                            ),
                          ],
                        ),
                        trailing: debt.isPaid
                            ? IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.grey,
                                ),
                                onPressed: () => _deleteData(doc.id),
                              )
                            : ElevatedButton(
                                onPressed: () =>
                                    _showPaymentDialog(debt, doc.id),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  minimumSize: const Size(60, 30),
                                ),
                                child: const Text(
                                  "Bayar",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                        onTap: () {
                          if (!debt.isPaid) _showPaymentDialog(debt, doc.id);
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDebtDialog,
        backgroundColor: Colors.orange.shade800,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Catat Utang", style: TextStyle(color: Colors.white)),
      ),
    );
  }
}
