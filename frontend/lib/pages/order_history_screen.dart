import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../widgets/app_notification.dart';
import '../utils/order_status_utils.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  bool _isLoading = true;
  List<dynamic> _orders = [];

  // Getter để lấy base URL server (đã bỏ /api)
  String get _serverBaseUrl => ApiService.imageUrl;

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    try {
      // Lấy token từ SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");

      final url = "${ApiService.baseUrl}/order/my-orders";
      debugPrint("Load Orders URL: $url");

      final response = await http.get(
        Uri.parse(url),
        headers: {
          "Content-Type": "application/json",
          if (token != null && token.isNotEmpty) "Authorization": "Bearer $token",
        },
      );

      debugPrint("Load Orders Status: ${response.statusCode}");

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          setState(() {
            _orders = data['data'];
            _isLoading = false;
          });
        } else {
          if (mounted) {
            AppNotificationService.show(data['message'] ?? "Lỗi tải đơn hàng", type: AppNotificationType.error);
          }
          setState(() => _isLoading = false);
        }
      } else {
        if (mounted) {
          AppNotificationService.show("Lỗi server: ${response.statusCode}", type: AppNotificationType.error);
        }
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint("Error loading orders: $e");
      if (mounted) {
        AppNotificationService.show("Lỗi kết nối: $e", type: AppNotificationType.error);
      }
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Lấy kích thước màn hình
    final size = MediaQuery.of(context).size;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text("Lịch sử đơn hàng", style: TextStyle(color: theme.colorScheme.primary)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: theme.iconTheme.color),
      ),
      body: Stack(
        children: [
          // Bỏ hiệu ứng hạt
          
          // Content
          _isLoading 
              ? Center(child: CircularProgressIndicator(color: theme.colorScheme.primary))
              : _orders.isEmpty 
                  ? Center(child: Text("Bạn chưa có đơn hàng nào", style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7))))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 100, 16, 20),
                      itemCount: _orders.length,
                      itemBuilder: (context, index) {
                        final order = _orders[index];
                        return _buildOrderCard(order);
                      },
                    ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(dynamic order) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final orderId = order['_id']?.toString() ?? '';
    final shortId = orderId.isEmpty
        ? 'UNKNOWN'
        : (orderId.length >= 6 ? orderId.substring(orderId.length - 6).toUpperCase() : orderId.toUpperCase());
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withOpacity(0.6) : theme.cardColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 10,
            offset: const Offset(0, 5),
          )
        ]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Mã đơn + Trạng thái
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Đơn hàng #$shortId",
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: OrderStatusUtils.getStatusColor(order['status']).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: OrderStatusUtils.getStatusColor(order['status']).withOpacity(0.5)),
                ),
                child: Text(
                  OrderStatusUtils.getStatusText(order['status']),
                  style: TextStyle(
                    color: OrderStatusUtils.getStatusColor(order['status']),
                    fontSize: 12,
                    fontWeight: FontWeight.bold
                  ),
                ),
              )
            ],
          ),
          Divider(color: theme.dividerColor, height: 30),
          
          // List Items
          if (order['items'] != null)
            ...(order['items'] as List).map((item) => _buildOrderItem(item)),

          Divider(color: theme.dividerColor, height: 30),
          
          // Footer: Ngày đặt + Tổng tiền
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                order['createdAt'] != null 
                    ? DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(order['createdAt']).toLocal())
                    : "---",
                style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6), fontSize: 12),
              ),
              Text(
                "${NumberFormat.currency(locale: 'vi_VN', symbol: '').format(order['totalAmount'] ?? 0)}đ",
                style: TextStyle(
                  color: theme.textTheme.bodyMedium?.color,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          
          // Nút hủy đơn hàng (Chỉ hiện khi trạng thái là pending)
          if (order['status'] == 'pending') ...[
            const SizedBox(height: 15),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  final id = order['_id']?.toString() ?? '';
                  if (id.isEmpty) {
                    AppNotificationService.show("Không thể hủy: mã đơn không hợp lệ", type: AppNotificationType.error);
                    return;
                  }
                  _showCancelDialog(id);
                },
                icon: const Icon(Icons.cancel_outlined, color: Colors.redAccent),
                label: const Text("Hủy đơn hàng", style: TextStyle(color: Colors.redAccent)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.redAccent),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showCancelDialog(String orderId) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        title: Text("Hủy đơn hàng", style: TextStyle(color: Theme.of(context).textTheme.titleMedium?.color)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Bạn có chắc muốn hủy đơn hàng này không?", 
              style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7))
            ),
            const SizedBox(height: 10),
            Text(
              "Lý do hủy:", 
              style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold)
            ),
            const SizedBox(height: 8),
            TextField(
              controller: reasonController,
              style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
              maxLines: 3,
              decoration: InputDecoration(
                hintText: "Nhập lý do hủy đơn...",
                hintStyle: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.5)),
                filled: true,
                fillColor: Theme.of(context).cardColor.withOpacity(0.7),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Theme.of(context).dividerColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderSide: BorderSide(color: Theme.of(context).colorScheme.primary),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text("Đóng", style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.6))),
          ),
          ElevatedButton(
            onPressed: () {
              if (reasonController.text.trim().isEmpty) {
                AppNotificationService.show("Vui lòng nhập lý do hủy!", type: AppNotificationType.warning);
                return;
              }
              _cancelOrder(orderId, reasonController.text.trim());
            },
            style: ElevatedButton.styleFrom(backgroundColor: Theme.of(context).colorScheme.error, foregroundColor: Theme.of(context).colorScheme.onError),
            child: const Text("Xác nhận hủy"),
          ),
        ],
      ),
    );
  }

  Future<void> _cancelOrder(String orderId, String reason) async {
    // Đóng dialog nhập lý do
    Navigator.pop(context);
    
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");

      final url = "${ApiService.baseUrl}/order/$orderId/cancel";
      debugPrint("Calling Cancel Order API: $url");
      debugPrint("Reason: $reason");

      final response = await http.put(
        Uri.parse(url),
        headers: {
          "Content-Type": "application/json",
          if (token != null && token.isNotEmpty) "Authorization": "Bearer $token",
        },
        body: jsonEncode({"reason": reason}),
      );

      debugPrint("Cancel Order Response Code: ${response.statusCode}");
      debugPrint("Cancel Order Response Body: ${response.body}");

      dynamic data;
      try {
        data = jsonDecode(response.body);
      } catch (e) {
        // Nếu không parse được JSON, ném lỗi với body gốc để debug
        throw Exception("Lỗi phản hồi từ server (${response.statusCode}): ${response.body}");
      }

      if (response.statusCode == 200 && data['success'] == true) {
        if (mounted) {
          AppNotificationService.show("Đã hủy đơn hàng thành công", type: AppNotificationType.success);
        }
        _loadOrders(); // Tải lại danh sách
      } else {
        if (mounted) {
          _showErrorDialog(data['message'] ?? "Hủy thất bại (Lỗi ${response.statusCode})");
        }
      }
    } catch (e) {
      debugPrint("Error canceling order: $e");
      if (mounted) {
        // Hiển thị chi tiết lỗi để user chụp ảnh gửi lại
        _showErrorDialog("Đã xảy ra lỗi:\n$e");
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Lỗi", style: TextStyle(color: Colors.red)),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Đóng"),
          )
        ],
      ),
    );
  }

  Widget _buildOrderItem(dynamic item) {
    final theme = Theme.of(context);
    final imageUrl = _processImageUrl(item['productImage']);
    final productId = item['product']; // ID sản phẩm

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          // Hiển thị ảnh (Sử dụng Widget riêng để xử lý fallback)
          _OrderItemImage(
            initialUrl: imageUrl,
            productId: productId is String ? productId : null,
            serverBaseUrl: _serverBaseUrl,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['productName'] ?? "Sản phẩm",
                  style: TextStyle(color: theme.textTheme.bodyMedium?.color, fontWeight: FontWeight.w500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  "x${item['quantity']}",
                  style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            "${NumberFormat.currency(locale: 'vi_VN', symbol: '').format(item['price'])}đ",
            style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
          )
        ],
      ),
    );
  }

  /// Xử lý URL ảnh để hiển thị đúng trên mọi thiết bị
  String _processImageUrl(dynamic rawImage) {
    if (rawImage == null) return "";

    // 1. Xử lý nếu dữ liệu là List
    if (rawImage is List && rawImage.isNotEmpty) {
      rawImage = rawImage[0];
    }

    String img = rawImage.toString().trim();

    // 2. Lọc giá trị rác
    if (img.isEmpty || img == "null" || img == "undefined") return "";

    // 3. Xử lý nếu là JSON String (ví dụ '["url1", "url2"]')
    if (img.startsWith('[') && img.endsWith(']')) {
      try {
        List<dynamic> parsedList = jsonDecode(img);
        if (parsedList.isNotEmpty) {
          img = parsedList[0].toString();
        }
      } catch (e) {
        debugPrint("Lỗi parse ảnh JSON: $e");
      }
    }

    // 4. Xóa chuỗi "undefined" nếu bị dính vào
    if (img.contains("undefined")) {
      img = img.replaceFirst("undefined", "");
    }
    
    // 5. Chuẩn hóa đường dẫn (thay backslash bằng forward slash cho Windows)
    img = img.replaceAll(r'\', '/');

    if (img.isEmpty) return "";

    // 6. Nếu là ảnh online (http/https) -> Trả về luôn
    if (img.startsWith("http")) {
      return _fixLocalhostForAndroid(img);
    }

    // 7. Xử lý đường dẫn tương đối
    // Đảm bảo đường dẫn luôn bắt đầu bằng /
    if (!img.startsWith('/')) {
      img = '/$img';
    }

    // 8. Tự động thêm prefix /uploads/products/ nếu thiếu (trường hợp chỉ lưu tên file)
    // Kiểm tra xem có chứa 'uploads' chưa. Nếu chưa và không phải http, khả năng cao là tên file.
    // Loại trừ các trường hợp file hệ thống hoặc assets nếu có (nhưng ở đây là product image)
    if (!img.contains('/uploads/') && !img.contains('assets/')) {
       // Nếu img bắt đầu bằng /, ta chèn vào sau nó
       // Ví dụ: /abc.jpg -> /uploads/products/abc.jpg
       img = "/uploads/products$img";
    }

    return "$_serverBaseUrl$img";
  }

  /// Hàm sửa lỗi localhost trên Android Emulator (10.0.2.2)
  String _fixLocalhostForAndroid(String url) {
    // Chỉ xử lý nếu server URL đang dùng 10.0.2.2 (tức là đang chạy Android Emulator)
    if (_serverBaseUrl.contains("10.0.2.2")) {
      if (url.contains("localhost")) {
        return url.replaceFirst("localhost", "10.0.2.2");
      } else if (url.contains("127.0.0.1")) {
        return url.replaceFirst("127.0.0.1", "10.0.2.2");
      }
    }
    return url;
  }
}

