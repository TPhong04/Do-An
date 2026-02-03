// ignore_for_file: unused_import

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../services/realtime_service.dart';
import 'admin_notification_screen.dart';
import '../services/auth_service.dart';
import '../pages/login_screen.dart';

// Import các màn hình con
import 'admin_product_tab.dart';
import 'admin_order_tab.dart';
import 'admin_revenue_tab.dart';
import 'admin_category_screen.dart';
import 'admin_brand_screen.dart';
import 'admin_user_screen.dart'; 
import 'admin_gender_screen.dart';
import 'admin_coupon_screen.dart';
import 'admin_purchase_order_tab.dart';
import 'admin_outbound_tab.dart';
import 'admin_staff_screen.dart';

class AdminDashboard extends StatefulWidget {
  final int initialIndex;
  const AdminDashboard({super.key, this.initialIndex = 0});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;
  Map<String, dynamic>? _currentUser;

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialIndex;
    _loadUser();
  }

  Future<void> _loadUser() async {
    final user = await AuthService.getUser();
    if (mounted) {
      setState(() => _currentUser = user);
    }
  }

  // Danh sách màn hình (Thứ tự khớp với index menu)
  final List<Widget> _screens = [
    const AdminProductTab(),        // 0
    const AdminPurchaseOrderTab(),  // 1
    const AdminOutboundTab(),       // 2
    const AdminBrandScreen(),       // 3
    const AdminCategoryScreen(),    // 4
    const AdminGenderScreen(),      // 5
    const AdminOrderTab(),          // 6
    const AdminStaffScreen(),       // 7 (Mới)
    const AdminUserScreen(),        // 8
    const AdminCouponScreen(),      // 9
    const AdminRevenueTab(),        // 10
  ];

  bool get _isAdmin => _currentUser?['role'] == 'admin';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Row(
        children: [
          // --- SIDEBAR ---
          Container(
            width: 260,
            decoration: BoxDecoration(
              color: Colors.blue.shade800,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 10,
                  offset: const Offset(5, 0),
                ),
              ],
            ),
            child: Column(
              children: [
                // Header (User Profile)
                Container(
                  padding: const EdgeInsets.only(top: 40, bottom: 20),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 70,
                        height: 70,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withOpacity(0.3), width: 3),
                          boxShadow: [
                            BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 8)
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(35),
                          child: _currentUser != null && _currentUser!['avatar'] != null
                              ? Image.network(
                                  _currentUser!['avatar'].toString().startsWith('http')
                                      ? _currentUser!['avatar']
                                      : "${ApiService.imageUrl}${_currentUser!['avatar']}",
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => const Icon(Icons.person, size: 40, color: Colors.white),
                                )
                              : const Icon(Icons.person, size: 40, color: Colors.white),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _currentUser?['fullname']?.toString().toUpperCase() ?? "ADMIN",
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _currentUser?['email'] ?? "",
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.6),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Divider(color: Colors.white10, height: 1),
                ),
                const SizedBox(height: 20),
                
                // Menu Items
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      _buildSideBarItem(0, "SẢN PHẨM", Icons.watch),
                      _buildSideBarItem(1, "NHẬP HÀNG", Icons.add_business_outlined),
                      _buildSideBarItem(2, "XUẤT KHO", Icons.unarchive_outlined),
                      _buildSideBarItem(3, "THƯƠNG HIỆU", Icons.branding_watermark),
                      _buildSideBarItem(4, "DANH MỤC", Icons.category),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        child: Divider(color: Colors.white10),
                      ),
                      _buildSideBarItem(5, "GIỚI TÍNH", Icons.people_alt),
                      _buildSideBarItem(6, "ĐƠN HÀNG", Icons.list_alt),
                      
                      // Chỉ Admin mới thấy Quản lý nhân sự, Người dùng, Mã giảm giá và Doanh thu
                      if (_isAdmin) ...[
                        _buildSideBarItem(7, "NHÂN VIÊN", Icons.badge_outlined),
                        _buildSideBarItem(8, "NGƯỜI DÙNG", Icons.people),
                        _buildSideBarItem(9, "MÃ GIẢM GIÁ", Icons.confirmation_number),
                        _buildSideBarItem(10, "DOANH THU", Icons.analytics),
                      ],
                    ],
                  ),
                ),
                
                // Nút Thoát
                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextButton.icon(
                      onPressed: () {
                        AuthService.logout().then((_) {
                          if (!mounted) return;
                          Navigator.pushAndRemoveUntil(
                            context,
                            MaterialPageRoute(builder: (context) => const LoginScreen()),
                            (route) => false,
                          );
                        });
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                        minimumSize: const Size(double.infinity, 50),
                      ),
                      icon: const Icon(Icons.logout, color: Colors.redAccent, size: 20),
                      label: const Text("ĐĂNG XUẤT", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    ),
                  ),
                )
              ],
            ),
          ),

          // --- CONTENT ---
          Expanded(
            child: Column(
              children: [
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(bottom: BorderSide(color: Colors.black12)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "BẢNG ĐIỀU KHIỂN",
                        style: TextStyle(
                          color: Colors.blue.shade800, 
                          fontWeight: FontWeight.bold, 
                          letterSpacing: 1.2,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const _AdminNotificationIconWithBadge(),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    color: const Color(0xFFF8FAFC),
                    child: _screens[_selectedIndex],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSideBarItem(int index, String title, IconData icon) {
    bool isSelected = _selectedIndex == index;
    return InkWell(
      onTap: () => setState(() => _selectedIndex = index),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white.withOpacity(0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              icon, 
              color: isSelected ? Colors.white : Colors.white.withOpacity(0.5), 
              size: 20
            ),
            const SizedBox(width: 16),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? Colors.white : Colors.white.withOpacity(0.7),
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminNotificationIconWithBadge extends StatefulWidget {
  const _AdminNotificationIconWithBadge();

  @override
  State<_AdminNotificationIconWithBadge> createState() => _AdminNotificationIconWithBadgeState();
}

class _AdminNotificationIconWithBadgeState extends State<_AdminNotificationIconWithBadge> {
  int _count = 0;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _fetchCount();
    RealtimeService.adminPendingCountStream.listen((c) {
      if (!mounted) return;
      setState(() => _count = c);
    });
  }

  Future<void> _fetchCount() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final readList = prefs.getStringList('admin_notifications_read_ids') ?? [];
      final readIds = readList.toSet();
      final res = await ApiService.get('/order/admin/all');
      int c = 0;
      if (res != null && res['success'] == true) {
        final List<dynamic> orders = res['data'] ?? [];
        for (final o in orders) {
          final id = o['_id']?.toString() ?? '';
          final status = (o['status'] ?? '').toString().toLowerCase();
          if (status == 'pending' && !readIds.contains(id)) {
            c++;
          }
        }
      }
      if (mounted) {
        setState(() {
          _count = c;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        InkWell(
          onTap: () async {
            final changed = await Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AdminNotificationScreen()),
            );
            if (!mounted) return;
            if (changed is int && changed > 0) {
              setState(() {
                _count = (_count - changed).clamp(0, 999);
              });
            } else {
              _fetchCount();
            }
          },
          borderRadius: BorderRadius.circular(50),
          child: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              shape: BoxShape.circle
            ),
            child: _loading
                ? Padding(
                    padding: const EdgeInsets.all(10.0),
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blue.shade700),
                  )
                : Icon(Icons.notifications_none, color: Colors.blue.shade700, size: 20),
          ),
        ),
        if (_count > 0 && !_loading)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFFF3B3B),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 2),
              ),
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              child: Text(
                _count > 99 ? '99+' : '$_count',
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}
