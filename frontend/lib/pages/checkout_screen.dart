// ignore_for_file: unused_import

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/cart_service.dart';
import '../services/api_service.dart';
import '../services/coupon_service.dart';
import 'login_screen.dart';
import '../services/auth_service.dart';

// Import màn hình lịch sử để chuyển hướng sau khi đặt thành công
import 'order_history_screen.dart';
import '../widgets/app_notification.dart';

class CheckoutScreen extends StatefulWidget {
  final List<Map<String, dynamic>> itemsToCheckout;

  const CheckoutScreen({super.key, required this.itemsToCheckout});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  // --- BIẾN TÍNH TOÁN TIỀN ---
  double _totalHang = 0;
  double _shippingFee = 30000; // Phí mặc định
  double _tongThanhToan = 0;
  double _discountAmount = 0;

  // --- BIẾN FORM & LOGIC ---
  // 1: COD, 2: Banking, 3: Nhận tại cửa hàng
  int _paymentMethod = 1;
  bool _isLoading = false;
  bool _isApplyingCoupon = false;
  String? _appliedCouponCode;

  // Danh sách cửa hàng
  final List<String> _stores = [
    "WatchStore Q12 - CV Phần Mềm Quang Trung",
    "WatchStore Thủ Đức - GigaMall Phạm Văn Đồng",
    "WatchStore Quận 7 - SC VivoCity",
  ];
  String? _selectedStore;

  // Biến ngày giờ nhận hàng (cho Pickup)
  DateTime? _pickupDate;
  TimeOfDay? _pickupTime;

  // Controller nhập liệu
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _couponController = TextEditingController();

  // Base URL cho hình ảnh (Sử dụng logic từ ApiService để đồng bộ)
  String get _serverBaseUrl {
    final base = ApiService.baseUrl;
    if (base.endsWith("/api")) {
      return base.substring(0, base.length - 4);
    }
    return base;
  }

  TimeOfDay _storeOpenTime(String store) {
    return const TimeOfDay(hour: 9, minute: 0);
  }

  TimeOfDay _storeCloseTime(String store) {
    return const TimeOfDay(hour: 21, minute: 0);
  }

  DateTime _minPickupTime() {
    return DateTime.now().add(const Duration(hours: 1));
  }

