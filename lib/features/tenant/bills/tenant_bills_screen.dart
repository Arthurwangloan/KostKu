import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/storage_service.dart';

class TenantBillsScreen extends StatefulWidget {
  const TenantBillsScreen({super.key});

  @override
  State<TenantBillsScreen> createState() => _TenantBillsScreenState();
}

class _TenantBillsScreenState extends State<TenantBillsScreen> {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  late Future<List<Map<String, dynamic>>> _billsFuture;

  @override
  void initState() {
    super.initState();
    _billsFuture = _loadBills();
  }

  Future<List<Map<String, dynamic>>> _loadBills() async {
    final token = await _storageService.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Token login tidak ditemukan. Silakan login kembali.');
    }

    final response = await _apiService.get(ApiConstants.bills, token: token);

    final data = response['data'];

    if (data is! List) {
      throw Exception('Data tagihan tidak valid.');
    }

    return data
        .whereType<Map>()
        .map((bill) => Map<String, dynamic>.from(bill))
        .toList();
  }

  Future<void> _refreshBills() async {
    final future = _loadBills();

    setState(() {
      _billsFuture = future;
    });

    await future;
  }

  String _formatCurrency(dynamic amount) {
    final value = double.tryParse(amount?.toString() ?? '') ?? 0;
    final digits = value.toInt().toString();
    final formatted = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp $formatted';
  }

  String _formatDate(dynamic date) {
    if (date == null) return '-';

    final parsed = DateTime.tryParse(date.toString());
    if (parsed == null) return date.toString();

    return '${parsed.day.toString().padLeft(2, '0')}/'
        '${parsed.month.toString().padLeft(2, '0')}/'
        '${parsed.year}';
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'unpaid':
        return 'Belum Dibayar';
      case 'pending':
        return 'Menunggu';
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
      case 'paid':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'rejected':
      case 'overdue':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }

  Widget _buildBillCard(Map<String, dynamic> bill) {
    final rental = bill['rental'] is Map
        ? Map<String, dynamic>.from(bill['rental'])
        : <String, dynamic>{};

    final room = rental['room'] is Map
        ? Map<String, dynamic>.from(rental['room'])
        : <String, dynamic>{};

    final status = bill['status']?.toString() ?? 'unpaid';
    final month = bill['billing_month']?.toString() ?? '-';
    final monthLabel = month.length >= 7
        ? '${month.substring(5, 7)}/${month.substring(0, 4)}'
        : month;

    final color = _statusColor(status);

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.receipt_long, color: Color(0xFF2563EB)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Tagihan $monthLabel',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(status),
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _infoRow('Nomor Kamar', room['room_number']?.toString() ?? '-'),
            _infoRow('Jumlah Tagihan', _formatCurrency(bill['amount'])),
            _infoRow('Jatuh Tempo', _formatDate(bill['due_date'])),
            if (bill['description'] != null &&
                bill['description'].toString().isNotEmpty)
              _infoRow('Keterangan', bill['description'].toString()),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 125,
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          const Text(': '),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBillList(List<Map<String, dynamic>> bills) {
    if (bills.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(height: 140),
          Icon(Icons.receipt_long, size: 60, color: Colors.grey),
          SizedBox(height: 12),
          Center(child: Text('Belum ada tagihan.')),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: bills.length,
      itemBuilder: (context, index) => _buildBillCard(bills[index]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Tagihan Saya',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () {
              _refreshBills().catchError((_) {});
            },
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _billsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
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
                      'Gagal mengambil data tagihan:\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _billsFuture = _loadBills();
                        });
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refreshBills,
            child: _buildBillList(snapshot.data ?? []),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _apiService.dispose();
    super.dispose();
  }
}
