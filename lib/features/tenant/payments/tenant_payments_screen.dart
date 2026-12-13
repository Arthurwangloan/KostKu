import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/api_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/storage_service.dart';

class TenantPaymentsScreen extends StatefulWidget {
  const TenantPaymentsScreen({super.key});

  @override
  State<TenantPaymentsScreen> createState() => _TenantPaymentsScreenState();
}

class _TenantPaymentsScreenState extends State<TenantPaymentsScreen> {
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();
  final ImagePicker _imagePicker = ImagePicker();

  List<Map<String, dynamic>> _payments = [];
  List<Map<String, dynamic>> _bills = [];

  String? _selectedBillId;
  XFile? _selectedImage;

  bool _isLoading = true;
  bool _isUploading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _apiService.dispose();
    super.dispose();
  }

  Future<String> _getToken() async {
    final token = await _storageService.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Token login tidak ditemukan. Silakan login kembali.');
    }

    return token;
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final token = await _getToken();

      final paymentResponse = await _apiService.get(
        ApiConstants.tenantPayments,
        token: token,
      );

      final billResponse = await _apiService.get(
        ApiConstants.bills,
        token: token,
      );

      final paymentData = paymentResponse['data'];
      final billData = billResponse['data'];

      if (paymentData is! List || billData is! List) {
        throw Exception('Format data pembayaran atau tagihan tidak valid.');
      }

      if (!mounted) return;

      setState(() {
        _payments = paymentData
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        _bills = billData
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        final eligibleIds = _eligibleBills
            .map((bill) => bill['id'].toString())
            .toSet();

        if (_selectedBillId != null && !eligibleIds.contains(_selectedBillId)) {
          _selectedBillId = null;
          _selectedImage = null;
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  List<Map<String, dynamic>> get _eligibleBills {
    return _bills.where((bill) {
      final status = bill['status']?.toString();

      return status == 'unpaid' || status == 'rejected' || status == 'overdue';
    }).toList();
  }

  Future<void> _pickImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (image != null && mounted) {
        setState(() {
          _selectedImage = image;
        });
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal memilih gambar: $e')));
    }
  }

  Future<void> _submitPayment() async {
    if (_selectedBillId == null) {
      _showMessage('Silakan pilih tagihan terlebih dahulu.');
      return;
    }

    if (_selectedImage == null) {
      _showMessage('Silakan pilih foto bukti transfer.');
      return;
    }

    final selectedBill = _eligibleBills.firstWhere(
      (bill) => bill['id'].toString() == _selectedBillId,
    );

    setState(() {
      _isUploading = true;
    });

    try {
      final token = await _getToken();
      final imageBytes = await _selectedImage!.readAsBytes();

      await _apiService.postMultipart(
        ApiConstants.payments,
        fields: {
          'bill_id': _selectedBillId!,
          'amount': selectedBill['amount'].toString(),
          'payment_date': DateTime.now().toIso8601String().split('T').first,
        },
        fileField: 'proof_image',
        fileBytes: imageBytes,
        fileName: _selectedImage!.name,
        token: token,
      );

      if (!mounted) return;

      setState(() {
        _selectedBillId = null;
        _selectedImage = null;
      });

      _showMessage('Bukti pembayaran berhasil dikirim.');

      await _loadData();
    } catch (e) {
      if (mounted) {
        _showMessage('Gagal mengirim pembayaran: $e');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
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

  String _formatMonth(dynamic date) {
    if (date == null) return '-';

    final parsed = DateTime.tryParse(date.toString());

    if (parsed == null) return date.toString();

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

  String _statusLabel(String status) {
    switch (status) {
      case 'approved':
        return 'Disetujui';
      case 'pending':
        return 'Menunggu Verifikasi';
      case 'rejected':
        return 'Ditolak';
      default:
        return status;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'approved':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget _buildUploadSection() {
    final eligibleBills = _eligibleBills;

    return Card(
      margin: const EdgeInsets.only(bottom: 20),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kirim Pembayaran',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Pilih tagihan yang ingin dibayar, lalu unggah bukti transfer.',
            ),
            const SizedBox(height: 16),
            if (eligibleBills.isEmpty)
              const Text(
                'Tidak ada tagihan yang dapat dibayar saat ini.',
                style: TextStyle(color: Colors.grey),
              )
            else ...[
              DropdownButtonFormField<String>(
                initialValue: _selectedBillId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Pilih Tagihan',
                  border: OutlineInputBorder(),
                ),
                items: eligibleBills.map((bill) {
                  final id = bill['id'].toString();

                  return DropdownMenuItem<String>(
                    value: id,
                    child: Text(
                      '${_formatMonth(bill['billing_month'])} - '
                      '${_formatCurrency(bill['amount'])}',
                    ),
                  );
                }).toList(),
                onChanged: _isUploading
                    ? null
                    : (value) {
                        setState(() {
                          _selectedBillId = value;
                        });
                      },
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _isUploading ? null : _pickImage,
                icon: const Icon(Icons.image_outlined),
                label: Text(
                  _selectedImage == null
                      ? 'Pilih Bukti Transfer'
                      : 'Ganti Foto Bukti',
                ),
              ),
              if (_selectedImage != null) ...[
                const SizedBox(height: 8),
                Text(
                  'File: ${_selectedImage!.name}',
                  style: const TextStyle(color: Colors.green),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isUploading ? null : _submitPayment,
                  icon: _isUploading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.upload),
                  label: Text(
                    _isUploading ? 'Mengirim...' : 'Kirim Pembayaran',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Format foto: JPG, JPEG, atau PNG. Maksimal 2 MB.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentCard(Map<String, dynamic> payment) {
    final bill = payment['bill'] is Map
        ? Map<String, dynamic>.from(payment['bill'])
        : <String, dynamic>{};

    final rental = bill['rental'] is Map
        ? Map<String, dynamic>.from(bill['rental'])
        : <String, dynamic>{};

    final room = rental['room'] is Map
        ? Map<String, dynamic>.from(rental['room'])
        : <String, dynamic>{};

    final status = payment['status']?.toString() ?? '-';
    final statusColor = _statusColor(status);
    final rejectionReason = payment['rejection_reason']?.toString();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.receipt_long, color: Colors.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Pembayaran #${payment['id']}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(status),
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            _detailRow('Bulan Tagihan', _formatMonth(bill['billing_month'])),
            _detailRow('Nomor Kamar', room['room_number']?.toString() ?? '-'),
            _detailRow('Jumlah Bayar', _formatCurrency(payment['amount'])),
            _detailRow('Tanggal Bayar', _formatDate(payment['payment_date'])),
            if (status == 'rejected' &&
                rejectionReason != null &&
                rejectionReason.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Alasan Penolakan:\n$rejectionReason',
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          const Text(': '),
          Expanded(
            flex: 5,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pembayaran Saya'),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 42,
                    ),
                    const SizedBox(height: 12),
                    SelectableText(_errorMessage!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _loadData,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Coba Lagi'),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildUploadSection(),
                  const Text(
                    'Riwayat Pembayaran',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  if (_payments.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text('Belum ada riwayat pembayaran.'),
                      ),
                    )
                  else
                    ..._payments.map(_buildPaymentCard),
                ],
              ),
            ),
    );
  }
}
