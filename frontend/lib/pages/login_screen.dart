import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'register_screen.dart';
import 'forgot_password_screen.dart';
import 'home_screen.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/cart_service.dart';
import 'package:dong_ho_deo_tay/admin/admin_dashboard.dart';
import '../widgets/app_notification.dart';

class LoginScreen extends StatefulWidget {
  final bool returnOnSuccess;
  const LoginScreen({super.key, this.returnOnSuccess = false});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  
  bool _isLoading = false;
  bool _obscurePassword = true;

  String get _usersBase => '${ApiService.baseUrl}/users';

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('$_usersBase/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': _usernameController.text.trim(),
          'password': _passwordController.text.trim(),
        }),
      );

      final body = jsonDecode(response.body);

      if (response.statusCode == 200) {
        await AuthService.saveUser(body);
        await CartService.syncGuestCartToServer();
        final bool isStaff = await AuthService.isStaff();
        if (mounted) {
          AppNotificationService.show("Đăng nhập thành công!", type: AppNotificationType.success);
          if (widget.returnOnSuccess) {
            Navigator.pop(context, true);
          } else {
            if (isStaff) {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const AdminDashboard()),
                (route) => false,
              );
            } else {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const HomeScreen()),
                (route) => false,
              );
            }
          }
        }
      } else {
        if (mounted) {
          AppNotificationService.show(body['message'] ?? "Đăng nhập thất bại", type: AppNotificationType.error);
        }
      }
    } catch (e) {
      if (mounted) {
        AppNotificationService.show("Lỗi kết nối: $e", type: AppNotificationType.error);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    bool isWideScreen = screenWidth > 900;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Bỏ hiệu ứng hạt

          Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1300),
              padding: const EdgeInsets.all(20),
              child: isWideScreen 
                  ? _buildWideLayout() // Giao diện PC (2 cột)
                  : _buildMobileLayout(), // Giao diện Mobile (1 cột dọc)
            ),
          ),
        ],
      ),
    );
  }

  // --- GIAO DIỆN MÁY TÍNH (2 CỘT) ---
  Widget _buildWideLayout() {
    return Row(
      children: [
        // CỘT TRÁI: FORM ĐĂNG NHẬP (45%)
        Expanded(
          flex: 45,
          child: _buildLoginForm(),
        ),
        
        const SizedBox(width: 60),

        // CỘT PHẢI: LOGO & GIỚI THIỆU (55%)
        Expanded(
          flex: 55,
          child: _buildBrandInfo(isDesktop: true), // Truyền cờ Desktop
        ),
      ],
    );
  }

  // --- GIAO DIỆN MOBILE ---
  Widget _buildMobileLayout() {
    return SingleChildScrollView(
      child: Column(
        children: [
          _buildBrandInfo(isDesktop: false),
          const SizedBox(height: 30),
          _buildLoginForm(),
        ],
      ),
    );
  }

  // Widget hiển thị Logo & Giới thiệu
  Widget _buildBrandInfo({required bool isDesktop}) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.center, 
      children: [
        Container(
          padding: EdgeInsets.zero, 
          child: Image.asset(
            'assets/logo1.jpg', 
            height: isDesktop ? 300 : 120, 
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(height: 0), 
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: Text(
            "Chào mừng bạn đến với hệ thống phân phối đồng hồ chính hãng hàng đầu Việt Nam.\n\n"
            "Tại Royal Watch, chúng tôi không chỉ bán đồng hồ, chúng tôi trao gửi những giá trị vĩnh cửu của thời gian.",
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 16, height: 1.6),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  // Widget hiển thị Form Đăng nhập
  Widget _buildLoginForm() {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(0.05) : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).brightness == Brightness.dark ? Theme.of(context).colorScheme.secondary.withOpacity(0.3) : Theme.of(context).dividerColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).brightness == Brightness.dark ? Colors.black.withOpacity(0.3) : Colors.black.withOpacity(0.05),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "ĐĂNG NHẬP",
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 28, 
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 5),
            Text("Chào mừng quay trở lại Royal Watch!", style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7))),
            const SizedBox(height: 30),

            _inputField("Email", Icons.email, _usernameController),
            const SizedBox(height: 20),
            
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
              decoration: _inputDecoration("Mật khẩu", Icons.lock).copyWith(
                suffixIcon: IconButton(
                  icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off, color: Theme.of(context).iconTheme.color?.withOpacity(0.6)),
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              validator: (value) => value!.isEmpty ? 'Vui lòng nhập mật khẩu' : null,
            ),
            
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()));
                },
                child: Text("Quên mật khẩu?", style: TextStyle(color: Theme.of(context).colorScheme.secondary)),
              ),
            ),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleLogin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.secondary,
                  foregroundColor: Theme.of(context).brightness == Brightness.dark ? Colors.black : Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 5,
                  shadowColor: Theme.of(context).colorScheme.secondary,
                ),
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.black)
                  : const Text("ĐĂNG NHẬP", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),

            const SizedBox(height: 25),

            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text("Chưa có tài khoản? ", style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7))),
                GestureDetector(
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const RegisterScreen()));
                  },
                  child: Text(
                    "Đăng ký ngay",
                    style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.bold, decoration: TextDecoration.underline),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _inputField(String label, IconData icon, TextEditingController ctrl) {
    return TextFormField(
      controller: ctrl,
      style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
      decoration: _inputDecoration(label, icon),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Vui lòng nhập $label';
        return null;
      },
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7)),
      prefixIcon: Icon(icon, color: Theme.of(context).colorScheme.secondary),
      filled: true,
      fillColor: Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(0.05) : Theme.of(context).cardColor,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(0.2) : Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(10),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: Theme.of(context).colorScheme.secondary),
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }
}
