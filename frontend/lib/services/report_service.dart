import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

class ReportService {
  final String baseUrl = "${ApiService.baseUrl}/reports"; 

  // Helper lấy Header có chứa Token
  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");
    final headers = {"Content-Type": "application/json"};
    if (token != null) headers["Authorization"] = "Bearer $token";
    return headers;
  }

  // 1. Lấy Thống kê Tổng quan (Dashboard)
  Future<Map<String, dynamic>> getDashboardStats() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(Uri.parse("$baseUrl/dashboard"), headers: headers);

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        return body['data'];
      } else {
        throw Exception("Lỗi tải thống kê: ${response.body}");
      }
    } catch (e) {
      // print("Error getDashboardStats: $e");
      rethrow;
    }
  }

  // 2. Lấy Báo cáo Doanh thu (Biểu đồ)
  // period: 'day', 'month', 'year'
  Future<List<dynamic>> getRevenueReport({String period = 'day'}) async {
    try {
      final headers = await _getHeaders();
      // Gọi API: /api/reports/revenue?period=day
      final response = await http.get(
        Uri.parse("$baseUrl/revenue?period=$period"), 
        headers: headers
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        return body['data'] as List<dynamic>;
      } else {
        throw Exception("Lỗi tải biểu đồ: ${response.body}");
      }
    } catch (e) {
      // print("Error getRevenueReport: $e");
      return []; // Trả về list rỗng nếu lỗi để không crash app
    }
  }

  // 3. Lấy Top Sản phẩm bán chạy
  Future<List<dynamic>> getTopSellingProducts({int limit = 5}) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse("$baseUrl/top-products?limit=$limit"), 
        headers: headers
      );

      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        return body['data'] as List<dynamic>;
      } else {
        throw Exception("Lỗi tải top sản phẩm: ${response.body}");
      }
    } catch (e) {
      // print("Error getTopSellingProducts: $e");
      return [];
    }
  }
}
