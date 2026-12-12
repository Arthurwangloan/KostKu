import 'package:flutter/material.dart';

import '../../../core/constants/api_constants.dart';
import '../../../services/api_service.dart';
import '../../../services/storage_service.dart';

class AdminTenantFormScreen extends StatefulWidget {
  final Map<String, dynamic>? tenant;

  const AdminTenantFormScreen({
    super.key,
    this.tenant,
  });

  @override
  State<AdminTenantFormScreen> createState() =>
      _AdminTenantFormScreenState();
}

class _AdminTenantFormScreenState
    extends State<AdminTenantFormScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _identityController = TextEditingController();

  final ApiService _apiService = ApiService();
  final StorageService _storageService = StorageService();

  bool _isLoading = false;

  bool get _isEditing => widget.tenant != null;

  @override
  void initState() {
    super.initState();

    if (_isEditing) {
      final tenant = widget.tenant!;
      final user = tenant['user'] as Map<String, dynamic>? ?? {};

      _nameController.text = user['name']?.toString() ?? '';
      _emailController.text = user['email']?.toString() ?? '';
      _phoneController.text = tenant['phone']?.toString() ?? '';
      _addressController.text = tenant['address']?.toString() ?? '';
      _identityController.text =
          tenant['identity_number']?.toString() ?? '';
    }
  }

  Future<void> _saveTenant() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final token = await _storageService.getToken();

      if (token == null) {
        throw Exception('Sesi login tidak ditemukan.');
      }

      final body = <String, dynamic>{
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'identity_number': _identityController.text.trim(),
      };

      if (_passwordController.text.isNotEmpty) {
        body['password'] = _passwordController.text;
      }

      final response = _isEditing
          ? await _apiService.put(
              '${ApiConstants.tenants}/${widget.tenant!['id']}',
              body: body,
              token: token,
            )
          : await _apiService.post(
              ApiConstants.tenants,
              body: {
                ...body,
                'password': _passwordController.text,
              },
              token: token,
            );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            response['message']?.toString() ??
                'Data penghuni berhasil disimpan.',
          ),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan data penghuni: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    bool required = true,
    String? hint,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        obscureText: obscureText,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          prefixIcon: Icon(icon),
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          final text = value?.trim() ?? '';

          if (required && text.isEmpty) {
            return '$label wajib diisi.';
          }

          if (label == 'Email' &&
              text.isNotEmpty &&
              !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                  .hasMatch(text)) {
            return 'Format email tidak valid.';
          }

          if (label == 'Password' &&
              text.isNotEmpty &&
              text.length < 8) {
            return 'Password minimal 8 karakter.';
          }

          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Edit Penghuni' : 'Tambah Penghuni',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _textField(
                controller: _nameController,
                label: 'Nama Lengkap',
                icon: Icons.person,
              ),
              _textField(
                controller: _emailController,
                label: 'Email',
                icon: Icons.email,
                keyboardType: TextInputType.emailAddress,
              ),
              _textField(
                controller: _passwordController,
                label: 'Password',
                icon: Icons.lock,
                obscureText: true,
                required: !_isEditing,
                hint: _isEditing
                    ? 'Kosongkan jika tidak ingin mengubah password'
                    : 'Minimal 8 karakter',
              ),
              _textField(
                controller: _phoneController,
                label: 'Nomor Telepon',
                icon: Icons.phone,
                keyboardType: TextInputType.phone,
              ),
              _textField(
                controller: _identityController,
                label: 'Nomor Identitas',
                icon: Icons.badge,
              ),
              _textField(
                controller: _addressController,
                label: 'Alamat',
                icon: Icons.location_on,
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _saveTenant,
                  icon: _isLoading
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
                    _isLoading ? 'Menyimpan...' : 'Simpan',
                  ),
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
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _identityController.dispose();
    _apiService.dispose();
    super.dispose();
  }
}