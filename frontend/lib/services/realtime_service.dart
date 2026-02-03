// ignore_for_file: unused_field

import 'dart:async';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';
import 'cart_service.dart';
import '../widgets/app_notification.dart';
import '../utils/order_status_utils.dart';

class RealtimeService {
  static IO.Socket? _socket;
  static Timer? _pollTimer;

  static final _userOrderUpdates = StreamController<Map<String, dynamic>>.broadcast();
  static final _adminNewOrder = StreamController<Map<String, dynamic>>.broadcast();
  static final _adminPendingCount = StreamController<int>.broadcast();
  static final _cartCount = StreamController<int>.broadcast();
  
  // Các luồng mới cho Realtime Admin
  static final _productUpdate = StreamController<Map<String, dynamic>>.broadcast();
  static final _categoryUpdate = StreamController<Map<String, dynamic>>.broadcast();
  static final _brandUpdate = StreamController<Map<String, dynamic>>.broadcast();
  static final _inventoryUpdate = StreamController<Map<String, dynamic>>.broadcast();
  static final _userUpdate = StreamController<Map<String, dynamic>>.broadcast();
  static final _couponUpdate = StreamController<Map<String, dynamic>>.broadcast();

  static Map<String, String> _prevUserOrderStatuses = {};
  static Set<String> _prevAdminPendingIds = {};
  static int _prevCartCount = -1;

  static Stream<Map<String, dynamic>> get userOrderUpdatesStream => _userOrderUpdates.stream;
  static Stream<Map<String, dynamic>> get adminNewOrderStream => _adminNewOrder.stream;
  static Stream<int> get adminPendingCountStream => _adminPendingCount.stream;
  static Stream<int> get cartCountStream => _cartCount.stream;
  
  static Stream<Map<String, dynamic>> get productUpdateStream => _productUpdate.stream;
  static Stream<Map<String, dynamic>> get categoryUpdateStream => _categoryUpdate.stream;
  static Stream<Map<String, dynamic>> get brandUpdateStream => _brandUpdate.stream;
  static Stream<int> get inventoryUpdateStream => _inventoryUpdate.stream.map((event) => 1); // Trả về trigger nạp lại dữ liệu
  static Stream<Map<String, dynamic>> get userUpdateStream => _userUpdate.stream;
  static Stream<Map<String, dynamic>> get couponUpdateStream => _couponUpdate.stream;

  static Future<void> init() async {
    await _initSocket();
    _startPolling();
  }

  static String get serverBaseUrl {
    final apiBase = ApiService.baseUrl;
    return apiBase.endsWith('/api') ? apiBase.substring(0, apiBase.length - 4) : apiBase;
  }

  static Future<void> _initSocket() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      final url = serverBaseUrl;
      final socket = IO.io(
        url,
        IO.OptionBuilder()
            .setTransports(['websocket'])
            .disableAutoConnect()
            .setExtraHeaders(token != null ? {'Authorization': 'Bearer $token'} : {})
            .build(),
      );
      socket.onConnect((_) {});
      socket.onError((data) {});

      // Example event names; will be no-op if backend doesn't emit them
      socket.on('order:update', (data) {
        if (data is Map) {
          final id = data['_id']?.toString() ?? data['id']?.toString() ?? '';
          final status = (data['status'] ?? '').toString().toLowerCase();
          final message = data['message']?.toString() ?? OrderStatusUtils.getNotificationMessage(id, status);
          
          final update = {
            'id': id,
            'status': status,
          };
          _userOrderUpdates.add(update);

          // ⭐ Hiển thị thông báo nổi cho khách hàng
          AppNotificationService.show(
            message,
            type: AppNotificationType.info,
            duration: const Duration(seconds: 5),
          );
        }
      });
      socket.on('order:new', (data) {
        if (data is Map) {
          final msg = data['message']?.toString() ?? "Có đơn hàng mới cần xác nhận!";
          final newOrder = {
            'id': data['_id']?.toString() ?? data['id']?.toString() ?? '',
            'orderNumber': data['orderNumber']?.toString(),
            'message': msg,
          };
          _adminNewOrder.add(newOrder);
          
          // ⭐ Hiển thị thông báo nổi cho Admin/Staff
          AppNotificationService.show(
            msg,
            type: AppNotificationType.success,
            duration: const Duration(seconds: 10),
          );
        }
      });
      
