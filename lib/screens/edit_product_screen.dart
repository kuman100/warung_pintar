import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/product_model.dart';
import '../services/product_service.dart';
import '../theme/app_theme.dart';

class EditProductScreen extends StatefulWidget {
  final ProductModel product;
  const EditProductScreen({super.key, required this.product});

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  final ProductService _productService = ProductService();
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _buyPriceController;
  late TextEditingController _sellPriceController;
  late TextEditingController _stockController;

  // State untuk Dropdown & Tanggal
  late String _selectedCategory;
  late DateTime _selectedExpiryDate;

  bool _isLoading = false;

  // DAFTAR KATEGORI (Pastikan sama persis dengan Add Product)
  final List<String> _categories = [
    'Sembako',
    'Minuman',
    'Makanan Ringan',
    'Es',
    'Sabun & Cuci',
    'Obat',
    'Lainnya',
  ];

  @override
  void initState() {
    super.initState();

    // 1. Isi Controller Text
    _nameController = TextEditingController(text: widget.product.name);
    _buyPriceController = TextEditingController(
      text: widget.product.buyPrice.toStringAsFixed(0),
    );
    _sellPriceController = TextEditingController(
      text: widget.product.sellPrice.toStringAsFixed(0),
    );
    _stockController = TextEditingController(
      text: widget.product.stock.toStringAsFixed(0),
    );

    // 2. LOGIKA PENYELAMAT KATEGORI (FIX BUG)
    // Cek apakah kategori barang ini ada di dalam daftar _categories?
    String currentCat = widget.product.category;
    if (_categories.contains(currentCat)) {
      _selectedCategory = currentCat; // Jika ada, pakai itu
    } else {
      _selectedCategory =
          'Lainnya'; // Jika tidak ada/kosong, paksa jadi 'Lainnya'
    }

    // 3. Isi Tanggal Expired
    if (widget.product.batches.isNotEmpty) {
      widget.product.batches.sort(
        (a, b) => a.expiredDate.compareTo(b.expiredDate),
      );
      _selectedExpiryDate = widget.product.batches.first.expiredDate;
    } else {
      _selectedExpiryDate = DateTime.now();
    }
  }

  // Fungsi Pilih Tanggal
  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedExpiryDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: const ColorScheme.light(primary: AppTheme.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _selectedExpiryDate = picked);
    }
  }

  Future<void> _updateProduct() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      double newStock = double.parse(_stockController.text);

      // Update Data ke Objek
      widget.product.name = _nameController.text;
      widget.product.category =
          _selectedCategory; // Simpan kategori yang sudah diperbaiki
      widget.product.buyPrice = double.parse(_buyPriceController.text);
      widget.product.sellPrice = double.parse(_sellPriceController.text);
      widget.product.stock = newStock;

      // Reset Batch (Stok Opname)
      widget.product.batches = [
        ProductBatch(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          stock: newStock,
          expiredDate: _selectedExpiryDate,
        ),
      ];

      await _productService.updateProduct(widget.product);

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Data berhasil diperbarui!"),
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

  Future<void> _deleteProduct() async {
    bool confirm =
        await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text("Hapus Barang?"),
            content: const Text("Data ini akan hilang permanen."),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text("Batal"),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text("Hapus", style: TextStyle(color: Colors.red)),
              ),
            ],
          ),
        ) ??
        false;

    if (confirm) {
      setState(() => _isLoading = true);
      String safeId = widget.product.id ?? "";
      if (safeId.isEmpty) {
        setState(() => _isLoading = false);
        return;
      }
      await _productService.deleteProduct(safeId);
      if (!mounted) return;
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text(
          "Edit / Koreksi Barang",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete, color: AppTheme.error),
            onPressed: _deleteProduct,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. NAMA
              _buildInput(_nameController, "Nama Barang"),
              const SizedBox(height: 15),

              // 2. KATEGORI (Sudah Aman)
              DropdownButtonFormField<String>(
                value: _selectedCategory,
                decoration: InputDecoration(
                  labelText: "Kategori",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(
                    Icons.category,
                    color: AppTheme.primary,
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

              // 3. STOK OPNAME
              _buildInput(
                _stockController,
                "Koreksi Stok Fisik (Opname)",
                isNumber: true,
              ),
              const SizedBox(height: 15),

              // 4. EXPIRED DATE
              InkWell(
                onTap: _pickDate,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: "Tanggal Expired (Koreksi)",
                    prefixIcon: const Icon(
                      Icons.calendar_month,
                      color: AppTheme.primary,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        DateFormat(
                          'dd MMM yyyy',
                          'id_ID',
                        ).format(_selectedExpiryDate),
                        style: const TextStyle(fontSize: 16),
                      ),
                      const Text(
                        "(Ubah)",
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 15),

              // 5. HARGA
              Row(
                children: [
                  Expanded(
                    child: _buildInput(
                      _buyPriceController,
                      "Harga Beli",
                      isNumber: true,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: _buildInput(
                      _sellPriceController,
                      "Harga Jual",
                      isNumber: true,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _updateProduct,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    "SIMPAN PERUBAHAN",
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
    String label, {
    bool isNumber = false,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
