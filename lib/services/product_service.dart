import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product_model.dart';

class ProductService {
  final CollectionReference _productsRef = FirebaseFirestore.instance
      .collection('products');

  // --- AMBIL DATA STOK ---
  Stream<QuerySnapshot> getProductsStream() {
    return _productsRef.orderBy('name').snapshots();
  }

  // --- TAMBAH BARANG BARU ---
  Future<void> addProduct(ProductModel product) async {
    try {
      // Cek duplikat barcode (Tetap pakai await karena butuh validasi baca data)
      // Menggunakan GetOptions agar aman dibaca meski sedang offline
      var check = await _productsRef
          .where('barcode_id', isEqualTo: product.barcodeId)
          .get(const GetOptions(source: Source.serverAndCache));

      if (check.docs.isNotEmpty && product.barcodeId.isNotEmpty) {
        throw Exception("Barcode sudah ada! Gunakan fitur Restok.");
      }

      // TANPA AWAIT: Simpan barang ke memori lokal & server
      _productsRef.add(product.toMap());
    } catch (e) {
      throw Exception("Gagal tambah barang: $e");
    }
  }

  // --- UPDATE / KOREKSI BARANG ---
  Future<void> updateProduct(ProductModel product) async {
    try {
      // TANPA AWAIT
      _productsRef.doc(product.id).update(product.toMap());
    } catch (e) {
      throw Exception("Gagal update barang: $e");
    }
  }

  // --- HAPUS BARANG ---
  Future<void> deleteProduct(String id) async {
    try {
      // TANPA AWAIT
      _productsRef.doc(id).delete();
    } catch (e) {
      throw Exception("Gagal hapus barang: $e");
    }
  }

  // --- RESTOK BARANG ---
  Future<void> restockProduct(
    String docId,
    double currentStock,
    double newQty,
    double newBuyPrice,
    DateTime newExpiry,
    List<ProductBatch> existingBatches,
  ) async {
    try {
      // Buat Batch Baru
      ProductBatch newBatch = ProductBatch(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        stock: newQty,
        expiredDate: newExpiry,
      );

      // Gabungkan batch lama dan baru
      List<ProductBatch> updatedBatches = [...existingBatches, newBatch];

      // TANPA AWAIT: Update data stok total & batch
      _productsRef.doc(docId).update({
        'stock': currentStock + newQty,
        'buy_price': newBuyPrice, // Update harga modal terbaru
        'batches': updatedBatches.map((b) => b.toMap()).toList(),
      });
    } catch (e) {
      throw Exception("Gagal restok: $e");
    }
  }
}
