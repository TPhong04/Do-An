import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'checkout_screen.dart';
import 'login_screen.dart';
import 'home_screen.dart';
import '../widgets/top_header.dart';
import '../services/api_service.dart';
import '../services/cart_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../widgets/app_notification.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> cartItems = [];
  Map<String, bool> selectedItems = {};

  String get _serverBaseUrl {
    final base = ApiService.baseUrl;
    if (base.endsWith("/api")) {
      return base.substring(0, base.length - 4);
    }
    return base;
  }

  double _parseDouble(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0;
  }

  int _parseInt(dynamic v) {
    if (v == null) return 0;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }

  double _extractUnitPrice(Map<String, dynamic> item) {
    final candidates = [
      item['price'],
      item['unitPrice'],
      item['basePrice'],
      item['variantPrice'],
      item['product'] is Map ? (item['product'] as Map)['basePrice'] : null,
    ];
    for (final c in candidates) {
      final p = _parseDouble(c);
      if (p > 0) return p;
    }
    return 0;
  }

  String _extractProductName(Map<String, dynamic> item) {
    final direct = item['productName'] ?? item['name'];
    if (direct != null && direct.toString().trim().isNotEmpty) {
      return direct.toString();
    }
    if (item['product'] is Map) {
      final prod = item['product'] as Map;
      final n = prod['productname'] ?? prod['name'];
      if (n != null && n.toString().trim().isNotEmpty) return n.toString();
    }
    return 'Sản phẩm không tên';
  }

  dynamic _extractFirstImage(Map<String, dynamic> item) {
    final a = item['productImage'] ?? item['image'];
    if (a != null) return a;
    if (item['images'] is List && (item['images'] as List).isNotEmpty) {
      return item['images'][0];
    }
    if (item['product'] is Map) {
      final prod = item['product'] as Map;
      if (prod['images'] is List && (prod['images'] as List).isNotEmpty) {
        return prod['images'][0];
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    _loadCart();
  }

  // --- HÀM XỬ LÝ ẢNH CHUẨN ---
  String _processImageUrl(dynamic rawImage) {
    if (rawImage == null) return "";
    
    String img = rawImage.toString();

    if (img.contains("undefined")) {
      img = img.replaceFirst("undefined", "");
    }
    
    if (img.isEmpty) return "";

    if (img.startsWith("http")) {
      return img;
    }
    
    img = img.replaceAll("\\", "/");
    String cleanPath = img.startsWith('/') ? img : '/$img';
    cleanPath = cleanPath.replaceAll(RegExp(r'/{2,}'), '/');
    return "$_serverBaseUrl$cleanPath";
  }

  Future<void> _loadCart() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // ⭐ Sử dụng CartService.getCart() để hỗ trợ cả Guest và User, đồng thời lấy stock mới nhất
      final res = await CartService.getCart();
      
      if (res != null && res['success'] == true && res['data'] != null) {
        setState(() {
          cartItems = List<Map<String, dynamic>>.from(res['data']['items']).map((raw) {
            final m = Map<String, dynamic>.from(raw);
            final qty = _parseInt(m['quantity']);
            final price = _parseDouble(m['price']);
            m['quantity'] = qty > 0 ? qty : 1;
            m['price'] = price;
            m['totalPrice'] = price * (m['quantity'] as int);
            
            // Đảm bảo có thông tin stock
            m['stock'] = _parseInt(m['stock']);
            m['hasSerial'] = m['hasSerial'] ?? false;

            if (m['productName'] == null || m['productName'].toString().trim().isEmpty) {
              m['productName'] = _extractProductName(m);
            }
            return m;
          }).toList();

          // Cảnh báo nếu có lỗi từ backend (ví dụ: hết hàng)
          if (res['isValid'] == false && res['errors'] != null) {
            final List<dynamic> errors = res['errors'];
            String errorMsg = errors.map((e) => e['message']).join("\n");
            AppNotificationService.show(errorMsg, type: AppNotificationType.warning, duration: const Duration(seconds: 4));
          }

          // Mặc định chọn các sản phẩm còn hàng
          for (var item in cartItems) {
            final variantId = item['variant'].toString();
            final stock = _parseInt(item['stock']);
            if (!selectedItems.containsKey(variantId)) {
               selectedItems[variantId] = stock > 0;
            }
          }
          _isLoading = false;
        });
      } else {
        setState(() {
          cartItems = [];
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = "Không thể tải giỏ hàng: $e";
        _isLoading = false;
      });
    }
  }

  Future<void> _updateQuantity(String variantId, int newQuantity) async {
    if (newQuantity < 1) return;

    final index = cartItems.indexWhere((item) => item['variant'].toString() == variantId);
    if (index == -1) return;

    final oldQuantity = cartItems[index]['quantity'];
    final unitPrice = cartItems[index]['price'];

    setState(() {
      cartItems[index]['quantity'] = newQuantity;
      cartItems[index]['totalPrice'] = unitPrice * newQuantity;
    });

    bool success = await CartService.updateCartItem(
      variantId: variantId,
      quantity: newQuantity,
    );

    if (!success && mounted) {
      setState(() {
        cartItems[index]['quantity'] = oldQuantity;
        cartItems[index]['totalPrice'] = unitPrice * oldQuantity;
      });
      AppNotificationService.show('Cập nhật thất bại, vui lòng thử lại', type: AppNotificationType.error);
    }
  }

  Future<void> _removeItem(String variantId) async {
    bool success = await CartService.removeFromCart(variantId);
    
    if (success && mounted) {
      setState(() {
        cartItems.removeWhere((item) => item['variant'].toString() == variantId);
        selectedItems.remove(variantId);
      });
      AppNotificationService.show('Đã xóa sản phẩm', type: AppNotificationType.success, duration: const Duration(seconds: 1));
    } else if (mounted) {
      AppNotificationService.show('Xóa thất bại', type: AppNotificationType.error);
    }
  }

  double getTotalPrice() {
    double total = 0;
    for (var item in cartItems) {
      final variantId = item['variant'].toString();
      if (selectedItems[variantId] == true) {
        total += (item['totalPrice'] ?? 0.0);
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          const TopHeader(initialIndex: 6),
          Expanded(
            child: Stack(
              children: [
                // Background
                Positioned.fill(
                  child: Container(
                    color: Theme.of(context).scaffoldBackgroundColor,
                  ),
                ),
                // Bỏ hiệu ứng hạt
                
                // Content
                Positioned.fill(
                  child: _isLoading
                      ? Center(
                          child: CircularProgressIndicator(color: Theme.of(context).colorScheme.secondary),
                        )
                      : _error != null
                          ? LayoutBuilder(
                              builder: (context, constraints) => SingleChildScrollView(
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                                  child: Center(
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.error_outline, color: Colors.redAccent, size: 50),
                                        const SizedBox(height: 10),
                                        Text(_error!, style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                                        const SizedBox(height: 20),
                                        ElevatedButton.icon(
                                          onPressed: _loadCart,
                                          icon: const Icon(Icons.refresh),
                                          label: const Text("Thử lại"),
                                          style: ElevatedButton.styleFrom(
                                              backgroundColor: Theme.of(context).colorScheme.secondary, foregroundColor: isDark ? Colors.black : Colors.white),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : cartItems.isEmpty
                              ? LayoutBuilder(
                                  builder: (context, constraints) => SingleChildScrollView(
                                    child: ConstrainedBox(
                                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                                      child: Center(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.shopping_cart_outlined, size: 80, color: isDark ? Colors.white24 : Colors.grey.shade300),
                                            const SizedBox(height: 15),
                                            Text(
                                              "Giỏ hàng đang trống",
                                              style: TextStyle(color: isDark ? Colors.white70 : Colors.grey.shade600, fontSize: 18),
                                            ),
                                            const SizedBox(height: 20),
                                            TextButton(
                                              onPressed: () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                                                );
                                              },
                                              style: TextButton.styleFrom(
                                                foregroundColor: Theme.of(context).colorScheme.secondary,
                                                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                                                side: BorderSide(color: Theme.of(context).colorScheme.secondary),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                              ),
                                              child: const Text("Tiếp tục mua sắm", style: TextStyle(fontSize: 16)),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                )
                              : Padding(
                                  padding: const EdgeInsets.all(20.0),
                                  child: Column(
                                    children: [
                                      Expanded(
                                        child: ListView.separated(
                                          itemCount: cartItems.length,
                                          separatorBuilder: (ctx, i) => const SizedBox(height: 15),
                                          itemBuilder: (context, index) {
                                            final item = cartItems[index];
                                            final variantId = item['variant'].toString();
                                            final isSelected = selectedItems[variantId] ?? true;
                                            final imageUrl = _processImageUrl(_extractFirstImage(item));
                                            return Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: isDark ? Colors.white.withOpacity(0.05) : Theme.of(context).cardColor,
                                                borderRadius: BorderRadius.circular(15),
                                                border: Border.all(
                                                  color: Theme.of(context).dividerColor,
                                                ),
                                                boxShadow: isDark ? [
                                                  BoxShadow(
                                                    color: Colors.black.withOpacity(0.2),
                                                    blurRadius: 5,
                                                    offset: const Offset(0, 3),
                                                  )
                                                ] : [
                                                  BoxShadow(
                                                    color: Colors.black.withOpacity(0.05),
                                                    blurRadius: 5,
                                                    offset: const Offset(0, 2),
                                                  )
                                                ],
                                              ),
                                              child: Row(
                                                children: [
                                                  Checkbox(
                                                    value: isSelected,
                                                    activeColor: Theme.of(context).colorScheme.secondary,
                                                    checkColor: isDark ? Colors.black : Colors.white,
                                                    side: BorderSide(color: isDark ? Colors.white54 : Colors.grey),
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                                    onChanged: (val) {
                                                      setState(() {
                                                        selectedItems[variantId] = val ?? false;
                                                      });
                                                    },
                                                  ),
                                                  Container(
                                                    width: 80,
                                                    height: 80,
                                                    margin: const EdgeInsets.only(right: 15),
                                                    decoration: BoxDecoration(
                                                      borderRadius: BorderRadius.circular(10),
                                                      color: isDark ? Colors.white10 : Colors.white,
                                                      border: Border.all(color: isDark ? Colors.white24 : Colors.grey.shade300),
                                                    ),
                                                    child: ClipRRect(
                                                      borderRadius: BorderRadius.circular(10),
                                                      child: imageUrl.isNotEmpty
                                                          ? Image.network(
                                                              imageUrl,
                                                              fit: BoxFit.cover,
                                                              errorBuilder: (context, error, stackTrace) {
                                                                return const Icon(Icons.broken_image, color: Colors.white54);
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
                                                            )
                                                          : const Icon(Icons.image_not_supported, color: Colors.white54),
                                                    ),
                                                  ),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Text(
                                                          _extractProductName(item),
                                                          maxLines: 2,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: TextStyle(
                                                            fontWeight: FontWeight.bold,
                                                            fontSize: 16,
                                                            color: isDark ? Colors.white : Colors.black87,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 5),
                                                        Text(
                                                          "${item['color'] ?? ''} ${item['size'] != null ? ' - Size: ${item['size']}' : ''}",
                                                          style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontSize: 13),
                                                        ),
                                                        const SizedBox(height: 5),
                                                        Text(
                                                          NumberFormat.currency(locale: 'vi_VN', symbol: 'VNĐ').format(_extractUnitPrice(item)),
                                                          style: TextStyle(
                                                            color: isDark ? Colors.white70 : Colors.black54,
                                                            fontSize: 14,
                                                          ),
                                                        ),
                                                        const SizedBox(height: 8),
                                                        // Hiển thị tồn kho và Serial badge
                                                        Row(
                                                          children: [
                                                            if (item['hasSerial'] == true)
                                                              const Padding(padding: EdgeInsets.only(right: 8.0), child: Icon(Icons.qr_code_scanner, size: 14, color: Colors.blue)),
                                                            Text(
                                                              item['stock'] > 0 ? "Còn hàng: ${item['stock']}" : "Hết hàng",
                                                              style: TextStyle(
                                                                color: item['stock'] >= (item['quantity'] as int) ? Colors.greenAccent : Colors.redAccent,
                                                                fontSize: 11,
                                                                fontWeight: FontWeight.bold,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  Column(
                                                    children: [
                                                      IconButton(
                                                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                                        onPressed: () => _removeItem(variantId),
                                                        padding: EdgeInsets.zero,
                                                        constraints: const BoxConstraints(),
                                                      ),
                                                      const SizedBox(height: 8),
                                                      Container(
                                                        decoration: BoxDecoration(
                                                          color: isDark ? Colors.white10 : Colors.grey.shade100,
                                                          borderRadius: BorderRadius.circular(20),
                                                        ),
                                                        child: Row(
                                                          children: [
                                                            InkWell(
                                                              onTap: () {
                                                                final currentQty = item['quantity'] as int;
                                                                if (currentQty > 1) {
                                                                  _updateQuantity(variantId, currentQty - 1);
                                                                }
                                                              },
                                                              child: Padding(
                                                                padding: const EdgeInsets.all(6.0),
                                                                child: Icon(Icons.remove, color: isDark ? Colors.white70 : Colors.black54, size: 16),
                                                              ),
                                                            ),
                                                            Text(
                                                              "${item['quantity']}",
                                                              style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.bold),
                                                            ),
                                                            InkWell(
                                                              onTap: () {
                                                                final currentQty = item['quantity'] as int;
                                                                _updateQuantity(variantId, currentQty + 1);
                                                              },
                                                              child: Padding(
                                                                padding: const EdgeInsets.all(6.0),
                                                                child: Icon(Icons.add, color: isDark ? Colors.white70 : Colors.black54, size: 16),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                      const SizedBox(height: 20),
                                      Container(
                                        padding: const EdgeInsets.all(20),
                                        decoration: BoxDecoration(color: isDark ? Colors.black.withOpacity(0.6) : Theme.of(context).cardColor, borderRadius: BorderRadius.circular(15), border: Border.all(color: Theme.of(context).dividerColor), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, spreadRadius: 1)]),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  "Tổng thanh toán:",
                                                  style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 14),
                                                ),
                                                Text(
                                                  NumberFormat.currency(
                                                    locale: 'vi_VN',
                                                    symbol: 'VNĐ',
                                                  ).format(getTotalPrice()),
                                                  style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 20, fontWeight: FontWeight.bold),
                                                ),
                                              ],
                                            ),
                                            ElevatedButton(
                                              onPressed: () async {
                                                final selected = cartItems
                                                    .where((item) => selectedItems[item['variant'].toString()] == true)
                                                    .toList();
                                                if (selected.isEmpty) {
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    const SnackBar(
                                                      content: Text('Vui lòng chọn ít nhất 1 sản phẩm!'),
                                                      backgroundColor: Colors.orange,
                                                    ),
                                                  );
                                                  return;
                                                }
                                                final prefs = await SharedPreferences.getInstance();
                                                if (!mounted) return;
                                                String? token = prefs.getString('token');
                                                if (token == null) {
                                                  final result = await Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (_) => const LoginScreen(returnOnSuccess: true),
                                                    ),
                                                  );
                                                  if (!mounted) return;
                                                  final prefs2 = await SharedPreferences.getInstance();

                                                  token = prefs2.getString('token');
                                                  if (result != true || token == null) {
                                                    if (!mounted) return;
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      const SnackBar(
                                                        content: Text('Vui lòng đăng nhập để thanh toán'),
                                                        backgroundColor: Colors.red,
                                                      ),
                                                    );
                                                    return;
                                                  }
                                                }
                                                if (!mounted) return;
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) => CheckoutScreen(itemsToCheckout: selected),
                                                  ),
                                                );
                                              },
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Theme.of(context).colorScheme.secondary,
                                                foregroundColor: isDark ? Colors.black : Colors.white,
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 30,
                                                  vertical: 12,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                                elevation: 5,
                                              ),
                                              child: const Text(
                                                'MUA HÀNG',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 16,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                ),
              ],
            ),
          ),
          SizedBox.shrink(),
        ],
      ),
    );
  }
}
