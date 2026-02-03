// ignore_for_file: use_build_context_synchronously, deprecated_member_use

import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../widgets/app_notification.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  
  // Controllers
  final _currentPassController = TextEditingController();
  final _newPassController = TextEditingController();
  final _confirmPassController = TextEditingController();

  // Visibility States
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  bool _isLoading = false;

  @override
  void dispose() {
    _currentPassController.dispose();
    _newPassController.dispose();
    _confirmPassController.dispose();
    super.dispose();
  }

  // Hàm gọi API đổi mật khẩu
  Future<void> _handleChangePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      // Lấy thông tin user hiện tại để lấy ID
      final user = await AuthService.getUser(); 
      if (user == null) {
          _showError("Không tìm thấy thông tin người dùng. Vui lòng đăng nhập lại.");
          return;
      }
      
      final userId = user['id'] ?? user['_id'];

      // Gọi API qua ApiService
      final response = await ApiService.post(
        'users/change-password/$userId',
        data: {
          "currentPassword": _currentPassController.text,
          "newPassword": _newPassController.text,
        },
      );

      // Kiểm tra phản hồi
      if (response == null) {
        _showError("Không nhận được phản hồi từ máy chủ");
      } else if (response is Map<String, dynamic> && response['success'] == false) {
        // Trường hợp lỗi trả về từ ApiService (hoặc backend trả success: false)
        _showError(response['message']?.toString() ?? "Lỗi đổi mật khẩu");
      } else {
        // Trường hợp thành công (Status 200 và không có flag success: false)
        if (mounted) {
          AppNotificationService.show("Đổi mật khẩu thành công!", type: AppNotificationType.success);
          Navigator.pop(context);
        }
      }
    } catch (e) {
      _showError("Lỗi kết nối: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    AppNotificationService.show(message, type: AppNotificationType.error);
  }

  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: Theme.of(context).appBarTheme.iconTheme?.color ?? (isDark ? Colors.white : Colors.black)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text("ĐỔI MẬT KHẨU", style: Theme.of(context).appBarTheme.titleTextStyle?.copyWith(color: Theme.of(context).colorScheme.primary)),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // Bỏ hiệu ứng hạt

          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction, // Validate tức thì
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  Icon(Icons.lock_reset, size: 80, color: Theme.of(context).colorScheme.secondary),
                  const SizedBox(height: 20),
                  Text(
                    "Tạo mật khẩu mới an toàn hơn",
                    style: TextStyle(color: isDark ? Colors.white70 : Colors.grey.shade600, fontSize: 16),
                  ),
                  const SizedBox(height: 40),

                  // 1. Mật khẩu cũ
                  _buildPasswordField(
                    controller: _currentPassController,
                    label: "Mật khẩu hiện tại",
                    obscureText: _obscureCurrent,
                    onToggleVisibility: () => setState(() => _obscureCurrent = !_obscureCurrent),
                    validator: (val) => val!.isEmpty ? "Vui lòng nhập mật khẩu hiện tại" : null,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 20),

                  // 2. Mật khẩu mới
                  _buildPasswordField(
                    controller: _newPassController,
                    label: "Mật khẩu mới",
                    obscureText: _obscureNew,
                    onToggleVisibility: () => setState(() => _obscureNew = !_obscureNew),
                    validator: (val) {
                      if (val == null || val.isEmpty) return "Vui lòng nhập mật khẩu mới";
                      if (val.length < 6) return "Mật khẩu phải trên 6 ký tự";
                      return null;
                    },
                    isDark: isDark,
                  ),
                  const SizedBox(height: 20),

                  // 3. Nhập lại mật khẩu mới
                  _buildPasswordField(
                    controller: _confirmPassController,
                    label: "Nhập lại mật khẩu mới",
                    obscureText: _obscureConfirm,
                    onToggleVisibility: () => setState(() => _obscureConfirm = !_obscureConfirm),
                    validator: (val) {
                      if (val != _newPassController.text) return "Mật khẩu không khớp";
                      return null;
                    },
                    isDark: isDark,
                  ),
                  const SizedBox(height: 40),

                  // Nút xác nhận
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleChangePassword,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme.of(context).colorScheme.secondary,
                        foregroundColor: isDark ? Colors.black : Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 2,
                        shadowColor: Colors.black12,
                      ),
                      child: _isLoading 
                        ? SizedBox(
                            width: 24, 
                            height: 24, 
                            child: CircularProgressIndicator(color: isDark ? Colors.black : Colors.white, strokeWidth: 2)
                          )
                        : const Text("XÁC NHẬN ĐỔI", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required bool obscureText,
    required VoidCallback onToggleVisibility,
    required String? Function(String?) validator,
    required bool isDark,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.grey.shade600),
        prefixIcon: Icon(Icons.lock_outline, color: Theme.of(context).colorScheme.secondary),
        suffixIcon: IconButton(
          icon: Icon(
            obscureText ? Icons.visibility : Icons.visibility_off,
            color: isDark ? Colors.white54 : Colors.grey,
          ),
          onPressed: onToggleVisibility,
        ),
        filled: true,
        fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: isDark ? Colors.white24 : Colors.grey.shade300),
          borderRadius: BorderRadius.circular(10),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: Theme.of(context).colorScheme.secondary),
          borderRadius: BorderRadius.circular(10),
        ),
        errorBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.redAccent),
          borderRadius: BorderRadius.circular(10),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderSide: const BorderSide(color: Colors.redAccent),
          borderRadius: BorderRadius.circular(10),
        ),
        errorStyle: const TextStyle(color: Colors.redAccent),
      ),
      validator: validator,
    );
  }
}