      // Lắng nghe cập nhật sản phẩm
      socket.on('product:update', (data) {
        if (data is Map) {
          _productUpdate.add(Map<String, dynamic>.from(data));
        }
      });

      // Lắng nghe cập nhật danh mục
      socket.on('category:update', (data) {
        if (data is Map) {
          _categoryUpdate.add(Map<String, dynamic>.from(data));
        }
      });

      // Lắng nghe cập nhật thương hiệu
      socket.on('brand:update', (data) {
        if (data is Map) {
          _brandUpdate.add(Map<String, dynamic>.from(data));
        }
      });

      // Lắng nghe cập nhật tồn kho (Nhập/Xuất)
      socket.on('inventory:update', (data) {
        if (data is Map) {
          _inventoryUpdate.add(Map<String, dynamic>.from(data));
        }
      });

      // Lắng nghe cập nhật người dùng/nhân viên
      socket.on('user:update', (data) {
        if (data is Map) {
          _userUpdate.add(Map<String, dynamic>.from(data));
        }
      });

      // Lắng nghe cập nhật mã giảm giá
      socket.on('coupon:update', (data) {
        if (data is Map) {
          _couponUpdate.add(Map<String, dynamic>.from(data));
        }
      });

      socket.on('cart:updated', (_) async {
        final count = await CartService.getCartItemCount();
        _cartCount.add(count);
      });

      socket.connect();
      _socket = socket;
    } catch (_) {
      // Ignore errors; fallback to polling
    }
  }

  static void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null || token.isEmpty) {
        return;
      }
      await _pollUserOrders();
      await _pollAdminOrders();
      await _pollCart();
    });
  }

  static Future<void> _pollUserOrders() async {
    try {
      final res = await ApiService.get('/order/my-orders');
      if (res != null && res['success'] == true) {
        final List<dynamic> orders = res['data'] ?? [];
        final Map<String, String> current = {};
        for (final o in orders) {
          final id = o['_id']?.toString() ?? '';
          final status = (o['status'] ?? '').toString().toLowerCase();
          current[id] = status;
          final prev = _prevUserOrderStatuses[id];
          if (prev == null || prev != status) {
            _userOrderUpdates.add({'id': id, 'status': status});
            
            // ⭐ Nếu có thay đổi trạng thái trong lúc polling, hiển thị thông báo
            if (prev != null) {
              AppNotificationService.show(
                OrderStatusUtils.getNotificationMessage(id, status),
                type: AppNotificationType.info,
              );
            }
          }
        }
        _prevUserOrderStatuses = current;
      }
    } catch (_) {}
  }

  static Future<void> _pollAdminOrders() async {
    try {
      // Chỉ poll admin khi có token và là staff/admin
      final prefs = await SharedPreferences.getInstance();
      final role = prefs.getString('user_role') ?? 'buyer';
      if (!(role == 'admin' || role == 'staff')) {
        return;
      }
      final res = await ApiService.get('/order/admin/all');
      if (res != null && res['success'] == true) {
        final List<dynamic> orders = res['data'] ?? [];
        final Set<String> currentPending = {};
        for (final o in orders) {
          final id = o['_id']?.toString() ?? '';
          final status = (o['status'] ?? '').toString().toLowerCase();
          if (status == 'pending') {
            currentPending.add(id);
            if (!_prevAdminPendingIds.contains(id)) {
              final msg = "Có đơn hàng mới #${o['orderNumber'] ?? 'N/A'} cần xác nhận!";
              _adminNewOrder.add({
                'id': id,
                'orderNumber': o['orderNumber'],
                'message': msg,
              });
              
              // Chỉ thông báo nếu đây không phải lần đầu chạy (tránh spam khi vừa mở app)
              if (_prevAdminPendingIds.isNotEmpty) {
                AppNotificationService.show(
                  msg,
                  type: AppNotificationType.success,
                );
              }
            }
          }
        }
        if (_prevAdminPendingIds.length != currentPending.length) {
          _adminPendingCount.add(currentPending.length);
        }
        _prevAdminPendingIds = currentPending;
      }
    } catch (_) {}
  }

  static Future<void> _pollCart() async {
    try {
      final count = await CartService.getCartItemCount();
      if (_prevCartCount != count) {
        _prevCartCount = count;
        _cartCount.add(count);
      }
    } catch (_) {}
  }
}
