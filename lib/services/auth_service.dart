import '../core/constants/api_constants.dart';
import 'api_service.dart';
import 'storage_service.dart';

class AuthService {
  final ApiService _apiService;
  final StorageService _storageService;

  AuthService({
    ApiService? apiService,
    StorageService? storageService,
  })  : _apiService = apiService ?? ApiService(),
        _storageService = storageService ?? StorageService();

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await _apiService.post(
      ApiConstants.login,
      body: {
        'email': email,
        'password': password,
      },
    );

    final user = response['user'];

    if (user is! Map) {
      throw Exception('Data pengguna tidak valid.');
    }

    final token = response['token'];
    final role = user['role'];
    final name = user['name'];
    final userEmail = user['email'];

    if (token is! String ||
        role is! String ||
        name is! String ||
        userEmail is! String) {
      throw Exception('Respons login tidak lengkap.');
    }

    if (role != 'admin' && role != 'tenant') {
      throw Exception('Role akun tidak dikenali.');
    }

    await _storageService.saveSession(
      token: token,
      role: role,
      name: name,
      email: userEmail,
    );

    return Map<String, dynamic>.from(user);
  }

  Future<void> logout() async {
    final token = await _storageService.getToken();

    try {
      if (token != null) {
        await _apiService.post(
          ApiConstants.logout,
          token: token,
        );
      }
    } finally {
      await _storageService.clearSession();
    }
  }

  Future<String?> getSavedRole() {
    return _storageService.getRole();
  }

  Future<String?> getSavedToken() {
    return _storageService.getToken();
  }
}