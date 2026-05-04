import 'package:cloud_firestore/cloud_firestore.dart';

class ProductBatch {
  final String id;
  final DateTime expiredDate;
  double stock;

  ProductBatch({
    required this.id,
    required this.expiredDate,
    required this.stock,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'expired_date': Timestamp.fromDate(expiredDate),
      'stock': stock,
    };
  }

  factory ProductBatch.fromMap(Map<String, dynamic> map) {
    return ProductBatch(
      id: map['id'] ?? '',
      expiredDate: (map['expired_date'] as Timestamp).toDate(),
      // AMAN: Pakai (as num).toDouble()
      stock: (map['stock'] as num).toDouble(),
    );
  }
}

class ProductModel {
  String? id; // Boleh null saat mau dibuat
  final String barcodeId;
  String name;
  String category;
  double sellPrice;
  double buyPrice;
  double stock;
  String unit;
  List<ProductBatch> batches;

  ProductModel({
    this.id,
    required this.barcodeId,
    required this.name,
    required this.category,
    required this.sellPrice,
    required this.buyPrice,
    required this.stock,
    required this.unit,
    this.batches = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'barcode_id': barcodeId,
      'name': name,
      'category': category,
      'sell_price': sellPrice,
      'buy_price': buyPrice,
      'stock': stock,
      'unit': unit,
      'batches': batches.map((x) => x.toMap()).toList(),
    };
  }

  factory ProductModel.fromSnapshot(DocumentSnapshot snapshot) {
    var data = snapshot.data() as Map<String, dynamic>;

    return ProductModel(
      id: snapshot.id,
      barcodeId: data['barcode_id'] ?? '',
      name: data['name'] ?? '',
      category: data['category'] ?? 'Lainnya',
      // FIX ERROR NUM: Gunakan (as num).toDouble() agar int terbaca sebagai double
      sellPrice: (data['sell_price'] as num? ?? 0).toDouble(),
      buyPrice: (data['buy_price'] as num? ?? 0).toDouble(),
      stock: (data['stock'] as num? ?? 0).toDouble(),
      unit: data['unit'] ?? 'pcs',
      batches: List<ProductBatch>.from(
        (data['batches'] ?? []).map((x) => ProductBatch.fromMap(x)),
      ),
    );
  }
}
