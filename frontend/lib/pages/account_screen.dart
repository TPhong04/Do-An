// ignore_for_file: unused_field, unused_import

import 'package:flutter/material.dart';
import '../widgets/top_header.dart';
import '../widgets/footer_widget.dart';
import 'login_screen.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import 'package:dong_ho_deo_tay/admin/admin_dashboard.dart'; 
import 'order_history_screen.dart'; 
import 'change_password_screen.dart';
import '../widgets/app_notification.dart';
import '../services/theme_service.dart';

class AccountScreen extends StatefulWidget {
  const AccountScreen({super.key});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  // Dữ liệu mặc định
  Map<String, dynamic> user = {
    "username": "Đang tải...", 
    "email": "...",
    "phone_number": "...", 
    "role": "buyer",
  };
  
  bool _isAdmin = false;
  bool _isStaff = false;
  String _roleLabel = "Khách hàng";
  bool _isLoading = true;
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  bool _isSaving = false;
  bool _isLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final userData = await AuthService.getUser();
    final role = await AuthService.getRole();
    
    if (userData != null) {
      if (mounted) {
        setState(() {
          _isLoggedIn = true;
          user = userData;
          _isAdmin = (role == 'admin');
          _isStaff = (role == 'staff' || role == 'admin');
          
          // Thiết lập nhãn hiển thị cho vai trò
          switch (role) {
            case 'admin':
              _roleLabel = "Quản trị viên (Admin)";
              break;
            case 'staff':
              _roleLabel = "Nhân viên hệ thống";
              break;
            case 'seller':
              _roleLabel = "Người bán đối tác";
              break;
            default:
              _roleLabel = "Khách hàng";
          }
          
          _isLoading = false;
          _nameCtrl.text = (user['username'] ?? user['name'] ?? '').toString();
          _phoneCtrl.text = (user['phone_number'] ?? user['phone'] ?? '').toString();
          _emailCtrl.text = (user['email'] ?? '').toString();
        });
      }
      final userId = (userData['id'] ?? userData['_id'] ?? '').toString();
      if (userId.isNotEmpty) {
        try {
          final res = await ApiService.get('/users/$userId');
          if (res is Map) {
            final raw = (res['data'] is Map)
                ? Map<String, dynamic>.from(res['data'])
                : (res['user'] is Map)
                    ? Map<String, dynamic>.from(res['user'])
                    : Map<String, dynamic>.from(res);
            if (raw != null && mounted) {
              setState(() {
                user = raw;
                _nameCtrl.text = (raw['username'] ?? raw['name'] ?? '').toString();
                _phoneCtrl.text = (raw['phone_number'] ?? raw['phone'] ?? '').toString();
                _emailCtrl.text = (raw['email'] ?? '').toString();
              });
            }
          }
        } catch (_) {}
      }
    } else {
      if (mounted) {
        setState(() {
          _isLoggedIn = false;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleLogout() async {
    await AuthService.logout();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context, 
        MaterialPageRoute(builder: (context) => const LoginScreen()), 
        (route) => false
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Bỏ hiệu ứng hạt

          // NỘI DUNG CHÍNH
          SingleChildScrollView(
            child: Column(
              children: [
                const TopHeader(initialIndex: 7),

                const SizedBox(height: 40),

                if (!_isLoggedIn)
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxWidth: 800),
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    padding: const EdgeInsets.all(30),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withOpacity(0.05) : Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: isDark ? Theme.of(context).colorScheme.secondary.withOpacity(0.3) : Theme.of(context).dividerColor),
                    ),
                    child: Column(
                      children: [
                        Text(
                          "Bạn đang ở chế độ khách",
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.secondary,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "Đăng nhập để xem lịch sử đơn hàng và quản lý tài khoản",
                          style: TextStyle(color: isDark ? Colors.white70 : Colors.grey.shade700),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ElevatedButton(
                              onPressed: () {
                                Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                              },
                              child: const Text("Đăng nhập"),
                            ),
                            const SizedBox(width: 12),
                            OutlinedButton(
                              onPressed: () {
                                Navigator.push(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                              },
                              child: const Text("Đăng ký"),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                if (_isLoggedIn)
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 800), // Giới hạn chiều rộng cho đẹp
                  margin: const EdgeInsets.symmetric(horizontal: 20),
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withOpacity(0.05) : Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: isDark ? Theme.of(context).colorScheme.secondary.withOpacity(0.3) : Theme.of(context).dividerColor),
                    boxShadow: isDark 
                      ? [
                          BoxShadow(
                            color: Theme.of(context).colorScheme.secondary.withOpacity(0.1),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          )
                        ]
                      : [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 5),
                          )
                        ],
                  ),
                  child: Column(
                    children: [
                      // 🔥 ĐÃ SỬA: AVATAR XỬ LÝ LỖI MẠNG
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Theme.of(context).colorScheme.secondary, width: 2),
                        ),
                        child: ClipOval(
                          child: Image.network(
                            "https://i.pravatar.cc/300",
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              // Trả về icon mặc định khi không load được ảnh
                              return Container(
                                color: isDark ? Colors.white10 : Colors.grey.shade200,
                                child: Icon(Icons.person, size: 50, color: Theme.of(context).colorScheme.secondary),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      
                      Text(
                        user['username'] ?? "Người dùng",
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.secondary,
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        user['email'] ?? "email@example.com",
                        style: TextStyle(color: isDark ? Colors.white70 : Colors.grey.shade600, fontSize: 14),
                      ),

                      const SizedBox(height: 30),
                      Divider(color: Theme.of(context).dividerColor),
                      const SizedBox(height: 30),

                      // Thông tin chi tiết
                      _buildInfoRow(Icons.phone, "Số điện thoại", user['phone_number'] ?? "Chưa cập nhật", isDark),
                      const SizedBox(height: 15),
                      _buildInfoRow(Icons.badge, "Vai trò", _roleLabel, isDark),
                      
                      const SizedBox(height: 40),

                      
                      if (_isStaff)
                        _buildMenuCard(
                          title: "Trang quản trị (Dashboard)",
                          icon: Icons.admin_panel_settings,
                          description: "Quản lý sản phẩm, đơn hàng, kho bãi",
                          isHighlight: true,
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminDashboard()));
                          },
                          isDark: isDark,
                        ),

                      _buildMenuCard(
                        title: "Chỉnh sửa thông tin cá nhân",
                        icon: Icons.edit,
                        description: "Cập nhật tên, số điện thoại, email",
                        onTap: _showEditDialog,
                        isDark: isDark,
                      ),

                      _buildMenuCard(
                        title: "Chủ đề giao diện",
                        icon: Icons.color_lens,
                        description: "Chuyển sang nền trắng hoặc giao diện tối",
                        onTap: _showThemeDialog,
                        isDark: isDark,
                      ),
                      
                      if (_isLoggedIn)
                        _buildMenuCard(
                          title: "Lịch sử mua hàng",
                          icon: Icons.receipt_long,
                          description: "Xem lại danh sách đơn hàng đã đặt",
                          onTap: () {
                            Navigator.push(context, MaterialPageRoute(builder: (context) => const OrderHistoryScreen()));
                          },
                          isDark: isDark,
                        ),
                        
                      
                      if (_isLoggedIn)
                        _buildMenuCard(
                          title: "Đổi mật khẩu",
                          icon: Icons.lock_reset,
                          description: "Cập nhật mật khẩu mới bảo mật hơn",
                          onTap: () {
                            Navigator.push(
                              context, 
                              MaterialPageRoute(builder: (context) => const ChangePasswordScreen())
                            );
                          },
                          isDark: isDark,
                        ),

                      // 4. Đăng xuất
                      if (_isLoggedIn)
                        _buildMenuCard(
                          title: "Đăng xuất",
                          icon: Icons.logout,
                          description: "Thoát khỏi tài khoản hiện tại",
                          isHighlight: false,
                          onTap: _handleLogout,
                          isDark: isDark,
                        ),
                    ],
                  ),
                ),

                const SizedBox(height: 50),
                FooterWidget(),
              ],
            ),
          )
        ],
      ),
    );
  }

  void _showThemeDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        final mode = ThemeService.themeMode.value;
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Chọn chủ đề", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.wb_sunny_outlined),
                title: const Text("Sáng (nền trắng)"),
                trailing: mode == ThemeMode.light ? const Icon(Icons.check, color: Colors.blue) : null,
                onTap: () async {
                  await ThemeService.setLight();
                  if (mounted) Navigator.pop(context);
                  AppNotificationService.show("Đã chuyển sang giao diện sáng", type: AppNotificationType.success);
                },
              ),
              ListTile(
                leading: const Icon(Icons.nights_stay_outlined),
                title: const Text("Tối (hiện tại)"),
                trailing: mode == ThemeMode.dark ? const Icon(Icons.check, color: Colors.blue) : null,
                onTap: () async {
                  await ThemeService.setDark();
                  if (mounted) Navigator.pop(context);
                  AppNotificationService.show("Đã chuyển sang giao diện tối", type: AppNotificationType.success);
                },
              ),
              ListTile(
                leading: const Icon(Icons.settings_suggest_outlined),
                title: const Text("Theo hệ thống"),
                trailing: mode == ThemeMode.system ? const Icon(Icons.check, color: Colors.blue) : null,
                onTap: () async {
                  await ThemeService.setSystem();
                  if (mounted) Navigator.pop(context);
                  AppNotificationService.show("Theo cài đặt hệ thống", type: AppNotificationType.info);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _updateProfile() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      final data = {
        'username': _nameCtrl.text.trim(),
        'phone_number': _phoneCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
      };
      final userId = (user['id'] ?? user['_id'] ?? '').toString();
      if (userId.isEmpty) {
        if (mounted) {
          AppNotificationService.show("Không xác định được tài khoản", type: AppNotificationType.error);
        }
        setState(() => _isSaving = false);
        return;
      }
      final res = await ApiService.put('/users/$userId', data: data);
      if (res is Map && (res['user'] != null || res['data'] != null)) {
        final updated = res['user'] ?? res['data'] ?? data;
        setState(() {
          user['username'] = updated['username'] ?? data['username'];
          user['phone_number'] = updated['phone_number'] ?? data['phone_number'];
          user['email'] = updated['email'] ?? data['email'];
          user['id'] = userId;
        });
        await AuthService.saveUser({'user': user});
        if (mounted) {
          Navigator.pop(context);
          AppNotificationService.show("Cập nhật thành công", type: AppNotificationType.success);
        }
      } else {
        final msg = (res is Map ? res['message'] : null) ?? "Cập nhật thất bại";
        if (mounted) {
          AppNotificationService.show(msg, type: AppNotificationType.error);
        }
      }
    } catch (e) {
      if (mounted) {
        AppNotificationService.show("Lỗi: $e", type: AppNotificationType.error);
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showEditDialog() {
    _nameCtrl.text = (user['username'] ?? user['name'] ?? '').toString();
    _phoneCtrl.text = (user['phone_number'] ?? user['phone'] ?? '').toString();
    _emailCtrl.text = (user['email'] ?? '').toString();
    showDialog(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: theme.cardColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: Text("Chỉnh sửa thông tin", style: TextStyle(color: theme.colorScheme.primary)),
          content: SizedBox(
            width: 500,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: _nameCtrl,
                  style: TextStyle(color: theme.textTheme.bodyMedium?.color),
                  decoration: _profileInputDecoration("Họ và tên", Icons.person, theme, isDark),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: TextStyle(color: theme.textTheme.bodyMedium?.color),
                  decoration: _profileInputDecoration("Số điện thoại", Icons.phone, theme, isDark),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: TextStyle(color: theme.textTheme.bodyMedium?.color),
                  decoration: _profileInputDecoration("Email", Icons.email, theme, isDark),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("Hủy", style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7))),
            ),
            ElevatedButton(
              onPressed: _isSaving ? null : _updateProfile,
              style: ElevatedButton.styleFrom(backgroundColor: theme.colorScheme.primary, foregroundColor: theme.colorScheme.onPrimary),
              child: _isSaving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text("Lưu"),
            )
          ],
        );
      },
    );
  }

  InputDecoration _profileInputDecoration(String label, IconData icon, ThemeData theme, bool isDark) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
      prefixIcon: Icon(icon, color: theme.colorScheme.primary),
      filled: true,
      fillColor: isDark ? Colors.black.withOpacity(0.4) : theme.cardColor.withOpacity(0.7),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: theme.dividerColor), borderRadius: BorderRadius.circular(12)),
      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: theme.colorScheme.primary), borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, bool isDark) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.secondary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: Theme.of(context).colorScheme.secondary, size: 20),
        ),
        const SizedBox(width: 15),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade600, fontSize: 12)),
            Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black87)),
          ],
        )
      ],
    );
  }

  Widget _buildMenuCard({
    required String title,
    required IconData icon,
    required String description,
    required VoidCallback onTap,
    bool isHighlight = false,
    required bool isDark,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: isHighlight 
            ? Colors.orange.withOpacity(0.1) 
            : (isDark ? Colors.white.withOpacity(0.05) : Colors.white),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isHighlight 
              ? Colors.orange 
              : (isDark ? Colors.white10 : Colors.grey.shade200)
          ),
          boxShadow: isDark ? [] : [
            BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 5, offset: const Offset(0, 2))
          ],
        ),
        child: Row(
          children: [
            Icon(icon, size: 30, color: isHighlight ? Colors.orange : Theme.of(context).colorScheme.secondary),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isHighlight ? Colors.orange : (isDark ? Colors.white : Colors.black87))),
                  Text(description, style: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade600, fontSize: 13)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, size: 16, color: isDark ? Colors.white24 : Colors.grey.shade300),
          ],
        ),
      ),
    );
  }
}