  DateTime? _combinedPickup(DateTime date, TimeOfDay time) {
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  bool _isWithinStoreHours(DateTime date, TimeOfDay time) {
    final store = _selectedStore ?? _stores.first;
    final open = _storeOpenTime(store);
    final close = _storeCloseTime(store);
    final openDt = DateTime(date.year, date.month, date.day, open.hour, open.minute);
    final closeDt = DateTime(date.year, date.month, date.day, close.hour, close.minute);
    final current = _combinedPickup(date, time)!;
    return current.isAfter(openDt) && !current.isAfter(closeDt);
  }

  TimeOfDay _suggestValidTime(DateTime date) {
    final min = _minPickupTime();
    final store = _selectedStore ?? _stores.first;
    final open = _storeOpenTime(store);
    final close = _storeCloseTime(store);
    final openDt = DateTime(date.year, date.month, date.day, open.hour, open.minute);
    final closeDt = DateTime(date.year, date.month, date.day, close.hour, close.minute);
    DateTime start = min.isAfter(openDt) ? min : openDt;
    if (start.isAfter(closeDt)) start = closeDt;
    return TimeOfDay(hour: start.hour, minute: start.minute);
  }

  void _ensurePickupDefaults() {
    final min = _minPickupTime();
    setState(() {
      _pickupDate ??= DateTime(min.year, min.month, min.day);
      _pickupTime ??= TimeOfDay(hour: min.hour, minute: min.minute);
      final d = _pickupDate!;
      final t = _pickupTime!;
      final combined = _combinedPickup(d, t)!;
      if (combined.isBefore(min)) {
        _pickupDate = DateTime(min.year, min.month, min.day);
        _pickupTime = TimeOfDay(hour: min.hour, minute: min.minute);
      }
      if (!_isWithinStoreHours(_pickupDate!, _pickupTime!)) {
        _pickupTime = _suggestValidTime(_pickupDate!);
      }
    });
  }

  @override
  void initState() {
    super.initState();
    _selectedStore = _stores.first;
    _calculateTotals();
    _loadUserInfo(); // Tự động điền tên/sđt nếu có
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  // --- HÀM XỬ LÝ ẢNH (FIX LỖI UNDEFINED & LOCALHOST) ---
  String _processImageUrl(dynamic rawImage) {
    if (rawImage == null) return "";
    
    String img = rawImage.toString();

    // 1. FIX LỖI DATABASE: Loại bỏ chữ "undefined"
    if (img.contains("undefined")) {
      img = img.replaceFirst("undefined", "");
    }
    
    if (img.isEmpty) return "";

    // 2. Nếu là link online -> dùng luôn
    if (img.startsWith("http")) {
      return img;
    }
    
    // 3. Nếu là link local -> nối với localhost
    // Đảm bảo có dấu gạch chéo
    String cleanPath = img.startsWith('/') ? img : '/$img';
    return "$_serverBaseUrl$cleanPath";
  }

  // Tự động điền thông tin user từ bộ nhớ máy (nếu đã đăng nhập)
  Future<void> _loadUserInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString("user_data"); 
    if (userStr != null) {
      try {
        final user = jsonDecode(userStr);
        setState(() {
          _nameController.text = (user['username'] ?? user['name'] ?? user['fullname'] ?? user['fullName'] ?? "").toString();
          _phoneController.text = (user['phone_number'] ?? user['phone'] ?? user['phoneNumber'] ?? "").toString();
        });
      } catch (e) {
        print("Lỗi parse user data: $e");
      }
    }
    final loggedIn = await AuthService.isLoggedIn();
    if (loggedIn) {
      final localUser = await AuthService.getUser();
      final userId = (localUser?['id'] ?? localUser?['_id'] ?? '').toString();
      if (userId.isNotEmpty) {
        try {
          final res = await ApiService.get('/users/$userId');
          if (res is Map) {
            final raw = (res['data'] is Map)
                ? Map<String, dynamic>.from(res['data'])
                : (res['user'] is Map)
                    ? Map<String, dynamic>.from(res['user'])
                    : Map<String, dynamic>.from(res);
            if (raw != null) {
              setState(() {
                _nameController.text = (raw['username'] ?? raw['name'] ?? "").toString();
                _phoneController.text = (raw['phone_number'] ?? raw['phone'] ?? "").toString();
              });
              await AuthService.saveUser({'user': raw});
            }
          }
        } catch (_) {}
      }
    }
  }

  void _calculateTotals() {
    double tempTotal = 0;
    for (var item in widget.itemsToCheckout) {
      double price = double.tryParse(item['price'].toString()) ?? 0;
      int qty = int.tryParse(item['quantity'].toString()) ?? 1;
      tempTotal += price * qty;
    }

    setState(() {
      _totalHang = tempTotal;
      // Nếu chọn nhận tại cửa hàng (method 3) thì freeship
      if (_paymentMethod == 3) {
        _shippingFee = 0;
      } else {
        _shippingFee = 30000;
      }
      _tongThanhToan = _totalHang + _shippingFee - _discountAmount;
      if (_tongThanhToan < 0) _tongThanhToan = 0;
    });
  }

  // --- HÀM ÁP DỤNG MÃ GIẢM GIÁ ---
  Future<void> _applyCoupon() async {
    final code = _couponController.text.trim();
    if (code.isEmpty) {
      AppNotificationService.show("Vui lòng nhập mã giảm giá", type: AppNotificationType.warning);
      return;
    }

    setState(() => _isApplyingCoupon = true);

    try {
      final res = await CouponService.applyCoupon(code, _totalHang);

      final data = res; // CouponService đã trả về JSON parse sẵn

      if (data['isValid'] == true) {
        setState(() {
          _discountAmount = (data['discountAmount'] as num).toDouble();
          _appliedCouponCode = code.toUpperCase();
          _calculateTotals();
        });
        AppNotificationService.show(data['message'] ?? "Áp dụng mã thành công!", type: AppNotificationType.success);
      } else {
        setState(() {
          _discountAmount = 0;
          _appliedCouponCode = null;
          _calculateTotals();
        });
        AppNotificationService.show(data['message'] ?? "Mã giảm giá không hợp lệ", type: AppNotificationType.error);
      }
    } catch (e) {
      AppNotificationService.show("Lỗi khi áp dụng mã: $e", type: AppNotificationType.error);
    } finally {
      setState(() => _isApplyingCoupon = false);
    }
  }

  // --- HÀM GỌI API ĐẶT HÀNG ---
  Future<void> _placeOrder() async {
    final loggedIn = await AuthService.isLoggedIn();
    if (!loggedIn) {
      final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen(returnOnSuccess: true)));
      if (result != true) {
        return;
      }
      final afterLogin = await AuthService.isLoggedIn();
      if (!afterLogin) return;
    }
    // 1. Validate dữ liệu đầu vào
    if (_nameController.text.isEmpty || _phoneController.text.isEmpty) {
      AppNotificationService.show("Vui lòng nhập tên và số điện thoại", type: AppNotificationType.warning);
      return;
    }

