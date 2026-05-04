import 'package:cloud_firestore/cloud_firestore.dart';

class DebtModel {
  String id;
  String customerName; // Nama Peminjam
  double amount; // Jumlah Utang
  String description; // Catatan (opsional)
  bool isPaid; // Status Lunas/Belum
  DateTime createdAt; // Tanggal Ngutang

  DebtModel({
    required this.id,
    required this.customerName,
    required this.amount,
    required this.description,
    required this.isPaid,
    required this.createdAt,
  });

  // Dari Firebase ke Aplikasi
  factory DebtModel.fromSnapshot(DocumentSnapshot doc) {
    var data = doc.data() as Map<String, dynamic>;
    return DebtModel(
      id: doc.id,
      customerName: data['customer_name'] ?? 'Tanpa Nama',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      description: data['description'] ?? '',
      isPaid: data['is_paid'] ?? false,
      createdAt: (data['created_at'] as Timestamp).toDate(),
    );
  }

  // Dari Aplikasi ke Firebase
  Map<String, dynamic> toMap() {
    return {
      'customer_name': customerName,
      'amount': amount,
      'description': description,
      'is_paid': isPaid,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }
}
