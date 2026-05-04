import 'package:flutter/material.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import 'package:permission_handler/permission_handler.dart';

class PrinterScreen extends StatefulWidget {
  const PrinterScreen({super.key});

  @override
  State<PrinterScreen> createState() => _PrinterScreenState();
}

class _PrinterScreenState extends State<PrinterScreen> {
  BlueThermalPrinter bluetooth = BlueThermalPrinter.instance;
  List<BluetoothDevice> _devices = [];
  BluetoothDevice? _selectedDevice;
  bool _isConnected = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _initPrinter();
  }

  // 1. Inisialisasi & Cek Izin
  Future<void> _initPrinter() async {
    // Minta izin dulu
    await [
      Permission.bluetooth,
      Permission.bluetoothScan,
      Permission.bluetoothConnect,
      Permission.location,
    ].request();

    bool? isConnected = await bluetooth.isConnected;
    List<BluetoothDevice> devices = [];

    try {
      devices = await bluetooth.getBondedDevices();
    } catch (e) {
      print("Error getting devices: $e");
    }

    setState(() {
      _isConnected = isConnected ?? false;
      _devices = devices;
    });
  }

  // 2. Fungsi Koneksi
  void _connect(BluetoothDevice device) async {
    setState(() => _isLoading = true);
    bluetooth.connect(device).catchError((error) {
      setState(() => _isLoading = false);
    });
    setState(() {
      _selectedDevice = device;
      _isConnected = true;
      _isLoading = false;
    });

    // Simpan status printer terpilih (opsional: bisa pakai SharedPrefs nanti)
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Printer Terhubung!")));
  }

  // 3. Fungsi Putus Koneksi
  void _disconnect() {
    bluetooth.disconnect();
    setState(() => _isConnected = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Pengaturan Printer"),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _initPrinter),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Icon(
                        _isConnected ? Icons.print : Icons.print_disabled,
                        color: _isConnected ? Colors.green : Colors.red,
                        size: 30,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _isConnected
                            ? "Status: TERHUBUNG"
                            : "Status: BELUM TERHUBUNG",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _isConnected ? Colors.green : Colors.red,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Text(
                    "Pilih Perangkat (Pastikan Bluetooth Nyala):",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: _devices.length,
                    itemBuilder: (context, index) {
                      final device = _devices[index];
                      return ListTile(
                        leading: const Icon(Icons.bluetooth),
                        title: Text(device.name ?? "Tanpa Nama"),
                        subtitle: Text(device.address ?? ""),
                        trailing:
                            _isConnected &&
                                _selectedDevice?.address == device.address
                            ? const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                              )
                            : ElevatedButton(
                                onPressed: () => _connect(device),
                                child: const Text("Hubungkan"),
                              ),
                        onTap: () => _connect(device),
                      );
                    },
                  ),
                ),
                if (_isConnected)
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          // Tes Print Sederhana
                          bluetooth.printNewLine();
                          bluetooth.printCustom("TEST PRINT SUKSES", 1, 1);
                          bluetooth.printNewLine();
                        },
                        icon: const Icon(Icons.receipt),
                        label: const Text("TES PRINT"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
