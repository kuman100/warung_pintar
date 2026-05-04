import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/product_model.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';
import 'scanner_screen.dart';

class AddProductScreen extends StatefulWidget {
  const AddProductScreen({super.key});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  final ProductService _productService = ProductService();
  final _formKey = GlobalKey<FormState>();

  final _barcodeController = TextEditingController();
  final _nameController = TextEditingController();
  final _stockController = TextEditingController();
  final _buyPriceController = TextEditingController();
  final _sellPriceController = TextEditingController();

  String _selectedUnit = 'pcs';
  String _selectedCategory = 'Lainnya';
  DateTime _selectedExpiryDate = DateTime.now().add(
    const Duration(days: 365),
  ); // Default 1 tahun
  bool _isLoading = false;

  final List<String> _units = ['pcs', 'kg', 'liter', 'pack', 'dus', 'renceng'];
  final List<String> _categories = [
    'Sembako',
    'Minuman',
    'Makanan Ringan',
    'Es',
    'Sabun & Cuci',
    'Obat',
    'Lainnya',
  ];

  // Fungsi Pilih Tanggal
  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedExpiryDate,
      firstDate: DateTime.now(), // Tidak boleh tanggal kemarin
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: const ColorScheme.light(primary: AppTheme.primary),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _selectedExpiryDate) {
      setState(() {
        _selectedExpiryDate = picked;
      });
    }
  }

  Future<void> _saveProduct() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      ProductModel newProduct = ProductModel(
        id: '',
        barcodeId: _barcodeController.text.isEmpty
            ? DateTime.now().millisecondsSinceEpoch.toString()
            : _barcodeController.text,
        name: _nameController.text,
        category: _selectedCategory,
        sellPrice: double.parse(_sellPriceController.text),
        buyPrice: double.parse(_buyPriceController.text),
        stock: double.parse(_stockController.text),
        unit: _selectedUnit,
        batches: [
          // MEMASUKKAN TANGGAL YANG DIPILIH
          ProductBatch(
            id: DateTime.now().millisecondsSinceEpoch.toString(),
            expiredDate: _selectedExpiryDate,
            stock: double.parse(_stockController.text),
          ),
        ],
      );

      await _productService.addProduct(newProduct);
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Barang berhasil ditambahkan"),
          backgroundColor: AppTheme.success,
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Gagal: $e"), backgroundColor: AppTheme.error),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Tambah Barang"),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Barcode Scanner
              Row(
                children: [
                  Expanded(
                    child: _buildInput(
                      _barcodeController,
                      "Barcode (Opsional)",
                      Icons.qr_code,
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filled(
                    onPressed: () async {
                      final code = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const ScannerScreen(),
                        ),
                      );
                      if (code != null) _barcodeController.text = code;
                    },
                    icon: const Icon(Icons.qr_code_scanner),
                    style: IconButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),

              _buildInput(_nameController, "Nama Barang", Icons.shopping_bag),
              const SizedBox(height: 15),

              // Stok & Satuan
              Row(
                children: [
                  Expanded(
                    child: _buildInput(
                      _stockController,
                      "Stok Awal",
                      Icons.inventory,
                      isNumber: true,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _selectedUnit,
                      decoration: InputDecoration(
                        labelText: "Satuan",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: _units
                          .map(
                            (e) => DropdownMenuItem(value: e, child: Text(e)),
                          )
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedUnit = val);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),

              // Kategori
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: InputDecoration(
                  labelText: "Kategori",
                  prefixIcon: const Icon(
                    Icons.category,
                    color: AppTheme.primary,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: _categories
                    .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedCategory = val);
                },
              ),
              const SizedBox(height: 15),

              // PILIH TANGGAL KADALUWARSA (BARU)
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: "Tanggal Kadaluwarsa (Expired)",
                    prefixIcon: const Icon(
                      Icons.calendar_today,
                      color: AppTheme.primary,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    DateFormat(
                      'dd MMM yyyy',
                      'id_ID',
                    ).format(_selectedExpiryDate),
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(height: 15),

              // Harga
              _buildInput(
                _buyPriceController,
                "Harga Beli (Modal)",
                Icons.arrow_downward,
                isNumber: true,
              ),
              const SizedBox(height: 15),
              _buildInput(
                _sellPriceController,
                "Harga Jual",
                Icons.arrow_upward,
                isNumber: true,
              ),

              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveProduct,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          "SIMPAN BARANG",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInput(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    bool isNumber = false,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      validator: (val) =>
          val!.isEmpty && label != "Barcode (Opsional)" ? "Wajib diisi" : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppTheme.primary),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
