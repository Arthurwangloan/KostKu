import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/storage_service.dart';

class AdminBillFormScreen extends StatefulWidget {
  final Map<String, dynamic>? bill;

  const AdminBillFormScreen({
    super.key,
    this.bill,
  });

  @override
  State<AdminBillFormScreen> createState() =>
      _AdminBillFormScreenState();
}

class _AdminBillFormScreenState extends State<AdminBillFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

  List<dynamic> _rentals = [];
  int? _selectedRentalId;
  String _status = 'unpaid';

  DateTime? _billingMonth;
  DateTime? _dueDate;

  bool _isLoading = true;
  bool _isSaving = false;

  bool get _isEditing => widget.bill != null;

  @override
  void initState() {
    super.initState();
    _initializeForm();
  }

  Future<void> _initializeForm() async {
    if (_isEditing) {
      final bill = widget.bill!;

      _selectedRentalId = int.tryParse(
        bill['rental_id'].toString(),
      );

      _amountController.text = bill['amount']?.toString() ?? '';
      _descriptionController.text =
          bill['description']?.toString() ?? '';

      _status = bill['status']?.toString() ?? 'unpaid';

      _billingMonth = DateTime.tryParse(
        bill['billing_month']?.toString() ?? '',
      );

      _dueDate = DateTime.tryParse(
        bill['due_date']?.toString() ?? '',
      );
    }

    try {
      final token = await _storageService.getToken();

      if (token == null) {
        throw Exception('Sesi login tidak ditemukan.');
      }

      final response = await _apiService.get(
        ApiConstants.rentals,
        token: token,
      );

      final data = response['data'];

      if (data is! List) {
        throw Exception('Format data penyewaan tidak valid.');
      }

      _rentals = data;

      if (_selectedRentalId == null && _rentals.isNotEmpty) {
        _selectedRentalId = int.tryParse(
          _rentals.first['id'].toString(),
        );
      }

      if (_selectedRentalId != null &&
          !_rentals.any(
            (rental) =>
                int.tryParse(rental['id'].toString()) ==
                _selectedRentalId,
          )) {
        final billRental =
            widget.bill?['rental'] as Map<String, dynamic>?;

        if (billRental != null) {
          _rentals = [..._rentals, billRental];
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal mengambil penyewaan: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _selectDate({
    required bool isMonth,
  }) async {
    final initialDate = isMonth
        ? _billingMonth ?? DateTime.now()
        : _dueDate ?? DateTime.now();

    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      helpText: isMonth
          ? 'Pilih Bulan Tagihan'
          : 'Pilih Tanggal Jatuh Tempo',
    );

    if (selected == null || !mounted) return;

    setState(() {
      if (isMonth) {
        _billingMonth = DateTime(
          selected.year,
          selected.month,
          1,
        );
      } else {
        _dueDate = selected;
      }
    });
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Pilih tanggal';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _formatMonth(DateTime? date) {
    if (date == null) return 'Pilih bulan';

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

    return '${months[date.month - 1]} ${date.year}';
  }

  Map<String, dynamic> _rentalDetails(dynamic rental) {
    final tenant =
        rental['tenant'] as Map<String, dynamic>? ?? {};
    final user =
        tenant['user'] as Map<String, dynamic>? ?? {};
    final room =
        rental['room'] as Map<String, dynamic>? ?? {};

    return {
      'name': user['name']?.toString() ?? 'Penghuni',
      'room': room['room_number']?.toString() ?? '-',
      'price': room['price']?.toString() ?? '',
    };
  }

  Future<void> _saveBill() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedRentalId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih penyewaan terlebih dahulu.'),
        ),
      );
      return;
    }

    if (_billingMonth == null || _dueDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih bulan tagihan dan jatuh tempo.'),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final token = await _storageService.getToken();

      if (token == null) {
        throw Exception('Sesi login tidak ditemukan.');
      }

      final body = {
        'rental_id': _selectedRentalId,
        'billing_month':
            '${_billingMonth!.year}-'
            '${_billingMonth!.month.toString().padLeft(2, '0')}-01',
        'amount': _amountController.text.trim(),
        'due_date':
            '${_dueDate!.year}-'
            '${_dueDate!.month.toString().padLeft(2, '0')}-'
            '${_dueDate!.day.toString().padLeft(2, '0')}',
        'status': _status,
        'description': _descriptionController.text.trim(),
      };

      if (_isEditing) {
        await _apiService.put(
          '${ApiConstants.bills}/${widget.bill!['id']}',
          body: body,
          token: token,
        );
      } else {
        await _apiService.post(
          ApiConstants.bills,
          body: body,
          token: token,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Tagihan berhasil diperbarui.'
                : 'Tagihan berhasil ditambahkan.',
          ),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan tagihan: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Widget _dateField({
    required String label,
    required String value,
    required VoidCallback onTap,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: InputDecorator(
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              prefixIcon: Icon(icon),
              suffixIcon: const Icon(Icons.arrow_drop_down),
            ),
            child: Text(value),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Tagihan' : 'Tambah Tagihan',
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _rentals.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Tidak ada penyewaan aktif. '
                      'Tambahkan penyewaan terlebih dahulu.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      const Text(
                        'Data Penghuni dan Kamar',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        initialValue: _selectedRentalId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Pilih Penghuni / Kamar',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.person),
                        ),
                        items: _rentals.map((rental) {
                          final details = _rentalDetails(rental);

                          return DropdownMenuItem<int>(
                            value: int.tryParse(
                              rental['id'].toString(),
                            ),
                            child: Text(
                              '${details['name']} - '
                              'Kamar ${details['room']}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedRentalId = value;

                            final rental = _rentals.firstWhere(
                              (item) =>
                                  int.tryParse(
                                    item['id'].toString(),
                                  ) == value,
                            );

                            final price =
                                _rentalDetails(rental)['price'];

                            if (price.toString().isNotEmpty) {
                              _amountController.text = price.toString();
                            }
                          });
                        },
                        validator: (value) =>
                            value == null ? 'Pilih penghuni.' : null,
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Informasi Tagihan',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _dateField(
                        label: 'Bulan Tagihan',
                        value: _formatMonth(_billingMonth),
                        icon: Icons.calendar_month,
                        onTap: () => _selectDate(isMonth: true),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Jumlah Tagihan (Rp)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.payments),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Jumlah tagihan wajib diisi.';
                          }

                          final amount = double.tryParse(value);

                          if (amount == null || amount < 0) {
                            return 'Masukkan jumlah yang valid.';
                          }

                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      _dateField(
                        label: 'Tanggal Jatuh Tempo',
                        value: _formatDate(_dueDate),
                        icon: Icons.event,
                        onTap: () => _selectDate(isMonth: false),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _status,
                        decoration: const InputDecoration(
                          labelText: 'Status Tagihan',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.info_outline),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'unpaid',
                            child: Text('Belum Dibayar'),
                          ),
                          DropdownMenuItem(
                            value: 'pending',
                            child: Text('Menunggu Verifikasi'),
                          ),
                          DropdownMenuItem(
                            value: 'paid',
                            child: Text('Lunas'),
                          ),
                          DropdownMenuItem(
                            value: 'rejected',
                            child: Text('Ditolak'),
                          ),
                          DropdownMenuItem(
                            value: 'overdue',
                            child: Text('Terlambat'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              _status = value;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Keterangan (Opsional)',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.description),
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 24),
                      FilledButton.icon(
                        onPressed: _isSaving ? null : _saveBill,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save),
                        label: Text(
                          _isSaving
                              ? 'Menyimpan...'
                              : 'Simpan Tagihan',
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _apiService.dispose();
    super.dispose();
  }
}