/// Widget hiển thị ảnh item với khả năng fallback thông minh
class _OrderItemImage extends StatefulWidget {
  final String initialUrl;
  final String? productId;
  final String serverBaseUrl;

  const _OrderItemImage({
    super.key,
    required this.initialUrl,
    required this.productId,
    required this.serverBaseUrl,
  });

  @override
  State<_OrderItemImage> createState() => _OrderItemImageState();
}

class _OrderItemImageState extends State<_OrderItemImage> {
  late String _imageUrl;
  bool _isLoading = false;
  bool _hasError = false;
  bool _attemptedFetch = false;

  @override
  void initState() {
    super.initState();
    _imageUrl = widget.initialUrl;
    
    // Nếu URL ban đầu rỗng và có productId, fetch ngay
    if (_imageUrl.isEmpty && widget.productId != null) {
      _fetchProductImage();
    }
  }

  Future<void> _fetchProductImage() async {
    if (widget.productId == null || _attemptedFetch) return;
    
    if (mounted) setState(() {
      _isLoading = true;
      _attemptedFetch = true;
    });

    try {
      final uri = Uri.parse("${widget.serverBaseUrl}/products/${widget.productId}");
      final res = await http.get(uri);
      
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        dynamic productData = data;
        if (data['data'] != null) productData = data['data'];
        
        String? newImg;
        if (productData['images'] is List && (productData['images'] as List).isNotEmpty) {
          newImg = productData['images'][0];
        } else if (productData['image'] is String) {
          newImg = productData['image'];
        }

        if (newImg != null && newImg.isNotEmpty) {
           final processed = _processNewImage(newImg);
           if (mounted) {
             setState(() {
               _imageUrl = processed;
               _hasError = false;
               _isLoading = false;
             });
             return;
           }
        }
      }
    } catch (e) {
      debugPrint("Lỗi fetch ảnh sản phẩm fallback: $e");
    }

