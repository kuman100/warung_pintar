import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart'; // Pastikan sudah buat file theme tadi

class PaymentDialog extends StatefulWidget {
  final double totalBill;
  final Function(double moneyReceived, double change, String? customerName)
  onPay;

  const PaymentDialog({
    super.key,
    required this.totalBill,
    required this.onPay,
  });

  @override
  State<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<PaymentDialog> {
  final TextEditingController _moneyController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  double _moneyReceived = 0;
  double _change = 0;

  @override
  void initState() {
    super.initState();
    _change = -widget.totalBill; // Awalnya minus (kurang bayar)
    _moneyController.addListener(_updateCalculation);
  }

  void _updateCalculation() {
    setState(() {
      // Hapus titik ribuan biar jadi angka murni
      String cleanText = _moneyController.text.replaceAll('.', '');
      _moneyReceived = double.tryParse(cleanText) ?? 0;
      _change = _moneyReceived - widget.totalBill;
    });
  }

  Widget _quickMoneyButton(double amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: ActionChip(
        backgroundColor: Colors.blue.shade50,
        label: Text(
          NumberFormat.decimalPattern('id_ID').format(amount),
          style: TextStyle(color: AppTheme.primary),
        ),
        onPressed: () {
          _moneyController.text = amount.toStringAsFixed(0); // Set text
          _updateCalculation(); // Trigger hitung ulang
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDebt = _change < 0; // Jika kembalian minus, berarti hutang

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Text(
        "Pembayaran",
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Total Tagihan
            Center(
              child: Text(
                NumberFormat.currency(
                  locale: 'id_ID',
                  symbol: 'Rp ',
                  decimalDigits: 0,
                ).format(widget.totalBill),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Input Uang
            TextField(
              controller: _moneyController,
              keyboardType: TextInputType.number,
              autofocus: true,
              style: const TextStyle(fontSize: 18),
              decoration: InputDecoration(
                labelText: "Uang Diterima",
                prefixText: "Rp ",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Tombol Cepat
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  ActionChip(
                    label: const Text("Pas"),
                    onPressed: () => _moneyController.text = widget.totalBill
                        .toStringAsFixed(0),
                  ),
                  _quickMoneyButton(20000),
                  _quickMoneyButton(50000),
                  _quickMoneyButton(100000),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Info Kembalian / Hutang
            Container(
              padding: const EdgeInsets.all(16),
              width: double.infinity,
              decoration: BoxDecoration(
                color: isDebt ? Colors.orange.shade100 : Colors.green.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    isDebt ? "KURANG BAYAR (HUTANG)" : "KEMBALIAN",
                    style: TextStyle(
                      color: isDebt
                          ? Colors.orange.shade900
                          : Colors.green.shade800,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    NumberFormat.currency(
                      locale: 'id_ID',
                      symbol: 'Rp ',
                      decimalDigits: 0,
                    ).format(_change.abs()),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: isDebt
                          ? Colors.orange.shade900
                          : Colors.green.shade900,
                    ),
                  ),
                ],
              ),
            ),

            // Input Nama Pelanggan (Hanya muncul jika hutang)
            if (isDebt) ...[
              const SizedBox(height: 15),
              TextField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: "Nama Pelanggan (Wajib)",
                  hintText: "Siapa yang ngutang?",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.person, color: Colors.orange),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Batal"),
        ),
        ElevatedButton(
          onPressed: () {
            if (isDebt && _nameController.text.isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("Nama wajib diisi untuk kasbon!")),
              );
              return;
            }
            // Kirim data balik ke CashierScreen
            widget.onPay(
              _moneyReceived,
              _change,
              isDebt ? _nameController.text : null,
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: isDebt ? Colors.orange : AppTheme.success,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Text(isDebt ? "SIMPAN KASBON" : "BAYAR LUNAS"),
        ),
      ],
    );
  }
}
