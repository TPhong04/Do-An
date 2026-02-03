import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/app_notification.dart';
import '../pages/login_screen.dart';
import 'auth_service.dart';

class ApiService {
  static bool _navigatingToLogin = false;
  static String? _overrideBaseUrl;
  static String get baseUrl {
    if (_overrideBaseUrl != null) return _overrideBaseUrl!;
    String url = '';
    if (kIsWeb) {
      url = 'http://localhost:5000/api';
    } else {
      switch (defaultTargetPlatform) {
        case TargetPlatform.android:
          url = 'http://10.0.2.2:5000/api';
          break;
        case TargetPlatform.iOS:
        default:
          url = 'http://localhost:5000/api';
          break;
      }
    }
    // Đảm bảo baseUrl KHÔNG kết thúc bằng / để tránh lỗi 2 dấu gạch chéo khi nối chuỗi thủ công
    return url.endsWith('/') ? url.substring(0, url.length - 1) : url;
  }

  // Lấy URL gốc (bỏ /api) để dùng cho việc load ảnh
  static String get imageUrl {
    String url = baseUrl;
    if (url.endsWith('/api')) {
      return url.substring(0, url.length - 4);
    }
    return url;
  }

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(milliseconds: 5000),
      receiveTimeout: const Duration(milliseconds: 3000),
      headers: {
        "Content-Type": "application/json",
      },
    ),
  );

  static void configureBaseUrl(String url) {
    _overrideBaseUrl = url;
  }

  // Hàm khởi tạo để gán Token và xử lý 401
  static Future<void> init() async {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('token');
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (DioException e, handler) async {
        if (e.response?.statusCode == 401) {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('token');
          if (token != null && token.isNotEmpty) {
            await AuthService.logout();
            AppNotificationService.show("Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.", type: AppNotificationType.warning);
            final ctx = AppNotificationService.navigatorKey.currentContext;
            if (ctx != null) {
              if (!_navigatingToLogin) {
                _navigatingToLogin = true;
                Navigator.push(
                  ctx,
                  MaterialPageRoute(builder: (_) => const LoginScreen(returnOnSuccess: true)),
                );
                Future.delayed(const Duration(seconds: 2), () => _navigatingToLogin = false);
              }
            }
          }
        }
        handler.next(e);
      },
    ));
  }

  // --- CÁC HÀM GỌI API ---

  // 1. GET (Lấy dữ liệu)
  static Future<dynamic> get(String endpoint) async {
    try {
      final response = await _dio.get(endpoint);
      return response.data;
    } on DioException catch (e) {
      return _handleError(e);
    }
  }

  // 2. POST (Gửi dữ liệu - Tạo đơn hàng, Login...)
  static Future<dynamic> post(String endpoint, {Map<String, dynamic>? data}) async {
    try {
      final response = await _dio.post(endpoint, data: data);
      return response.data;
    } on DioException catch (e) {
      return _handleError(e);
    }
  }

  static Future<dynamic> put(String endpoint, {Map<String, dynamic>? data}) async {
    try {
      final response = await _dio.put(endpoint, data: data);
      return response.data;
    } on DioException catch (e) {
      return _handleError(e);
    }
  }

  static Future<dynamic> delete(String endpoint) async {
    try {
      final response = await _dio.delete(endpoint);
      return response.data;
    } on DioException catch (e) {
      return _handleError(e);
    }
  }

  // Xử lý lỗi trả về định dạng chuẩn
  static dynamic _handleError(DioException e) {
    if (e.response != null) {
      // Check if response data is a Map
      final data = e.response?.data;
      if (data is Map<String, dynamic>) {
         return {
          'success': false, 
          'message': data['message'] ?? 'Lỗi không xác định'
        };
      }
      // If data is NOT a Map (e.g. HTML string, or plain text)
      // We should return a generic error message instead of crashing or showing HTML
      return {
        'success': false, 
        'message': 'Máy chủ phản hồi không đúng định dạng (có thể đang bảo trì)'
      };
    } else {
      // Lỗi mạng hoặc server sập
      return {'success': false, 'message': 'Không thể kết nối đến máy chủ'};
    }
  }
}
