import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/realtime_service.dart';
import '../widgets/app_notification.dart';
import 'admin_staff_detail_screen.dart';

class AdminStaffScreen extends StatefulWidget {
  const AdminStaffScreen({super.key});

  @override
  State<AdminStaffScreen> createState() => _AdminStaffScreenState();
}

class _AdminStaffScreenState extends State<AdminStaffScreen> {
  List<dynamic> _staffList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchStaff();
    
    // ⭐ LẮNG NGHE CẬP NHẬT REALTIME
    RealtimeService.userUpdateStream.listen((_) {
      if (mounted && !_isLoading) {
        _fetchStaff();
      }
    });
  }

  Future<void> _fetchStaff() async {
    setState(() => _isLoading = true);
    try {
      // Lấy toàn bộ user và lọc role là 'admin' hoặc 'staff' (hoặc 'seller' tùy backend)
      final data = await ApiService.get("/users");
      if (data is List) {
        setState(() {
          _staffList = data.where((u) => u['role'] == 'admin' || u['role'] == 'staff' || u['role'] == 'seller').toList();
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      AppNotificationService.show("Lỗi tải danh sách nhân viên", type: AppNotificationType.error);
    }
  }

  Future<void> _updateRole(String userId, String newRole) async {
    try {
      final res = await ApiService.put("/users/$userId", data: {"role": newRole});
      if (res != null && res['success'] != false) {
        AppNotificationService.show("Cập nhật quyền thành công", type: AppNotificationType.success);
        _fetchStaff();
      } else {
        AppNotificationService.show(res?['message'] ?? "Lỗi cập nhật", type: AppNotificationType.error);
      }
    } catch (e) {
      AppNotificationService.show("Lỗi kết nối", type: AppNotificationType.error);
    }
  }

  Future<void> _updateStatus(String userId, bool status) async {
    try {
      final res = await ApiService.put("/users/$userId", data: {"isActive": status});
      if (res != null && res['success'] != false) {
        AppNotificationService.show(status ? "Đã mở khóa tài khoản" : "Đã khóa tài khoản", type: AppNotificationType.success);
        _fetchStaff();
      } else {
        AppNotificationService.show(res?['message'] ?? "Lỗi cập nhật", type: AppNotificationType.error);
      }
    } catch (e) {
      AppNotificationService.show("Lỗi kết nối", type: AppNotificationType.error);
    }
  }

  void _showEditStaffDialog(dynamic staff) {
    final nameCtrl = TextEditingController(text: staff['username']);
    final emailCtrl = TextEditingController(text: staff['email']);
    final phoneCtrl = TextEditingController(text: staff['phone_number']);
    final passCtrl = TextEditingController();
    String selectedRole = staff['role'] ?? 'staff';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("CHỈNH SỬA THÔNG TIN", style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold, fontSize: 18)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildField(nameCtrl, "Họ tên", Icons.person_outline),
              const SizedBox(height: 12),
              _buildField(emailCtrl, "Email", Icons.email_outlined),
              const SizedBox(height: 12),
              _buildField(phoneCtrl, "Số điện thoại", Icons.phone_android_outlined),
              const SizedBox(height: 12),
              _buildField(passCtrl, "Mật khẩu mới (Để trống nếu không đổi)", Icons.lock_outline, isPass: true),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedRole,
                dropdownColor: Colors.white,
                style: const TextStyle(color: Color(0xFF1E293B), fontSize: 14, fontWeight: FontWeight.bold),
                decoration: _inputDeco("Vai trò", Icons.admin_panel_settings_outlined),
                items: const [
                  DropdownMenuItem(value: 'staff', child: Text("NHÂN VIÊN (STAFF)", style: TextStyle(color: Color(0xFF1E293B)))),
                  DropdownMenuItem(value: 'admin', child: Text("QUẢN TRỊ (ADMIN)", style: TextStyle(color: Color(0xFF1E293B)))),
                  DropdownMenuItem(value: 'seller', child: Text("NGƯỜI BÁN (SELLER)", style: TextStyle(color: Color(0xFF1E293B)))),
                ],
                onChanged: (v) => selectedRole = v!,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text("HỦY", style: TextStyle(color: Colors.grey.shade600))),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty) {
                AppNotificationService.show("Vui lòng điền đủ thông tin", type: AppNotificationType.warning);
                return;
              }
              final data = {
                "username": nameCtrl.text.trim(),
                "email": emailCtrl.text.trim(),
                "phone_number": phoneCtrl.text.trim(),
                "role": selectedRole
              };
              if (passCtrl.text.isNotEmpty) {
                data["password"] = passCtrl.text;
              }
              
              final res = await ApiService.put("/users/${staff['_id']}", data: data);
              if (res != null && res['success'] != false) {
                AppNotificationService.show("Cập nhật thành công", type: AppNotificationType.success);
                if (mounted) Navigator.pop(ctx);
                _fetchStaff();
              } else {
                AppNotificationService.show(res?['message'] ?? "Lỗi cập nhật", type: AppNotificationType.error);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade700, foregroundColor: Colors.white),
            child: const Text("CẬP NHẬT"),
          ),
        ],
      ),
    );
  }

  void _showAddStaffDialog() {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    String selectedRole = 'staff';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("THÊM NHÂN VIÊN MỚI", style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold, fontSize: 18)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildField(nameCtrl, "Họ tên", Icons.person_outline),
              const SizedBox(height: 12),
              _buildField(emailCtrl, "Email", Icons.email_outlined),
              const SizedBox(height: 12),
              _buildField(phoneCtrl, "Số điện thoại", Icons.phone_android_outlined),
              const SizedBox(height: 12),
              _buildField(passCtrl, "Mật khẩu mặc định", Icons.lock_outline, isPass: true),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: selectedRole,
                dropdownColor: Colors.white,
                style: const TextStyle(color: Color(0xFF1E293B), fontSize: 14, fontWeight: FontWeight.bold),
                decoration: _inputDeco("Vai trò", Icons.admin_panel_settings_outlined),
                items: const [
                  DropdownMenuItem(value: 'staff', child: Text("NHÂN VIÊN (STAFF)", style: TextStyle(color: Color(0xFF1E293B)))),
                  DropdownMenuItem(value: 'admin', child: Text("QUẢN TRỊ (ADMIN)", style: TextStyle(color: Color(0xFF1E293B)))),
                  DropdownMenuItem(value: 'seller', child: Text("NGƯỜI BÁN (SELLER)", style: TextStyle(color: Color(0xFF1E293B)))),
                ],
                onChanged: (v) => selectedRole = v!,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text("HỦY", style: TextStyle(color: Colors.grey.shade600))),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.isEmpty || emailCtrl.text.isEmpty || passCtrl.text.isEmpty) {
                AppNotificationService.show("Vui lòng điền đủ thông tin", type: AppNotificationType.warning);
                return;
              }
              final data = {
                "username": nameCtrl.text.trim(),
                "email": emailCtrl.text.trim(),
                "phone_number": phoneCtrl.text.trim(),
                "password": passCtrl.text,
                "role": selectedRole
              };
              final res = await ApiService.post("/users/create-staff", data: data);
              if (res != null && res['success'] != false) {
                AppNotificationService.show("Tạo tài khoản thành công", type: AppNotificationType.success);
                if (mounted) Navigator.pop(ctx);
                _fetchStaff();
              } else {
                AppNotificationService.show(res?['message'] ?? "Lỗi tạo tài khoản", type: AppNotificationType.error);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade700, foregroundColor: Colors.white),
            child: const Text("TẠO TÀI KHOẢN"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: Text("QUẢN LÝ NHÂN SỰ", style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddStaffDialog,
        backgroundColor: Colors.blue.shade700,
        icon: const Icon(Icons.person_add_alt_1, color: Colors.white),
        label: const Text("THÊM NHÂN VIÊN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: Colors.blue.shade700))
          : ListView.builder(
              padding: const EdgeInsets.all(24),
              itemCount: _staffList.length,
              itemBuilder: (context, index) {
                final staff = _staffList[index];
                final role = staff['role']?.toString() ?? 'staff';
                final isAdmin = role == 'admin';
                final bool isActive = staff['isActive'] ?? true;

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
                    border: Border.all(color: isAdmin ? Colors.red.shade50 : Colors.blue.shade50),
                  ),
                  child: ListTile(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => AdminStaffDetailScreen(staffId: staff['_id']),
                        ),
                      );
                    },
                    contentPadding: const EdgeInsets.all(20),
                    leading: CircleAvatar(
                      radius: 28,
                      backgroundColor: (isAdmin ? Colors.red : Colors.blue).shade50,
                      child: Icon(isAdmin ? Icons.shield_outlined : Icons.person_outline, color: isAdmin ? Colors.red : Colors.blue.shade700, size: 30),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            staff['username'] ?? "N/A", 
                            style: TextStyle(
                              fontWeight: FontWeight.bold, 
                              fontSize: 16, 
                              color: isActive ? const Color(0xFF1E293B) : Colors.grey,
                              decoration: isActive ? null : TextDecoration.lineThrough,
                            )
                          ),
                        ),
                        if (!isAdmin)
                          Switch(
                            value: isActive,
                            activeColor: Colors.green,
                            onChanged: (val) => _updateStatus(staff['_id'], val),
                          ),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(staff['email'] ?? "", style: const TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: (isAdmin ? Colors.red : Colors.blue).shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                isAdmin ? "QUẢN TRỊ VIÊN" : "NHÂN VIÊN",
                                style: TextStyle(color: isAdmin ? Colors.red.shade700 : Colors.blue.shade700, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (!isActive)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  "ĐÃ KHÓA",
                                  style: TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    trailing: isAdmin 
                      ? null 
                      : IconButton(
                          icon: const Icon(Icons.edit_note_outlined, color: Colors.blue),
                          onPressed: () => _showEditStaffDialog(staff),
                        ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, {bool isPass = false}) {
    return TextField(
      controller: ctrl,
      obscureText: isPass,
      style: const TextStyle(color: Color(0xFF1E293B), fontSize: 14),
      decoration: _inputDeco(label, icon),
    );
  }

  InputDecoration _inputDeco(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 13),
      prefixIcon: Icon(icon, color: Colors.blue.shade700, size: 20),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.black12)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.black12)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade300, width: 2)),
    );
  }
}