    // Nếu giao tận nơi mà chưa nhập địa chỉ
    if (_paymentMethod != 3 && _addressController.text.isEmpty) {
      AppNotificationService.show("Vui lòng nhập địa chỉ giao hàng", type: AppNotificationType.warning);
      return;
    }

    setState(() => _isLoading = true);

    try {
      // 1.5. Validate tồn kho lần cuối trước khi đặt hàng (Giống SAPO)
      final validateRes = await ApiService.get('/cart/validate');
      if (validateRes == null || validateRes['isValid'] == false) {
        setState(() => _isLoading = false);
        AppNotificationService.show(
          validateRes?['message'] ?? "Sản phẩm trong giỏ đã thay đổi tồn kho hoặc giá. Vui lòng quay lại giỏ hàng kiểm tra.",
          type: AppNotificationType.error,
          duration: const Duration(seconds: 4)
        );
        return;
      }

      // 3. Chuẩn bị dữ liệu gửi lên Server
      final Map<String, dynamic> body = {
        "customerName": _nameController.text,
        "customerPhone": _phoneController.text,
        "note": "",
        "items": widget.itemsToCheckout, // Gửi danh sách hàng
        "totalAmount": _tongThanhToan,
        "couponCode": _appliedCouponCode,
        "discountAmount": _discountAmount,
        "createdBy": "Admin"
      };

      // Xử lý Logic riêng cho từng loại vận chuyển
      if (_paymentMethod == 3) {
        _ensurePickupDefaults();
        final min = _minPickupTime();
        final d = _pickupDate!;
        final t = _pickupTime!;
        final combined = _combinedPickup(d, t)!;
        if (combined.isBefore(min)) {
          if (mounted) {
            AppNotificationService.show("Thời gian nhận phải sau hiện tại ít nhất 1 giờ", type: AppNotificationType.warning);
          }
          setState(() => _isLoading = false);
          return;
        }
        if (!_isWithinStoreHours(d, t)) {
          if (mounted) {
            final open = _storeOpenTime(_selectedStore ?? _stores.first);
            final close = _storeCloseTime(_selectedStore ?? _stores.first);
            AppNotificationService.show("Giờ nhận phải trong khung mở cửa: ${open.hour.toString().padLeft(2,'0')}:${open.minute.toString().padLeft(2,'0')} - ${close.hour.toString().padLeft(2,'0')}:${close.minute.toString().padLeft(2,'0')}", type: AppNotificationType.warning);
          }
          setState(() => _isLoading = false);
          return;
        }
        body["shippingMethod"] = "pickup";
        body["paymentMethod"] = "pickup_pay";
        body["deliveryAddress"] = _selectedStore;
        body["pickupStore"] = _selectedStore;
        
        String dateStr = _pickupDate != null ? DateFormat('dd/MM/yyyy').format(_pickupDate!) : "Chưa chọn ngày";
        String timeStr = _pickupTime != null ? "${_pickupTime!.hour}:${_pickupTime!.minute}" : "Chưa chọn giờ";
        body["pickupDate"] = "$timeStr - $dateStr";

      } else {
        // --- GIAO HÀNG TẬN NƠI ---
        body["shippingMethod"] = "ship";
        body["deliveryAddress"] = _addressController.text;
        body["paymentMethod"] = (_paymentMethod == 1) ? "cod" : "banking";
      }

      final res = await ApiService.post('/order/create', data: body);
      if (res != null && (res['success'] == true || res['data'] != null)) {
        // 5. THÀNH CÔNG
        if (!mounted) return;
        
        // Xóa các sản phẩm đã chọn khỏi giỏ hàng
        await _clearCheckedOutCartItems();
        
        AppNotificationService.show("Đặt hàng thành công!", type: AppNotificationType.success);
        
        // Chuyển sang trang Lịch sử đơn hàng
        Navigator.popUntil(context, (route) => route.isFirst); 
        Navigator.push(context, MaterialPageRoute(builder: (_) => const OrderHistoryScreen()));
        
      } else {
        throw Exception((res is Map<String, dynamic>) ? (res['message'] ?? "Lỗi đặt hàng từ server") : "Lỗi đặt hàng từ server");
      }

    } catch (e) {
      if (mounted) {
        AppNotificationService.show("Lỗi: $e", type: AppNotificationType.error);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _clearCheckedOutCartItems() async {
    try {
      final futures = <Future<bool>>[];
      for (final item in widget.itemsToCheckout) {
        final String? variantId =
            item['variant']?.toString() ?? item['variantId']?.toString();
        if (variantId != null && variantId.isNotEmpty) {
          futures.add(CartService.removeFromCart(variantId));
        }
      }
      await Future.wait(futures);
    } catch (_) {
      // Silent fail: không chặn luồng nếu xóa không thành công
    }
  }

  // --- CÁC WIDGET HỖ TRỢ UI ---
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2101),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _pickupDate = picked);
      final min = _minPickupTime();
      final isSameDay = picked.year == min.year && picked.month == min.month && picked.day == min.day;
      if (_pickupTime == null) {
        if (isSameDay) {
          setState(() => _pickupTime = TimeOfDay(hour: min.hour, minute: min.minute));
        }
      } else if (isSameDay) {
        final combined = _combinedPickup(picked, _pickupTime!)!;
        if (combined.isBefore(min)) {
          setState(() => _pickupTime = TimeOfDay(hour: min.hour, minute: min.minute));
          if (mounted) {
            AppNotificationService.show("Thời gian nhận phải sau hiện tại ít nhất 1 giờ", type: AppNotificationType.warning);
          }
        }
      }
      if (_pickupTime == null || !_isWithinStoreHours(_pickupDate!, _pickupTime!)) {
        setState(() => _pickupTime = _suggestValidTime(_pickupDate!));
          if (mounted) {
            final open = _storeOpenTime(_selectedStore ?? _stores.first);
            final close = _storeCloseTime(_selectedStore ?? _stores.first);
            AppNotificationService.show("Giờ nhận gợi ý: ${open.hour.toString().padLeft(2,'0')}:${open.minute.toString().padLeft(2,'0')} - ${close.hour.toString().padLeft(2,'0')}:${close.minute.toString().padLeft(2,'0')}", type: AppNotificationType.info);
          }
      }
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context),
          child: child!,
        );
      },
    );
    if (picked != null) {
      final min = _minPickupTime();
      DateTime date = _pickupDate ?? DateTime.now();
      final isSameDay = date.year == min.year && date.month == min.month && date.day == min.day;
      final combined = _combinedPickup(date, picked)!;
      if (isSameDay && combined.isBefore(min)) {
        setState(() {
          _pickupDate = DateTime(min.year, min.month, min.day);
          _pickupTime = TimeOfDay(hour: min.hour, minute: min.minute);
        });
          if (mounted) {
            AppNotificationService.show("Thời gian nhận phải sau hiện tại ít nhất 1 giờ", type: AppNotificationType.warning);
          }
      } else {
        if (!_isWithinStoreHours(date, picked)) {
          final suggestion = _suggestValidTime(date);
          setState(() => _pickupTime = suggestion);
          if (mounted) {
            final open = _storeOpenTime(_selectedStore ?? _stores.first);
            final close = _storeCloseTime(_selectedStore ?? _stores.first);
            AppNotificationService.show("Giờ nhận phải trong khung mở cửa: ${open.hour.toString().padLeft(2,'0')}:${open.minute.toString().padLeft(2,'0')} - ${close.hour.toString().padLeft(2,'0')}:${close.minute.toString().padLeft(2,'0')}. Đã gợi ý giờ hợp lệ.", type: AppNotificationType.warning);
          }
        } else {
          setState(() => _pickupTime = picked);
        }
      }
    }
  }

  // Widget hiển thị QR Code (Banking)
  Widget _buildBankingInfo() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withOpacity(0.6) : theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.primary.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          Text("Quét mã QR để thanh toán", style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          // Ảnh QR Code
          Container(
            padding: const EdgeInsets.all(5),
            color: Colors.white,
            child: Image.asset("assets/images/qr_mb.png", width: 150, height: 150, fit: BoxFit.cover,
                errorBuilder: (ctx, err, stack) => const Icon(Icons.qr_code_2, size: 100, color: Colors.black)),
          ),
          const SizedBox(height: 10),
          _buildCopyRow("Ngân hàng", "MB Bank"),
          _buildCopyRow("STK", "0123456789"),
          _buildCopyRow("Chủ TK", "NGUYEN VAN A"),
          const SizedBox(height: 5),
          Text(
            "Lưu ý: Chuyển khoản xong hãy bấm nút Xác nhận bên dưới.",
            style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), fontSize: 11, fontStyle: FontStyle.italic),
          ),
        ],
      ),
    );
  }

  Widget _buildCopyRow(String label, String value) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7))),
        Row(children: [
          Text(value, style: TextStyle(color: theme.textTheme.bodyMedium?.color, fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          InkWell(
            onTap: () {
              Clipboard.setData(ClipboardData(text: value));
              AppNotificationService.show("Đã sao chép $value", type: AppNotificationType.info, duration: const Duration(seconds: 1));
            },
            child: Icon(Icons.copy, color: theme.colorScheme.primary, size: 14),
          )
        ]),
      ],
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
      prefixIcon: Icon(icon, color: theme.colorScheme.primary),
      filled: true,
      fillColor: isDark ? Colors.black.withOpacity(0.4) : theme.cardColor.withOpacity(0.7),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: theme.dividerColor), borderRadius: BorderRadius.circular(10)),
      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: theme.colorScheme.primary), borderRadius: BorderRadius.circular(10)),
    );
  }

  // Widget hiển thị từng sản phẩm
  Widget _buildProductItem(Map<String, dynamic> item) {
    double price = double.tryParse(item['price'].toString()) ?? 0;
    int qty = int.tryParse(item['quantity'].toString()) ?? 1;
    
    // 🔥 SỬA CHỖ NÀY: Ưu tiên lấy productImage (từ cart) 
    // Nếu không có mới lấy image (để dự phòng)
    final dynamic rawImage = item['productImage'] ?? item['image'];
    
    final imageUrl = _processImageUrl(rawImage);

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = theme.textTheme.bodyMedium?.color;
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withOpacity(0.4) : theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Row(
        children: [
          // KHỐI ẢNH ĐÃ CẬP NHẬT
          Container(
            width: 70, 
            height: 70,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: isDark ? Colors.white10 : theme.cardColor,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      // Loading xoay vòng
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Theme.of(context).colorScheme.secondary)));
                      },
                      // Icon lỗi
                      errorBuilder: (c,e,s) {
                         print("Lỗi tải ảnh checkout: $imageUrl");
                         return const Icon(Icons.broken_image, color: Colors.white54);
                      },
                    )
                  : const Icon(Icons.image_not_supported, color: Colors.white54),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item['productName'] ?? "Sản phẩm", style: TextStyle(color: textColor, fontWeight: FontWeight.bold), maxLines: 2, overflow: TextOverflow.ellipsis),
              Text("${NumberFormat.currency(locale: 'vi_VN', symbol: '').format(price)}đ x $qty", style: TextStyle(color: textColor?.withOpacity(0.7), fontSize: 12)),
              if (item['color'] != null) Text("Màu: ${item['color']}", style: TextStyle(color: theme.colorScheme.primary, fontSize: 11)),
            ]),
          ),
          Text("${NumberFormat.currency(locale: 'vi_VN', symbol: '').format(price * qty)}đ", style: TextStyle(color: theme.colorScheme.secondary, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      // 🔥 ĐỔI TOPHEADER THÀNH APPBAR ĐỂ TRÁNH LỖI KEY
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "THANH TOÁN",
          style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold, letterSpacing: 1.5),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: theme.iconTheme.color),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          // Bỏ hiệu ứng nền

          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. DANH SÁCH SẢN PHẨM
                Text(
                  "DANH SÁCH SẢN PHẨM",
                  style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                
                // Render List Items
                ...widget.itemsToCheckout.map((item) => _buildProductItem(item)),

                Divider(color: theme.dividerColor, height: 40),

                // 2. PHƯƠNG THỨC THANH TOÁN
                Text(
                  "PHƯƠNG THỨC THANH TOÁN",
                  style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 15),
                Container(
                  decoration: BoxDecoration(
                    color: isDark ? Colors.black.withOpacity(0.4) : theme.cardColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.dividerColor),
                  ),
                  child: Column(
                    children: [
                      RadioListTile(
                        value: 1, groupValue: _paymentMethod,
                        onChanged: (val) { setState(() => _paymentMethod = val!); _calculateTotals(); },
                        activeColor: theme.colorScheme.primary,
                        title: Text("Thanh toán khi nhận hàng (COD)", style: TextStyle(color: theme.textTheme.bodyMedium?.color)),
                        secondary: const Icon(Icons.money, color: Colors.greenAccent),
                      ),
                      RadioListTile(
                        value: 2, groupValue: _paymentMethod,
                        onChanged: (val) { setState(() => _paymentMethod = val!); _calculateTotals(); },
                        activeColor: theme.colorScheme.primary,
                        title: Text("Chuyển khoản ngân hàng", style: TextStyle(color: theme.textTheme.bodyMedium?.color)),
                        secondary: Icon(Icons.account_balance, color: Theme.of(context).colorScheme.secondary),
                      ),
                      if (_paymentMethod == 2) _buildBankingInfo(), // Hiện QR nếu chọn Banking

                      RadioListTile(
                        value: 3, groupValue: _paymentMethod,
                        onChanged: (val) { setState(() => _paymentMethod = val!); _calculateTotals(); if (val == 3) _ensurePickupDefaults(); },
                        activeColor: theme.colorScheme.primary,
                        title: Text("Nhận tại cửa hàng (Miễn ship)", style: TextStyle(color: theme.textTheme.bodyMedium?.color)),
                        secondary: const Icon(Icons.store, color: Colors.orangeAccent),
                      ),
                    ],
                  ),
                ),

                Divider(color: theme.dividerColor, height: 40),

                // 3. THÔNG TIN GIAO NHẬN
                Text(
                  "THÔNG TIN GIAO NHẬN",
                  style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 15),
                TextField(controller: _nameController, style: TextStyle(color: theme.textTheme.bodyMedium?.color), decoration: _inputDecoration("Họ và tên người nhận", Icons.person)),
                const SizedBox(height: 15),
                TextField(controller: _phoneController, style: TextStyle(color: theme.textTheme.bodyMedium?.color), keyboardType: TextInputType.phone, decoration: _inputDecoration("Số điện thoại", Icons.phone)),
                const SizedBox(height: 15),

                // Logic hiển thị địa chỉ hoặc chọn store
                if (_paymentMethod == 3) ...[
                  // Dropdown chọn cửa hàng
                  DropdownButtonFormField<String>(
                    value: _selectedStore, isExpanded: true, dropdownColor: isDark ? Colors.black.withOpacity(0.8) : theme.cardColor,
                    style: TextStyle(color: theme.textTheme.bodyMedium?.color),
                    decoration: _inputDecoration("Chọn cửa hàng", Icons.store),
                    items: _stores.map((store) => DropdownMenuItem(value: store, child: Text(store, overflow: TextOverflow.ellipsis))).toList(),
                    onChanged: (val) => setState(() => _selectedStore = val),
                  ),
                  const SizedBox(height: 15),
                  // Chọn ngày giờ nhận
                  Row(children: [
                    Expanded(child: InkWell(onTap: () => _selectDate(context), child: InputDecorator(decoration: _inputDecoration("Ngày nhận", Icons.calendar_today), child: Text(_pickupDate == null ? "Chọn ngày" : DateFormat('dd/MM/yyyy').format(_pickupDate!), style: TextStyle(color: theme.textTheme.bodyMedium?.color))))),
                    const SizedBox(width: 15),
                    Expanded(child: InkWell(onTap: () => _selectTime(context), child: InputDecorator(decoration: _inputDecoration("Giờ nhận", Icons.access_time), child: Text(_pickupTime == null ? "Chọn giờ" : _pickupTime!.format(context), style: TextStyle(color: theme.textTheme.bodyMedium?.color))))),
                  ]),
                ] else ...[
                  TextField(controller: _addressController, style: TextStyle(color: theme.textTheme.bodyMedium?.color), decoration: _inputDecoration("Địa chỉ nhận hàng", Icons.location_on), maxLines: 2),
                ],

                const SizedBox(height: 25),

                // --- MODULE MÃ GIẢM GIÁ (BƯỚC 4) ---
                Text(
                  "MÃ GIẢM GIÁ",
                  style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), fontSize: 14, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _couponController,
                        style: TextStyle(color: theme.textTheme.bodyMedium?.color),
                        decoration: _inputDecoration("Nhập mã giảm giá", Icons.confirmation_number_outlined),
                        textCapitalization: TextCapitalization.characters,
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 55,
                      child: ElevatedButton(
                        onPressed: _isApplyingCoupon ? null : _applyCoupon,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: _isApplyingCoupon
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Text("ÁP DỤNG", style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
                if (_appliedCouponCode != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8, left: 5),
                    child: Text(
                      "Đã áp dụng mã: $_appliedCouponCode (-${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(_discountAmount)})",
                      style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                  ),

                const SizedBox(height: 40),

                // Lưu ý cho khách hàng (SAPO style)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Theme.of(context).colorScheme.secondary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Đơn hàng sẽ được nhân viên xác nhận và thực hiện xuất kho ngay sau khi bạn đặt hàng thành công.",
                          style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 20),

                // 4. TỔNG KẾT & NÚT ĐẶT HÀNG
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.black.withOpacity(0.6) : theme.cardColor,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: theme.colorScheme.primary.withOpacity(0.3)),
                  ),
                  child: Column(children: [
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text("Tổng tiền hàng", style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7))),
                      Text("${NumberFormat.currency(locale: 'vi_VN', symbol: 'VNĐ').format(_totalHang)}", style: TextStyle(color: theme.textTheme.bodyMedium?.color, fontWeight: FontWeight.bold)),
                    ]),
                    const SizedBox(height: 10),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text("Phí vận chuyển", style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7))),
                      Text(_shippingFee == 0 ? "Miễn phí" : "${NumberFormat.currency(locale: 'vi_VN', symbol: 'VNĐ').format(_shippingFee)}", style: TextStyle(color: _shippingFee == 0 ? Colors.greenAccent : theme.textTheme.bodyMedium?.color, fontWeight: FontWeight.bold)),
                    ]),
                    if (_discountAmount > 0) ...[
                      const SizedBox(height: 10),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Text("Giảm giá (Coupon)", style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7))),
                        Text("-${NumberFormat.currency(locale: 'vi_VN', symbol: 'VNĐ').format(_discountAmount)}", style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                      ]),
                    ],
                    Divider(color: theme.dividerColor, height: 30),
                    Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                      Text("TỔNG THANH TOÁN", style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold, fontSize: 16)),
                      Text("${NumberFormat.currency(locale: 'vi_VN', symbol: 'VNĐ').format(_tongThanhToan)}", style: TextStyle(color: theme.colorScheme.secondary, fontWeight: FontWeight.bold, fontSize: 20)),
                    ]),
                  ]),
                ),

                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity, height: 55,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _placeOrder, // GỌI HÀM ĐẶT HÀNG THẬT
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.secondary,
                      foregroundColor: theme.colorScheme.onSecondary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 10,
                    ),
                    child: _isLoading 
                      ? CircularProgressIndicator(color: theme.colorScheme.onSecondary) 
                      : const Text("XÁC NHẬN ĐẶT HÀNG", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1)),
                  ),
                ),
                const SizedBox(height: 50),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
