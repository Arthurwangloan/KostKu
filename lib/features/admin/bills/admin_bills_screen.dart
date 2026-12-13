import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/storage_service.dart';
import 'admin_bill_form_screen.dart';

class AdminBillsScreen extends StatefulWidget {
  const AdminBillsScreen({super.key});

  @override
  State<AdminBillsScreen> createState() => _AdminBillsScreenState();
}

class _AdminBillsScreenState extends State<AdminBillsScreen> {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  late Future<List<dynamic>> _billsFuture;

  @override
  void initState() {
    super.initState();
    _billsFuture = _loadBills();
  }

  Future<List<dynamic>> _loadBills() async {
    final token = await _storageService.getToken();

    if (token == null) {
      throw Exception('Sesi login tidak ditemukan.');
    }

    final response = await _apiService.get(
      ApiConstants.bills,
      token: token,
    );

    final data = response['data'];

    if (data is List) {
      return data;
    }

    throw Exception('Format data tagihan tidak valid.');
  }

  void _refreshBills() {
    setState(() {
      _billsFuture = _loadBills();
    });
  }

  Future<void> _openBillForm({
    Map<String, dynamic>? bill,
  }) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AdminBillFormScreen(bill: bill),
      ),
    );

    if (result == true && mounted) {
      _refreshBills();
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'unpaid':
        return 'Belum Dibayar';
      case 'pending':
        return 'Menunggu Verifikasi';
      case 'paid':
        return 'Lunas';
      case 'rejected':
        return 'Ditolak';
      case 'overdue':
        return 'Terlambat';
      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'unpaid':
        return Colors.orange;
      case 'pending':
        return Colors.blue;
      case 'paid':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'overdue':
        return Colors.deepOrange;
      default:
        return Colors.grey;
    }
  }

  String _formatCurrency(dynamic amount) {
    final value = double.tryParse(amount.toString()) ?? 0;
    final formatted = value.toStringAsFixed(0);
    final buffer = StringBuffer();

    for (int i = 0; i < formatted.length; i++) {
      if (i > 0 && (formatted.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(formatted[i]);
    }

    return 'Rp${buffer.toString()}';
  }

  String _formatDate(dynamic date) {
    if (date == null) return '-';

    final parsed = DateTime.tryParse(date.toString());
    if (parsed == null) return '-';

    return '${parsed.day.toString().padLeft(2, '0')}/'
        '${parsed.month.toString().padLeft(2, '0')}/'
        '${parsed.year}';
  }

  String _formatMonth(dynamic date) {
    if (date == null) return '-';

    final parsed = DateTime.tryParse(date.toString());
    if (parsed == null) return '-';

    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${months[parsed.month - 1]} ${parsed.year}';
  }

  Future<void> _deleteBill(Map<String, dynamic> bill) async {
    final rental = bill['rental'] as Map<String, dynamic>? ?? {};
    final tenant = rental['tenant'] as Map<String, dynamic>? ?? {};
    final user = tenant['user'] as Map<String, dynamic>? ?? {};
    final name = user['name']?.toString() ?? 'Penghuni';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Tagihan'),
        content: Text(
          'Apakah kamu yakin ingin menghapus tagihan milik $name?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final token = await _storageService.getToken();

      if (token == null) {
        throw Exception('Sesi login tidak ditemukan.');
      }

      await _apiService.delete(
        '${ApiConstants.bills}/${bill['id']}',
        token: token,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tagihan berhasil dihapus.'),
          backgroundColor: Colors.green,
        ),
      );

      _refreshBills();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus tagihan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _billCard(Map<String, dynamic> bill) {
    final rental = bill['rental'] as Map<String, dynamic>? ?? {};
    final tenant = rental['tenant'] as Map<String, dynamic>? ?? {};
    final user = tenant['user'] as Map<String, dynamic>? ?? {};
    final room = rental['room'] as Map<String, dynamic>? ?? {};

    final name = user['name']?.toString() ?? '-';
    final roomNumber = room['room_number']?.toString() ?? '-';
    final status = bill['status']?.toString() ?? '';

    final statusColor = _statusColor(status);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  child: Icon(Icons.receipt_long),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Kamar $roomNumber',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(status),
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _infoRow(
              Icons.calendar_month,
              'Bulan Tagihan',
              _formatMonth(bill['billing_month']),
            ),
            const SizedBox(height: 8),
            _infoRow(
              Icons.payments,
              'Jumlah',
              _formatCurrency(bill['amount']),
            ),
            const SizedBox(height: 8),
            _infoRow(
              Icons.event,
              'Jatuh Tempo',
              _formatDate(bill['due_date']),
            ),
            if (bill['description'] != null &&
                bill['description'].toString().isNotEmpty) ...[
              const SizedBox(height: 8),
              _infoRow(
                Icons.description,
                'Keterangan',
                bill['description'].toString(),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _openBillForm(bill: bill),
                  icon: const Icon(Icons.edit, size: 18),
                  label: const Text('Edit'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _deleteBill(bill),
                  icon: const Icon(Icons.delete, size: 18),
                  label: const Text('Hapus'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.blueGrey),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '$label: $value',
            style: const TextStyle(fontSize: 13),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Tagihan'),
        actions: [
          IconButton(
            onPressed: _refreshBills,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _billsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Gagal memuat data tagihan.\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _refreshBills,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final bills = snapshot.data ?? [];

          if (bills.isEmpty) {
            return RefreshIndicator(
              onRefresh: () async => _refreshBills(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const [
                  SizedBox(height: 140),
                  Icon(
                    Icons.receipt_long,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 12),
                  Center(
                    child: Text('Belum ada data tagihan.'),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => _refreshBills(),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: bills.length,
              itemBuilder: (context, index) {
                final bill = Map<String, dynamic>.from(
                  bills[index] as Map,
                );

                return _billCard(bill);
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openBillForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Tagihan'),
      ),
    );
  }

  @override
  void dispose() {
    _apiService.dispose();
    super.dispose();
  }
}
