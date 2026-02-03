import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';

class CartService {
  static String get baseUrl => ApiService.baseUrl;
  static const String _guestKey = 'guest_cart';

  // Lấy token từ SharedPreferences
  static Future<String?> _getToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      print("🔑 Token: ${token != null ? 'Có' : 'Không có'}");
      return token;
    } catch (e) {
      print("❌ Lỗi lấy token: $e");
      return null;
    }
  }

  // Thêm sản phẩm vào giỏ hàng
  static Future<bool> addToCart({
    required String productId,
    required String variantId,
    int quantity = 1,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) {
        // Lưu giỏ hàng khách
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(_guestKey);
        List<Map<String, dynamic>> items = [];
        if (raw != null) {
          try {
            items = List<Map<String, dynamic>>.from(jsonDecode(raw));
          } catch (_) {}
        }
        final idx = items.indexWhere((e) => e['variantId'] == variantId);
        if (idx >= 0) {
          items[idx]['quantity'] = (items[idx]['quantity'] ?? 1) + quantity;
        } else {
          items.add({
            'productId': productId,
            'variantId': variantId,
            'quantity': quantity,
          });
        }
        await prefs.setString(_guestKey, jsonEncode(items));
        return true;
      }

      final requestBody = {
        'productId': productId,
        'variantId': variantId,
        'quantity': quantity,
      };
      final res = await ApiService.post('/cart/add', data: requestBody);
      if (res is Map<String, dynamic>) {
        return res['success'] == true;
      }
      return false;
    } catch (e, stackTrace) {
      print("❌ EXCEPTION in addToCart: $e");
      print("❌ Stack trace: $stackTrace");
      return false;
    } finally {
    }
  }

  // Lấy giỏ hàng
  static Future<Map<String, dynamic>?> getCart() async {
    try {
      final token = await _getToken();
      if (token == null) {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(_guestKey);
        if (raw == null) {
          return {
            'success': true,
            'isValid': true,
            'data': {'items': [], 'totalAmount': 0, 'itemCount': 0}
          };
        }
        List<Map<String, dynamic>> items = [];
        try {
          items = List<Map<String, dynamic>>.from(jsonDecode(raw));
        } catch (_) {}
        
        final normalized = items.map((e) => {
          'product': e['productId'],
          'variant': e['variantId'],
          'quantity': e['quantity'] ?? 1,
          'price': e['price'] ?? 0,
          'totalPrice': (e['price'] ?? 0) * (e['quantity'] ?? 1),
        }).toList();

        // Enrich dữ liệu từ API public để hiển thị tên, ảnh, giá cho khách
        try {
          for (final item in normalized) {
            final pid = item['product']?.toString();
            final vid = item['variant']?.toString();
            if (pid == null) continue;
            final url = Uri.parse("$baseUrl/products/$pid");
            final res = await http.get(url);
            if (res.statusCode == 200) {
              final body = jsonDecode(res.body);
              final data = body is Map ? (body['data'] ?? body) : null;
              if (data is Map<String, dynamic>) {
                item['productName'] = data['productname'] ?? data['name'] ?? 'Sản phẩm không tên';
                if (data['images'] is List && (data['images'] as List).isNotEmpty) {
                  item['productImage'] = (data['images'] as List).first;
                }
                if (vid != null && data['variants'] is List) {
                  final variants = List<Map<String, dynamic>>.from(data['variants']);
                  final match = variants.firstWhere(
                    (v) => v['_id']?.toString() == vid,
                    orElse: () => {},
                  );
                  if (match.isNotEmpty) {
                    item['color'] = match['color'];
                    item['size'] = match['size'];
                    item['stock'] = match['stock'] ?? 0;
                    item['hasSerial'] = match['hasSerial'] ?? false;
                    final price = (match['price'] is num) ? (match['price'] as num).toDouble() : 0.0;
                    if (price > 0) {
                      item['price'] = price;
                      item['totalPrice'] = price * (item['quantity'] as int);
                    }
                  }
                }
                if ((item['price'] ?? 0) == 0 && data['basePrice'] != null) {
                  final base = (data['basePrice'] is num) ? (data['basePrice'] as num).toDouble() : 0.0;
                  item['price'] = base;
                  item['totalPrice'] = base * (item['quantity'] as int);
                }
              }
            }
          }
        } catch (_) {}

        final totalAmount = normalized.fold<double>(0, (sum, e) => sum + (e['totalPrice'] as num).toDouble());
        final itemCount = normalized.fold<int>(0, (sum, e) => sum + (e['quantity'] as int));

        return {
          'success': true,
          'isValid': true,
          'data': {
            'items': normalized,
            'totalAmount': totalAmount,
            'itemCount': itemCount
          }
        };
      }

      final res = await ApiService.get('/cart/validate');
      return res is Map<String, dynamic> ? res : null;
    } catch (e) {
      print("❌ Lỗi lấy giỏ hàng: $e");
      return null;
    }
  }

  // Cập nhật số lượng
  static Future<bool> updateCartItem({
    required String variantId,
    required int quantity,
  }) async {
    try {
      final token = await _getToken();
      if (token == null) {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(_guestKey);
        if (raw == null) return false;
        List<Map<String, dynamic>> items = [];
        try {
          items = List<Map<String, dynamic>>.from(jsonDecode(raw));
        } catch (_) {}
        final idx = items.indexWhere((e) => e['variantId'] == variantId);
        if (idx >= 0) {
          items[idx]['quantity'] = quantity;
          await prefs.setString(_guestKey, jsonEncode(items));
          return true;
        }
        return false;
      }

      final res = await ApiService.put(
        '/cart/update',
        data: {'variantId': variantId, 'quantity': quantity},
      );
      if (res is Map<String, dynamic>) {
        return res['success'] == true;
      }
      return false;
    } catch (e) {
      print("❌ Lỗi cập nhật giỏ hàng: $e");
      return false;
    }
  }

  // Xóa sản phẩm
  static Future<bool> removeFromCart(String variantId) async {
    try {
      final token = await _getToken();
      if (token == null) {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(_guestKey);
        if (raw == null) return false;
        List<Map<String, dynamic>> items = [];
        try {
          items = List<Map<String, dynamic>>.from(jsonDecode(raw));
        } catch (_) {}
        items.removeWhere((e) => e['variantId'] == variantId);
        await prefs.setString(_guestKey, jsonEncode(items));
        return true;
      }

      final res = await ApiService.delete('/cart/remove/$variantId');
      if (res is Map<String, dynamic>) {
        return res['success'] == true;
      }
      return false;
    } catch (e) {
      print("❌ Lỗi xóa khỏi giỏ hàng: $e");
      return false;
    }
  }

  // Lấy số lượng sản phẩm trong giỏ
  static Future<int> getCartItemCount() async {
    try {
      final res = await getCart();
      if (res != null && res['data'] != null) {
        final cart = res['data'];
        // Kiểm tra tính nhất quán: nếu items rỗng thì count phải là 0
        if (cart['items'] is List && (cart['items'] as List).isEmpty) {
          return 0;
        }

        if (cart['itemCount'] != null) {
          return cart['itemCount'] as int;
        }

        // Fallback: tự tính tổng quantity nếu backend không trả về itemCount
        if (cart['items'] is List) {
          return (cart['items'] as List).fold<int>(0, (sum, e) => sum + _parseInt(e['quantity']));
        }
      }
      return 0;
    } catch (e) {
      return 0;
    }
  }

  static int _parseInt(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  // Đồng bộ giỏ khách lên server sau khi đăng nhập
  static Future<void> syncGuestCartToServer() async {
    try {
      final token = await _getToken();
      if (token == null) return;
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_guestKey);
      if (raw == null) return;
      List<Map<String, dynamic>> items = [];
      try {
        items = List<Map<String, dynamic>>.from(jsonDecode(raw));
      } catch (_) {}
      for (final item in items) {
        final pid = item['productId']?.toString();
        final vid = item['variantId']?.toString();
        final qty = (item['quantity'] ?? 1) as int;
        if (pid != null && vid != null) {
          await addToCart(productId: pid, variantId: vid, quantity: qty);
        }
      }
      // Xóa giỏ khách sau khi sync
      await prefs.remove(_guestKey);
    } catch (_) {}
  }
}
