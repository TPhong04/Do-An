import 'dart:convert';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/realtime_service.dart';
import '../widgets/app_notification.dart';

// 1. Model User (Dựa trên user.model.js)
class User {
  final String id;
  final String username;
  final String email;
  final String phoneNumber;
  final String role;

  User({
    required this.id,
    required this.username,
    required this.email,
    required this.phoneNumber,
    required this.role,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['_id'] ?? '',
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      phoneNumber: json['phone_number'] ?? '',
      role: json['role'] ?? 'buyer',
    );
  }
}

class AdminUserScreen extends StatefulWidget {
  const AdminUserScreen({super.key});

  @override
  State<AdminUserScreen> createState() => _AdminUserScreenState();
}

class _AdminUserScreenState extends State<AdminUserScreen> {
  List<User> _users = [];
  bool _isLoading = true;

  final String usersEndpoint = "/users";

  @override
  void initState() {
    super.initState();
    _fetchUsers();
    
    // ⭐ LẮNG NGHE CẬP NHẬT REALTIME
    RealtimeService.userUpdateStream.listen((_) {
      if (mounted && !_isLoading) {
        _fetchUsers();
      }
    });
  }

  // --- API: Lấy danh sách User ---
  Future<void> _fetchUsers() async {
    try {
      final data = await ApiService.get(usersEndpoint);
      if (data is List) {
        setState(() {
          _users = data.map((e) => User.fromJson(e)).toList();
          _isLoading = false;
        });
      } else if (data is Map && data['success'] == false) {
        if (mounted) {
          AppNotificationService.show("Lỗi: ${data['message']}", type: AppNotificationType.error);
        }
        setState(() => _isLoading = false);
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  // --- API: Cập nhật User ---
  Future<void> _updateUser(String id, Map<String, dynamic> body) async {
    try {
      final res = await ApiService.put("$usersEndpoint/$id", data: body);
      if (res is Map && (res['user'] != null || res['message'] != null)) {
        _fetchUsers(); // Tải lại danh sách sau khi sửa
        if (mounted) {
          AppNotificationService.show("Cập nhật thành công!", type: AppNotificationType.success);
        }
      } else if (res is Map && res['success'] == false) {
         if (mounted) {
          AppNotificationService.show("Lỗi: ${res['message']}", type: AppNotificationType.error);
        }
      } else {
        if (mounted) {
          AppNotificationService.show("Không thể cập nhật", type: AppNotificationType.error);
        }
      }
    } catch (e) {
    }
  }

  // --- API: Xóa User ---
  Future<void> _deleteUser(String id) async {
    try {
      final res = await ApiService.delete("$usersEndpoint/$id");
      if (res is Map && res['message'] != null) {
        _fetchUsers();
        if (mounted) {
           AppNotificationService.show("Đã xóa user", type: AppNotificationType.success);
        }
      } else if (res is Map && res['success'] == false) {
        if (mounted) {
          AppNotificationService.show("Lỗi: ${res['message']}", type: AppNotificationType.error);
        }
      }
    } catch (e) {
    }
  }

  // --- HIỂN THỊ DIALOG SỬA ---
  void _showEditDialog(User user) {
    final TextEditingController nameController = TextEditingController(text: user.username);
    final TextEditingController emailController = TextEditingController(text: user.email);
    final TextEditingController phoneController = TextEditingController(text: user.phoneNumber);
    final TextEditingController passController = TextEditingController(); // Để trống mặc định
    String selectedRole = user.role;
    
    // Đảm bảo role hợp lệ với enum trong model backend
    if (!['admin', 'staff', 'seller', 'buyer'].contains(selectedRole)) {
      selectedRole = 'buyer';
    }

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text("Chỉnh sửa tài khoản", style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildTextField("Tên đăng nhập", nameController),
                _buildTextField("Email", emailController),
                _buildTextField("Số điện thoại", phoneController),
                
                // Dropdown chọn Role
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: DropdownButtonFormField<String>(
                    value: selectedRole,
                    dropdownColor: Colors.white,
                    style: const TextStyle(color: Color(0xFF1E293B)),
                    decoration: InputDecoration(
                      labelText: "Vai trò",
                      labelStyle: const TextStyle(color: Color(0xFF64748B)),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.black12)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.blue.shade300)),
                    ),
                    items: ['admin', 'staff', 'seller', 'buyer'].map((role) {
                      return DropdownMenuItem(
                        value: role,
                        child: Text(role == 'staff' ? "NHÂN VIÊN" : role.toUpperCase()),
                      );
                    }).toList(),
                    onChanged: (val) => selectedRole = val!,
                  ),
                ),

                _buildTextField("Mật khẩu mới (Để trống nếu không đổi)", passController, isPass: true),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text("Hủy", style: TextStyle(color: Colors.grey.shade600)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade700,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                // Tạo body gửi lên server
                Map<String, dynamic> updateData = {
                  "username": nameController.text,
                  "email": emailController.text,
                  "phone_number": phoneController.text,
                  "role": selectedRole,
                };

                // Chỉ gửi password nếu admin có nhập vào
                if (passController.text.isNotEmpty) {
                  updateData["password"] = passController.text;
                }

                _updateUser(user.id, updateData);
                Navigator.pop(ctx);
              },
              child: const Text("Lưu Thay Đổi", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTextField(String label, TextEditingController controller, {bool isPass = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextField(
        controller: controller,
        obscureText: isPass,
        style: const TextStyle(color: Color(0xFF1E293B)),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: Color(0xFF64748B)),
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.black12)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.blue.shade300)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent, // Nền trong suốt để lấy màu từ Dashboard
      appBar: AppBar(
        title: Text(
          "QUẢN LÝ TÀI KHOẢN", 
          style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold, letterSpacing: 1.2)
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: false,
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: Colors.blue.shade700))
          : ListView.builder(
              padding: const EdgeInsets.all(24),
              itemCount: _users.length,
              itemBuilder: (context, index) {
                final user = _users[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                    border: Border.all(color: Colors.blue.shade50),
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    leading: CircleAvatar(
                      radius: 24,
                      backgroundColor: _getRoleColor(user.role).withOpacity(0.1),
                      child: Text(
                        user.username[0].toUpperCase(), 
                        style: TextStyle(color: _getRoleColor(user.role), fontWeight: FontWeight.bold)
                      ),
                    ),
                    title: Text(
                      user.username,
                      style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text("Email: ${user.email}", style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                        Text("SĐT: ${user.phoneNumber}", style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _getRoleColor(user.role).withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: _getRoleColor(user.role).withOpacity(0.3), width: 1)
                          ),
                          child: Text(
                            user.role.toUpperCase(),
                            style: TextStyle(color: _getRoleColor(user.role), fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        )
                      ],
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(Icons.edit_outlined, color: Colors.blue.shade600),
                          onPressed: () => _showEditDialog(user),
                        ),
                        IconButton(
                          icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
                          onPressed: () {
                            // Confirm delete
                            showDialog(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                backgroundColor: Colors.white,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                title: Row(
                                  children: [
                                    Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700, size: 28),
                                    const SizedBox(width: 12),
                                    const Text("Xác nhận xóa?", style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
                                  ],
                                ),
                                content: Text("Bạn có chắc muốn xóa user: ${user.username}?", style: const TextStyle(color: Color(0xFF64748B))),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx), 
                                    child: Text("Hủy", style: TextStyle(color: Colors.grey.shade600))
                                  ),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600),
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      _deleteUser(user.id);
                                    },
                                    child: const Text("Xóa Vĩnh Viễn", style: TextStyle(color: Colors.white)),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'admin': return Colors.red.shade600;
      case 'seller': return Colors.orange.shade700;
      default: return Colors.blue.shade700;
    }
  }
}
