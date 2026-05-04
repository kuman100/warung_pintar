import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/transaction_model.dart';

class TransactionService {
  final CollectionReference _transactionsRef = FirebaseFirestore.instance
      .collection('transactions');

  // --- SIMPAN TRANSAKSI (FIRE & FORGET) ---
  Future<void> saveTransaction(TransactionModel transaction) async {
    try {
      // PERHATIKAN: Tidak ada 'await'.
      // Aplikasi akan langsung melanjutkan kode di UI tanpa menunggu internet.
      // Data diamankan di HP dulu, lalu dikirim ke Firebase diam-diam.
      _transactionsRef.add(transaction.toMap());
    } catch (e) {
      throw Exception("Gagal menyimpan transaksi: $e");
    }
  }

  // --- HAPUS TRANSAKSI ---
  Future<void> deleteTransaction(String docId) async {
    try {
      // Sama, tanpa 'await' agar instan
      _transactionsRef.doc(docId).delete();
    } catch (e) {
      throw Exception("Gagal menghapus data: $e");
    }
  }

  // --- AMBIL TRANSAKSI ---
  Stream<QuerySnapshot> getTransactionsStream() {
    return _transactionsRef.orderBy('timestamp', descending: true).snapshots();
  }
}
