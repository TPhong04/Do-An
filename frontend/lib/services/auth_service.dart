import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AuthService {
  // 1. Lưu thông tin User và Role
  static Future<void> saveUser(Map<String, dynamic> responseBody) async {
    final prefs = await SharedPreferences.getInstance();

    final Map<String, dynamic> data = (responseBody['data'] is Map<String, dynamic>)
        ? responseBody['data']
        : responseBody;
    final Map<String, dynamic> userData = (data['user'] is Map<String, dynamic>)
        ? data['user']
        : data;
    
    String? token = data['accessToken'] ?? responseBody['accessToken'] ?? userData['accessToken'] ?? userData['token'] ?? responseBody['token'];
    if (token != null) {
      await prefs.setString('token', token);
    }
    
    await prefs.setString('user_data', jsonEncode(userData));
    
    String role = (userData['role'] ?? 'buyer').toString();
    await prefs.setString('user_role', role);
    
    bool isAdmin = (role == 'admin'); 
    await prefs.setBool('is_admin', isAdmin);
  }

  // 2. Lấy Role hiện tại
  static Future<String> getRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_role') ?? 'buyer';
  }

  // 3. Kiểm tra các quyền cụ thể
  static Future<bool> isAdmin() async {
    final role = await getRole();
    return role == 'admin';
  }

  static Future<bool> isStaff() async {
    final role = await getRole();
    return role == 'staff' || role == 'admin';
  }

  static Future<bool> isSeller() async {
    final role = await getRole();
    return role == 'seller';
  }

  // 4. Lấy thông tin User
  static Future<Map<String, dynamic>?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final String? userStr = prefs.getString('user_data');
    if (userStr == null) return null;
    return jsonDecode(userStr);
  }

  // 4. Đăng xuất
  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear(); // Xóa sạch dữ liệu
  }

  // --- 5. HÀM MỚI: KIỂM TRA ĐÃ ĐĂNG NHẬP CHƯA ---
  // Hàm này giúp main.dart biết nên chuyển hướng vào Home hay Login
  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    // Kiểm tra xem có token trong bộ nhớ không
    String? token = prefs.getString('token');
    return token != null && token.isNotEmpty;
  }
}
