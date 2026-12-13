class ApiConstants {
  static const String baseUrl = 'http://127.0.0.1:8000/api';

  static const String login = '$baseUrl/login';
  static const String logout = '$baseUrl/logout';
  static const String user = '$baseUrl/user';

  static const String rooms = '$baseUrl/rooms';
  static const String rentals = '$baseUrl/rentals';
  static const String tenants = '$baseUrl/tenants';
  static const String tenantProfile = '$baseUrl/tenant/profile';
  static const String bills = '$baseUrl/bills';
  static const String tenantPayments = '$baseUrl/tenant/payments';
  static const String payments = '$baseUrl/payments';
  static const String complaints = '$baseUrl/complaints';
  static const String announcements = '$baseUrl/announcements';
  static const String messages = '$baseUrl/messages';

  static const String storageUrl = 'http://127.0.0.1:8000/storage';
}
