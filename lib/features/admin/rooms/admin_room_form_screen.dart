import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/storage_service.dart';

class AdminRoomFormScreen extends StatefulWidget {
  final Map<String, dynamic>? room;

  const AdminRoomFormScreen({
    super.key,
    this.room,
  });

  @override
  State<AdminRoomFormScreen> createState() =>
      _AdminRoomFormScreenState();
}

class _AdminRoomFormScreenState extends State<AdminRoomFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  late final TextEditingController _roomNumberController;
  late final TextEditingController _priceController;
  late final TextEditingController _facilitiesController;
  late final TextEditingController _descriptionController;

  String _status = 'empty';
  bool _isSaving = false;

  bool get _isEditing => widget.room != null;

  @override
  void initState() {
    super.initState();

    final room = widget.room;

    _roomNumberController = TextEditingController(
      text: room?['room_number']?.toString() ?? '',
    );
    _priceController = TextEditingController(
      text: room?['price']?.toString() ?? '',
    );
    _facilitiesController = TextEditingController(
      text: room?['facilities']?.toString() ?? '',
    );
    _descriptionController = TextEditingController(
      text: room?['description']?.toString() ?? '',
    );

    const statuses = ['empty', 'occupied', 'maintenance'];
    final savedStatus = room?['status']?.toString() ?? 'empty';

    _status = statuses.contains(savedStatus) ? savedStatus : 'empty';
  }

  Future<void> _saveRoom() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    try {
      final token = await _storageService.getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Sesi login tidak ditemukan.');
      }

      final body = <String, dynamic>{
        'room_number': _roomNumberController.text.trim(),
        'price': double.parse(_priceController.text.trim()),
        'facilities': _facilitiesController.text.trim(),
        'description': _descriptionController.text.trim(),
        'status': _status,
      };

      if (_isEditing) {
        final id = widget.room!['id'];
        await _apiService.put(
          '${ApiConstants.rooms}/$id',
          body: body,
          token: token,
        );
      } else {
        await _apiService.post(
          ApiConstants.rooms,
          body: body,
          token: token,
        );
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Data kamar berhasil diperbarui.'
                : 'Kamar berhasil ditambahkan.',
          ),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan kamar: $e'),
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

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
          alignLabelWithHint: maxLines > 1,
        ),
        validator: validator,
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Kamar' : 'Tambah Kamar'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTextField(
                controller: _roomNumberController,
                label: 'Nomor Kamar',
                icon: Icons.meeting_room,
                hint: 'Contoh: A01',
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Nomor kamar wajib diisi.';
                  }
                  return null;
                },
              ),
              _buildTextField(
                controller: _priceController,
                label: 'Harga per Bulan',
                icon: Icons.payments,
                hint: 'Contoh: 1000000',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Harga kamar wajib diisi.';
                  }

                  final price = double.tryParse(value.trim());

                  if (price == null || price < 0) {
                    return 'Masukkan harga yang valid.';
                  }

                  return null;
                },
              ),
              _buildTextField(
                controller: _facilitiesController,
                label: 'Fasilitas',
                icon: Icons.weekend_outlined,
                hint: 'Contoh: AC, WiFi, Kamar Mandi Dalam',
                maxLines: 2,
              ),
              _buildTextField(
                controller: _descriptionController,
                label: 'Deskripsi',
                icon: Icons.description_outlined,
                hint: 'Keterangan tambahan kamar',
                maxLines: 3,
              ),
              const SizedBox(height: 4),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(
                  labelText: 'Status Kamar',
                  prefixIcon: Icon(Icons.info_outline),
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'empty',
                    child: Text('Kosong'),
                  ),
                  DropdownMenuItem(
                    value: 'occupied',
                    child: Text('Terisi'),
                  ),
                  DropdownMenuItem(
                    value: 'maintenance',
                    child: Text('Perbaikan'),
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
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: _isSaving ? null : _saveRoom,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  _isSaving ? 'Menyimpan...' : 'Simpan Kamar',
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _roomNumberController.dispose();
    _priceController.dispose();
    _facilitiesController.dispose();
    _descriptionController.dispose();
    _apiService.dispose();
    super.dispose();
  }
}