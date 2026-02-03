import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/api_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;
  bool _codeSent = false;
  String _email = '';

  String get _baseUrl => '${ApiService.baseUrl}/users';

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // Bước 1: Gửi mã xác thực
  Future<void> _sendResetCode() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': _emailController.text.trim()}),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        setState(() {
          _codeSent = true;
          _email = _emailController.text.trim();
        });
        _showMessage('Mã xác thực đã được gửi đến email của bạn');
      } else {
        _showMessage(data['message'] ?? 'Gửi mã thất bại', isError: true);
      }
    } catch (e) {
      _showMessage('Lỗi kết nối: $e', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // Bước 2: Xác thực mã và đặt lại mật khẩu
  Future<void> _resetPassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': _email,
          'resetCode': _codeController.text.trim(),
          'newPassword': _newPasswordController.text,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        _showMessage('Đặt lại mật khẩu thành công!');
        // Quay về màn hình đăng nhập sau 2 giây
        await Future.delayed(Duration(seconds: 2));
        Navigator.pop(context);
      } else {
        _showMessage(
          data['message'] ?? 'Đặt lại mật khẩu thất bại',
          isError: true,
        );
      }
    } catch (e) {
      _showMessage('Lỗi kết nối: $e', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.black),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 600) {
            return buildMobileLayout();
          } else {
            return buildDesktopLayout();
          }
        },
      ),
    );
  }

  Widget buildDesktopLayout() {
    return Row(
      children: [
        Expanded(flex: 2, child: buildResetForm()),
        Expanded(flex: 3, child: buildBrandSection()),
      ],
    );
  }

  Widget buildMobileLayout() {
    return SingleChildScrollView(child: Column(children: [buildResetForm()]));
  }

  Widget buildResetForm() {
    return Container(
      color: Colors.white,
      padding: EdgeInsets.all(48.0),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Khôi phục mật khẩu',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text(
              _codeSent
                  ? 'Nhập mã xác thực và mật khẩu mới'
                  : 'Nhập email để nhận mã xác thực',
              style: TextStyle(fontSize: 18, color: Colors.grey[700]),
            ),
            SizedBox(height: 40),

            // Hiển thị form theo trạng thái
            if (!_codeSent) ...[
              // Bước 1: Nhập email
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Vui lòng nhập email';
                  }
                  if (!value.contains('@')) {
                    return 'Email không hợp lệ';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(
                    Icons.email_outlined,
                    color: Color(0xFF4CAF50),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
              ),
              SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _sendResetCode,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.yellow[700],
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                  ),
                  child: _isLoading
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.black,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'Gửi mã xác thực',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ] else ...[
              // Bước 2: Nhập mã và mật khẩu mới
              TextFormField(
                controller: _codeController,
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Vui lòng nhập mã xác thực';
                  }
                  if (value.length != 6) {
                    return 'Mã xác thực phải có 6 số';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  labelText: 'Mã xác thực (6 số)',
                  prefixIcon: Icon(
                    Icons.lock_outline,
                    color: Color(0xFF4CAF50),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
              ),
              SizedBox(height: 20),
              TextFormField(
                controller: _newPasswordController,
                obscureText: true,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Vui lòng nhập mật khẩu mới';
                  }
                  if (value.length < 6) {
                    return 'Mật khẩu phải có ít nhất 6 ký tự';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  labelText: 'Mật khẩu mới',
                  prefixIcon: Icon(Icons.vpn_key, color: Color(0xFF4CAF50)),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
              ),
              SizedBox(height: 20),
              TextFormField(
                controller: _confirmPasswordController,
                obscureText: true,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Vui lòng nhập lại mật khẩu';
                  }
                  if (value != _newPasswordController.text) {
                    return 'Mật khẩu không khớp';
                  }
                  return null;
                },
                decoration: InputDecoration(
                  labelText: 'Xác nhận mật khẩu mới',
                  prefixIcon: Icon(Icons.vpn_key, color: Color(0xFF4CAF50)),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                ),
              ),
              SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _resetPassword,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.yellow[700],
                    padding: EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8.0),
                    ),
                  ),
                  child: _isLoading
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.black,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'Đặt lại mật khẩu',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              SizedBox(height: 20),
              TextButton(
                onPressed: () {
                  setState(() {
                    _codeSent = false;
                    _codeController.clear();
                    _newPasswordController.clear();
                    _confirmPasswordController.clear();
                  });
                },
                child: Text('Gửi lại mã xác thực'),
              ),
            ],

            SizedBox(height: 20),

            // Quay lại đăng nhập
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Nhớ mật khẩu của bạn?'),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Quay lại Đăng nhập'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget buildBrandSection() {
    return Container(
      color: Color(0xFF333333),
      padding: EdgeInsets.all(48.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Image.asset('assets/logo.jpg', height: 250),
          SizedBox(height: 20),
          Text(
            'Royal Watch',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.yellow[700],
            ),
          ),
          Text(
            'Be the master of your time',
            style: TextStyle(
              fontSize: 16,
              fontStyle: FontStyle.italic,
              color: Colors.white70,
            ),
          ),
          SizedBox(height: 40),
          Text(
            'Chào mừng bạn trở lại với Royal Watch.\nTại đây, mỗi khoảnh khắc không chỉ được đo bằng thời gian, mà còn bằng giá trị, phong cách và đẳng cấp.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 16, height: 1.5),
          ),
          SizedBox(height: 20),
          Text(
            'Cảm ơn bạn đã tiếp tục đồng hành cùng chúng tôi\nnơi nghệ thuật chế tác tinh xảo gặp gỡ sự tinh tế trong từng chi tiết.\nRoyal Watch – Vì thời gian là di sản của những người biết trân trọng.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 16, height: 1.5),
          ),
        ],
      ),
    );
  }
}
