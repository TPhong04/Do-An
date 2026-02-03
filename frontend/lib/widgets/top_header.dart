// ignore_for_file: unused_element

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

// --- IMPORT CÁC TRANG LIÊN KẾT ---
import '../pages/home_screen.dart';
import '../pages/cart_screen.dart';
import '../pages/login_screen.dart';
import '../pages/account_screen.dart';
import '../pages/notification_screen.dart';
import '../pages/news_page.dart';
import '../pages/store_system_page.dart'; 
import '../pages/contact_page.dart';      

import '../services/auth_service.dart';
import '../services/cart_service.dart'; 
import '../services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/realtime_service.dart';

// Vẫn giữ khai báo này hoặc xóa đi cũng được, nhưng quan trọng là bên dưới không dùng nó nữa
final GlobalKey<_CartIconWithBadgeState> cartIconKey = GlobalKey<_CartIconWithBadgeState>();

class TopHeader extends StatefulWidget {
  final Function(String?, String?, String?)? onFilterChanged;
  final Function(String)? onSearchResults;
  
  // Biến này quyết định tab nào sẽ được tô vàng khi Header khởi tạo
  final int initialIndex; 
  final String? title;
  final String? initialGenderName; // Thêm tham số này

  const TopHeader({super.key, this.onFilterChanged, this.onSearchResults, this.initialIndex = 0, this.title, this.initialGenderName});

  @override
  State<TopHeader> createState() => TopHeaderState();
}

class TopHeaderState extends State<TopHeader> {
  int? hoveredIndex;
  late int _selectedIndex; 
  Timer? _debounceTimer;
  Timer? _menuTimer; // Timer để xử lý hover menu
  bool isHoveringMenu = false;
  bool isLoadingData = true;
  List<dynamic> brands = [];
  List<dynamic> categories = [];
  List<dynamic> genders = []; // Thêm list genders
  bool _isLoggedIn = false;

  // --- MENU 9 MỤC ---
  final navItems = [
    'Trang chủ',          // 0
    'Thương hiệu',        // 1
    'Đồng hồ nam',        // 2
    'Đồng hồ nữ',         // 3
    'Tin tức',            // 4
    'Hệ thống cửa hàng',  // 5
    'Giỏ hàng',           // 6
    'Tài khoản',          // 7
    'Liên hệ'             // 8
  ];

  @override
  void initState() {
    super.initState();
    // Khởi tạo tab được chọn dựa trên tham số truyền vào từ Parent
    _selectedIndex = widget.initialIndex;
    _fetchFilterData();
    _checkLogin();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _menuTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (mounted) {
      setState(() {
        _isLoggedIn = token != null && token.isNotEmpty;
      });
    }
  }

  List<dynamic> _parseList(dynamic body) {
    if (body is List) return body;
    if (body is Map) {
       // Kiểm tra các trường hợp phổ biến
       if (body['data'] is List) return body['data'];
       if (body['brands'] is List) return body['brands'];
       if (body['categories'] is List) return body['categories'];
       if (body['genders'] is List) return body['genders'];
    }
    return [];
  }

  Future<void> _fetchFilterData() async {
    try {
      final brandRes = await http.get(Uri.parse('${ApiService.baseUrl}/brands'));
      final catRes = await http.get(Uri.parse('${ApiService.baseUrl}/categories'));
      final genderRes = await http.get(Uri.parse('${ApiService.baseUrl}/genders'));

      if (mounted) {
        setState(() {
          brands = _parseList(jsonDecode(brandRes.body));
          categories = _parseList(jsonDecode(catRes.body));
          genders = _parseList(jsonDecode(genderRes.body));
          isLoadingData = false;

          // Xử lý lọc ban đầu nếu có yêu cầu
          if (widget.initialGenderName != null) {
            _filterByGenderName(widget.initialGenderName!);
            // Cập nhật tab active
            if (widget.initialGenderName!.toLowerCase() == 'nam') {
              _selectedIndex = 2;
            } else if (widget.initialGenderName!.toLowerCase() == 'nữ') {
              _selectedIndex = 3;
            }
          }
        });
      }
    } catch (e) {
      // print("Lỗi tải menu: $e");
    }
  }

