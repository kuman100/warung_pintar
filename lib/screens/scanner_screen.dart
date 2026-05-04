import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  // Variabel pengunci biar gak scan berkali-kali
  bool _isScanned = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Arahkan ke Barcode')),
      body: MobileScanner(
        onDetect: (capture) {
          // 1. Cek apakah sudah pernah scan? Kalau sudah, berhenti.
          if (_isScanned) return;

          final List<Barcode> barcodes = capture.barcodes;
          if (barcodes.isNotEmpty) {
            final String? code = barcodes.first.rawValue;
            if (code != null) {
              // 2. Kunci scanner agar tidak bisa scan lagi
              setState(() {
                _isScanned = true;
              });

              // 3. Tutup layar kamera dan kirim hasil
              Navigator.pop(context, code);
            }
          }
        },
      ),
    );
  }
}
