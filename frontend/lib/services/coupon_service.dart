import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

class CouponService {
  static String get baseUrl => "${ApiService.baseUrl}/coupons";

  // Lấy danh sách mã giảm giá (Admin)
  static Future<List<dynamic>> getAllCoupons() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");

      final headers = {"Content-Type": "application/json"};
      if (token != null) headers["Authorization"] = "Bearer $token";
      final response = await http.get(Uri.parse(baseUrl), headers: headers);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data'] ?? [];
      }
      return [];
    } catch (e) {
      print("Error fetching coupons: $e");
      return [];
    }
  }

  // Tạo mã mới
  static Future<Map<String, dynamic>> createCoupon(Map<String, dynamic> couponData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");

      final headers = {"Content-Type": "application/json"};
      if (token != null) headers["Authorization"] = "Bearer $token";
      final response = await http.post(Uri.parse(baseUrl), headers: headers, body: jsonEncode(couponData));

      return jsonDecode(response.body);
    } catch (e) {
      return {"success": false, "message": e.toString()};
    }
  }

  // Cập nhật mã
  static Future<Map<String, dynamic>> updateCoupon(String id, Map<String, dynamic> couponData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");

      final headers = {"Content-Type": "application/json"};
      if (token != null) headers["Authorization"] = "Bearer $token";
      final response = await http.put(Uri.parse("$baseUrl/$id"), headers: headers, body: jsonEncode(couponData));

      return jsonDecode(response.body);
    } catch (e) {
      return {"success": false, "message": e.toString()};
    }
  }

  // Xóa mã
  static Future<Map<String, dynamic>> deleteCoupon(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");

      final headers = {"Content-Type": "application/json"};
      if (token != null) headers["Authorization"] = "Bearer $token";
      final response = await http.delete(Uri.parse("$baseUrl/$id"), headers: headers);

      return jsonDecode(response.body);
    } catch (e) {
      return {"success": false, "message": e.toString()};
    }
  }

  // Áp dụng mã (User)
  static Future<Map<String, dynamic>> applyCoupon(String code, double totalCartPrice) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");

      final headers = {"Content-Type": "application/json"};
      if (token != null) headers["Authorization"] = "Bearer $token";
      final response = await http.post(Uri.parse("$baseUrl/apply-coupon"), headers: headers, body: jsonEncode({"code": code, "totalCartPrice": totalCartPrice}));

      return jsonDecode(response.body);
    } catch (e) {
      return {"isValid": false, "message": e.toString()};
    }
  }
}
