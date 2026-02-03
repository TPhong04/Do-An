import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/api_service.dart';
import '../widgets/app_notification.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  // --- GIỮ NGUYÊN LOGIC CŨ ---
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  String get _baseUrl => '${ApiService.baseUrl}/users';

  @override
  void dispose() {
    _emailController.dispose();
    _phoneController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': _usernameController.text.trim(),
          'email': _emailController.text.trim(),
          'phone_number': _phoneController.text.trim(),
          'password': _passwordController.text.trim(),
        }),
      );

      final body = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        if (mounted) {
          AppNotificationService.show("Đăng ký thành công! Hãy đăng nhập.", type: AppNotificationType.success);
          Navigator.pop(context); // Quay về Login
        }
      } else {
        if (mounted) {
          AppNotificationService.show(body['message'] ?? "Lỗi đăng ký", type: AppNotificationType.error);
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
  // --- HẾT PHẦN LOGIC CŨ ---

  // --- BẮT ĐẦU GIAO DIỆN MỚI ---
  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;
    bool isWideScreen = screenWidth > 900;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Bỏ hiệu ứng hạt

          // 2. NÚT BACK (Quay lại)
          Positioned(
            top: 40,
            left: 20,
            child: IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),

          // 3. NỘI DUNG CHÍNH
          Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1200),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
              child: isWideScreen 
                  ? _buildWideLayout() // PC: 2 Cột
                  : _buildMobileLayout(), // Mobile: 1 Cột
            ),
          ),
        ],
      ),
    );
  }

  // --- LAYOUT PC (2 CỘT) ---
  Widget _buildWideLayout() {
    return Row(
      children: [
        // CỘT TRÁI: FORM ĐĂNG KÝ
        Expanded(
          flex: 50,
          child: SingleChildScrollView(child: _buildRegisterForm()),
        ),
        
        const SizedBox(width: 60),

        // CỘT PHẢI: LOGO & GIỚI THIỆU
        Expanded(
          flex: 50,
          child: _buildBrandInfo(isDesktop: true),
        ),
      ],
    );
  }

  // --- LAYOUT MOBILE (1 CỘT) ---
  Widget _buildMobileLayout() {
    return SingleChildScrollView(
      child: Column(
        children: [
          _buildBrandInfo(isDesktop: false),
          const SizedBox(height: 30),
          _buildRegisterForm(),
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
        // Logo
        Container(
          // ĐÃ SỬA: Bỏ padding (padding: EdgeInsets.zero) để ảnh sát lề
          padding: EdgeInsets.zero, 
          child: Image.asset(
            'assets/logo.jpg', 
            height: isDesktop ? 300 : 120, 
            fit: BoxFit.contain,
          ),
        ),
        
        // ĐÃ SỬA: Xóa bỏ khoảng cách (hoặc dùng số âm nếu ảnh gốc của bạn có viền trắng quá dày)
        const SizedBox(height: 0), 
            
        // Đoạn giới thiệu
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

  // Widget hiển thị Form Đăng Ký (Glassmorphism)
  Widget _buildRegisterForm() {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(0.05) : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).colorScheme.secondary.withOpacity(0.3), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          )
        ],
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "TẠO TÀI KHOẢN",
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 1),
            ),
            const SizedBox(height: 5),
            Text("Điền thông tin để trở thành thành viên", style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.6))),
            const SizedBox(height: 25),

            _input("Tên đăng nhập", Icons.person, _usernameController),
            const SizedBox(height: 15),
            _input("Email", Icons.email, _emailController),
            const SizedBox(height: 15),
            _input("Số điện thoại", Icons.phone, _phoneController, isNumber: true),
            const SizedBox(height: 15),
            _input("Mật khẩu", Icons.lock, _passwordController, isPass: true, isConfirm: false),
            const SizedBox(height: 15),
            _input("Nhập lại mật khẩu", Icons.lock_outline, _confirmPasswordController, isPass: true, isConfirm: true),

            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleRegister,
                style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.secondary,
              foregroundColor: Theme.of(context).brightness == Brightness.dark ? Colors.black : Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 5,
              shadowColor: Theme.of(context).colorScheme.secondary,
                ),
                child: _isLoading 
              ? CircularProgressIndicator(color: Theme.of(context).brightness == Brightness.dark ? Colors.black : Colors.white) 
                  : const Text("ĐĂNG KÝ NGAY", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            
            const SizedBox(height: 20),
             Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
            Text("Đã có tài khoản? ", style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7))),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
              child: Text(
                    "Đăng nhập",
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

  // Widget ô nhập liệu (Style Dark Tech)
  Widget _input(String label, IconData icon, TextEditingController ctrl, 
      {bool isPass = false, bool isNumber = false, bool isConfirm = false}) {
    return TextFormField(
      controller: ctrl,
      obscureText: isPass ? (isConfirm ? _obscureConfirmPassword : _obscurePassword) : false,
      keyboardType: isNumber ? TextInputType.phone : TextInputType.text,
      style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.7)),
        prefixIcon: Icon(icon, color: Theme.of(context).colorScheme.secondary),
        // Nút mắt ẩn/hiện mật khẩu
        suffixIcon: isPass ? IconButton(
          icon: Icon(
            (isConfirm ? _obscureConfirmPassword : _obscurePassword) 
                ? Icons.visibility 
                : Icons.visibility_off,
            color: Theme.of(context).textTheme.bodyMedium?.color?.withOpacity(0.6),
          ),
          onPressed: () {
            setState(() {
              if (isConfirm) {
                _obscureConfirmPassword = !_obscureConfirmPassword;
              } else {
                _obscurePassword = !_obscurePassword;
              }
            });
          },
        ) : null,
        filled: true,
        fillColor: Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(0.05) : Theme.of(context).cardColor,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Theme.of(context).dividerColor),
          borderRadius: BorderRadius.circular(10),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Theme.of(context).colorScheme.secondary),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      validator: (val) {
        if (val == null || val.isEmpty) return "Cần nhập $label";
        if (isConfirm && val != _passwordController.text) return "Mật khẩu không khớp";
        return null;
      },
    );
  }
}