    if (mounted) setState(() => _isLoading = false);
  }

  String _processNewImage(String img) {
    if (img.contains("undefined")) img = img.replaceFirst("undefined", "");
    img = img.replaceAll(r'\', '/');
    if (img.startsWith("http")) return _fixLocalhost(img);
    if (!img.startsWith('/')) img = '/$img';
    if (!img.contains('/uploads/') && !img.contains('assets/')) img = "/uploads/products$img";
    return _fixLocalhost("${widget.serverBaseUrl}$img");
  }

  String _fixLocalhost(String url) {
    if (widget.serverBaseUrl.contains("10.0.2.2")) {
      return url.replaceFirst("localhost", "10.0.2.2").replaceFirst("127.0.0.1", "10.0.2.2");
    }
    return url;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: 50, height: 50, color: Colors.white10,
          child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).colorScheme.secondary)))
        )
      );
    }

    if (_imageUrl.isEmpty || _hasError) {
      // Nếu chưa fetch, thử fetch 1 lần
      if (!_attemptedFetch && widget.productId != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _fetchProductImage());
        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Container(
            width: 50, height: 50, color: Colors.white10,
            child: Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).colorScheme.secondary)))
          )
        );
      }
      
      return ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: 50, height: 50, color: Colors.white10,
          child: const Center(child: Icon(Icons.image_not_supported, color: Colors.white24, size: 24))
        )
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 50, height: 50, color: Colors.white10,
        child: Image.network(
          _imageUrl,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) {
            // Nếu ảnh lỗi, thử fetch lại từ API nếu chưa fetch
            if (!_attemptedFetch && widget.productId != null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                 if (mounted) {
                   setState(() => _hasError = true); // Đánh dấu lỗi tạm thời
                   _fetchProductImage(); 
                 }
              });
              return Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).colorScheme.secondary)));
            }
            return const Center(child: Icon(Icons.broken_image, color: Colors.white24, size: 24));
          },
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).colorScheme.secondary),
              ),
            );
          },
        ),
      ),
    );
  }
}