  void _onItemTapped(int index) {
    // Cập nhật giao diện ngay lập tức để tô vàng
    setState(() {
      _selectedIndex = index;
    });

    switch (index) {
      case 0: // Trang chủ
        // Nếu không phải trang chủ thì chuyển về, nếu là trang chủ thì reset lọc
        if (widget.onFilterChanged == null) {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const HomeScreen()));
        } else {
          widget.onFilterChanged!(null, null, null);
        }
        break;

      case 1: // Thương hiệu
        break;

      case 2: // Đồng hồ nam
        _filterByGenderName("Nam");
        break;

      case 3: // Đồng hồ nữ
        _filterByGenderName("Nữ");
        break;

      case 4: // Tin tức
        Navigator.push(context, MaterialPageRoute(builder: (context) => const NewsPage()));
        break;

      case 5: // Hệ thống cửa hàng
        Navigator.push(context, MaterialPageRoute(builder: (context) => const StoresScreen()));
        break;

      case 6: // Giỏ hàng
        Navigator.push(context, MaterialPageRoute(builder: (context) => const CartScreen()));
        break;

      case 7: // Tài khoản
        Navigator.push(context, MaterialPageRoute(builder: (context) => const AccountScreen()));
        break;

      case 8: // Liên hệ
        Navigator.push(context, MaterialPageRoute(builder: (context) => const ContactScreen()));
        break;
    }
  }

  void _filterByGenderName(String name) {
    if (genders.isEmpty) return;
    final gender = genders.firstWhere(
      (g) => g['name'].toString().toLowerCase().contains(name.toLowerCase()),
      orElse: () => null
    );
    // Nếu đang ở trang có chức năng lọc (Home) thì lọc luôn
    if (gender != null && widget.onFilterChanged != null) {
      widget.onFilterChanged!(null, null, gender['_id']);
    } else {
       // Nếu đang ở trang khác (VD: Liên hệ) mà bấm Đồng hồ Nam -> Về trang chủ
       Navigator.push(context, MaterialPageRoute(builder: (context) => const HomeScreen()));
    }
  }

  void _filterByCategoryName(String name) {
    // Deprecated or remove if unused, but kept for reference if needed
    final cat = categories.firstWhere(
      (c) => c['categoryname'].toString().toLowerCase().contains(name.toLowerCase()),
      orElse: () => null
    );
    if (cat != null && widget.onFilterChanged != null) {
      widget.onFilterChanged!(null, cat['_id'], null);
    } else {
       Navigator.push(context, MaterialPageRoute(builder: (context) => const HomeScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // --- HEADER ---
        Container(
          height: 80, 
          padding: const EdgeInsets.symmetric(horizontal: 20),
          color: Theme.of(context).appBarTheme.backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
          child: Stack(
            alignment: Alignment.center, 
            children: [
              // LOGO
              Image.asset(
                'assets/logo.jpg',
                height: 50,
                fit: BoxFit.contain,
              ),

              // INFO & TOOLS
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.phone, color: Theme.of(context).colorScheme.secondary, size: 16),
                          const SizedBox(width: 5),
                          Text("Hotline: 093.189.2222", style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          Icon(Icons.store, color: Theme.of(context).colorScheme.secondary, size: 16),
                          const SizedBox(width: 5),
                          Text("Hệ thống 3 cửa hàng", style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min, 
                    children: [
                      Container(
                        width: 180,
                        height: 35,
                        margin: const EdgeInsets.only(right: 15),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: Theme.of(context).dividerColor),
                        ),
                        child: TextField(
                          style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color, fontSize: 13),
                          decoration: InputDecoration(
                            hintText: "Tìm kiếm...",
                            hintStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6)),
                            prefixIcon: Icon(Icons.search, color: Theme.of(context).colorScheme.secondary, size: 18),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(vertical: 8),
                            isDense: true,
                          ),
                          onChanged: (value) {
                            if (_debounceTimer?.isActive ?? false) _debounceTimer!.cancel();
                            _debounceTimer = Timer(const Duration(milliseconds: 500), () {
                              if (widget.onSearchResults != null) widget.onSearchResults!(value);
                            });
                          },
                        ),
                      ),
                      SizedBox(width: 40, height: 40, child: NotificationIconWithBadge()),
                      const SizedBox(width: 10),
                      // 🔥 ĐÃ SỬA: Xóa bỏ key: cartIconKey ở đây để tránh crash
                      SizedBox(width: 40, height: 40, child: CartIconWithBadge()),
                      const SizedBox(width: 10),
                      _buildIconBtn(Icons.person_outline, () async {
                        final user = await AuthService.getUser();
                        if (context.mounted) {
                          if (user != null) {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => const AccountScreen()));
                          } else {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => const LoginScreen()));
                          }
                        }
                      }),
                      if (!_isLoggedIn)
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: TextButton(
                            onPressed: () {
                              Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                            },
                            child: Text(
                              "Đăng nhập / Đăng ký",
                              style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontSize: 12),
                            ),
                          ),
                        ),
                    ],
                  )
                ],
              ),
            ],
          ),
        ),

        // --- MENU NAVIGATION ---
        MouseRegion(
          onEnter: (_) => setState(() => isHoveringMenu = true),
          onExit: (_) => setState(() => isHoveringMenu = false),
          child: Container(
            color: Theme.of(context).appBarTheme.backgroundColor ?? Theme.of(context).scaffoldBackgroundColor,
            width: double.infinity,
            child: Column(
              children: [
                SizedBox(
                  height: 50,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: navItems.asMap().entries.map((entry) {
                        int idx = entry.key;
                        String title = entry.value;
                        bool isHovered = hoveredIndex == idx;
                        
                        // LOGIC TÔ VÀNG: Nếu tab hiện tại trùng với index đang chọn
                        bool isSelected = _selectedIndex == idx; 

                        return MouseRegion(
                          onEnter: (_) {
                            _menuTimer?.cancel();
                            setState(() => hoveredIndex = idx);
                          },
                          onExit: (_) {
                            _menuTimer = Timer(const Duration(milliseconds: 200), () {
                              if (mounted) setState(() => hoveredIndex = null);
                            });
                          },
                          child: InkWell(
                            onTap: () => _onItemTapped(idx),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 15),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                border: (isSelected || isHovered) 
                                    ? Border(bottom: BorderSide(
                                        color: Theme.of(context).colorScheme.secondary, 
                                        width: 2)
                                      ) 
                                    : null,
                              ),
                              child: Text(
                                title.toUpperCase(),
                                style: TextStyle(
                                  color: isSelected 
                                      ? Theme.of(context).colorScheme.secondary
                                      : (isHovered ? Theme.of(context).colorScheme.secondary : Theme.of(context).textTheme.bodyMedium?.color),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  letterSpacing: 1,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                
                if (hoveredIndex == 1 && !isLoadingData)
                  _buildBrandDropdown(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBrandDropdown() {
    return MouseRegion(
      onEnter: (_) => _menuTimer?.cancel(),
      onExit: (_) {
        _menuTimer = Timer(const Duration(milliseconds: 200), () {
          if (mounted) setState(() => hoveredIndex = null);
        });
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 40),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
        ),
        child: Wrap(
          spacing: 30,
          runSpacing: 15,
          children: brands.map((brand) {
            return InkWell(
              onTap: () {
                if (widget.onFilterChanged != null) {
                  widget.onFilterChanged!(brand['_id'], null, null);
                }
                setState(() => hoveredIndex = null);
              },
              child: Text(
                brand['brandname'] ?? "Brand",
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 14),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildIconBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(50),
      child: Container(
        width: 40, 
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(border: Border.all(color: Theme.of(context).dividerColor), shape: BoxShape.circle),
        child: Icon(icon, color: Theme.of(context).iconTheme.color, size: 20),
      ),
    );
  }
}

class CartIconWithBadge extends StatefulWidget {
  const CartIconWithBadge({super.key});

  @override
  State<CartIconWithBadge> createState() => _CartIconWithBadgeState();
}

class NotificationIconWithBadge extends StatefulWidget {
  const NotificationIconWithBadge({super.key});

  @override
  State<NotificationIconWithBadge> createState() => _NotificationIconWithBadgeState();
}

class _NotificationIconWithBadgeState extends State<NotificationIconWithBadge> {
  int _count = 0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    fetchCount();
  }

  Future<void> fetchCount() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final res = await ApiService.get('/order/my-orders');
      final prefs = await SharedPreferences.getInstance();
      final readList = prefs.getStringList('notifications_read_ids') ?? [];
      final readIds = readList.toSet();
      int c = 0;
      if (res != null && res['success'] == true) {
        final List<dynamic> orders = res['data'] ?? [];
        for (final o in orders) {
          final id = o['_id']?.toString() ?? '';
          final status = (o['status'] ?? '').toString().toLowerCase();
          if ((status == 'pending' || status == 'preparing' || status == 'shipping') && !readIds.contains(id)) {
            c++;
          }
        }
      }
      if (mounted) {
        setState(() {
          _count = c;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        InkWell(
          onTap: () async {
            final changed = await Navigator.push(context, MaterialPageRoute(builder: (context) => const NotificationScreen()));
            if (!mounted) return;
            if (changed is int && changed > 0) {
              setState(() {
                _count = (_count - changed).clamp(0, 999);
              });
            } else {
              fetchCount();
            }
          },
          borderRadius: BorderRadius.circular(50),
          child: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: Theme.of(context).dividerColor), 
              shape: BoxShape.circle
            ),
            child: _isLoading
                ? Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: CircularProgressIndicator(
                      strokeWidth: 2, 
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                  )
                : Icon(Icons.notifications_none, color: Theme.of(context).iconTheme.color, size: 20),
          ),
        ),
        if (_count > 0 && !_isLoading)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFFF3B3B), 
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Theme.of(context).scaffoldBackgroundColor, 
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF3B3B).withOpacity(0.5),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              constraints: const BoxConstraints(
                minWidth: 18,
                minHeight: 18,
              ),
              child: Text(
                _count > 99 ? '99+' : '$_count',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}

class _CartIconWithBadgeState extends State<CartIconWithBadge> {
  int _cartCount = 0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    fetchCartCount();
    RealtimeService.cartCountStream.listen((count) {
      if (!mounted) return;
      setState(() => _cartCount = count);
    });
  }

  void refresh() {
    fetchCartCount();
  }

  Future<void> fetchCartCount() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      int count = await CartService.getCartItemCount();
      if (mounted) {
        setState(() {
          _cartCount = count;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        InkWell(
          onTap: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (context) => const CartScreen()));
            fetchCartCount();
          },
          borderRadius: BorderRadius.circular(50),
          child: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: Theme.of(context).dividerColor), 
              shape: BoxShape.circle
            ),
            child: _isLoading
                ? Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: CircularProgressIndicator(
                      strokeWidth: 2, 
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                  )
                : Icon(Icons.shopping_cart_outlined, color: Theme.of(context).iconTheme.color, size: 20),
          ),
        ),

        if (_cartCount > 0 && !_isLoading)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFFF3B3B), 
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Theme.of(context).scaffoldBackgroundColor, 
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF3B3B).withOpacity(0.5),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              constraints: const BoxConstraints(
                minWidth: 18,
                minHeight: 18,
              ),
              child: Text(
                _cartCount > 99 ? '99+' : '$_cartCount',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onPrimary,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}
