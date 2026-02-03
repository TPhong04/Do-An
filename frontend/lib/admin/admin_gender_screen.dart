import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../widgets/app_notification.dart';

class AdminGenderScreen extends StatefulWidget {
  const AdminGenderScreen({super.key});

  @override
  State<AdminGenderScreen> createState() => _AdminGenderScreenState();
}

class _AdminGenderScreenState extends State<AdminGenderScreen> {
  List genders = [];
  bool isLoading = true;
  
  final String apiUrl = "${ApiService.baseUrl}/genders";

  Future<Map<String, String>> _getHeaders({bool json = true}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    final headers = <String, String>{};
    if (json) headers["Content-Type"] = "application/json";
    if (token != null && token.isNotEmpty) {
      headers["Authorization"] = "Bearer $token";
    }
    return headers;
  }

  @override
  void initState() {
    super.initState();
    _fetchGenders();
  }

  // Hàm chuyển đổi Tiếng Việt có dấu -> Slug không dấu (để Backend không lỗi)
  String _generateSlug(String str) {
    const vietnamese = 'aAeEoOuUiIdDyY';
    final vietnameseRegex = <RegExp>[
      RegExp(r'(à|á|ạ|ả|ã|â|ầ|ấ|ậ|ẩ|ẫ|ă|ằ|ắ|ặ|ẳ|ẵ)'),
      RegExp(r'(À|Á|Ạ|Ả|Ã|Â|Ầ|Ấ|Ậ|Ẩ|Ẫ|Ă|Ằ|Ắ|Ặ|Ẳ|Ẵ)'),
      RegExp(r'(è|é|ẹ|ẻ|ẽ|ê|ề|ế|ệ|ể|ễ)'),
      RegExp(r'(È|É|Ẹ|Ẻ|Ẽ|Ê|Ề|Ế|Ệ|Ể|Ễ)'),
      RegExp(r'(ò|ó|ọ|ỏ|õ|ô|ồ|ố|ộ|ổ|ỗ|ơ|ờ|ớ|ợ|ở|ỡ)'),
      RegExp(r'(Ò|Ó|Ọ|Ỏ|Õ|Ô|Ồ|Ố|Ộ|Ổ|Ỗ|Ơ|Ờ|Ớ|Ợ|Ở|Ỡ)'),
      RegExp(r'(ù|ú|ụ|ủ|ũ|ư|ừ|ứ|ự|ử|ữ)'),
      RegExp(r'(Ù|Ú|Ụ|Ủ|Ũ|Ư|Ừ|Ứ|Ự|Ử|Ữ)'),
      RegExp(r'(ì|í|ị|ỉ|ĩ)'),
      RegExp(r'(Ì|Í|Ị|Ỉ|Ĩ)'),
      RegExp(r'(đ)'),
      RegExp(r'(Đ)'),
      RegExp(r'(ỳ|ý|ỵ|ỷ|ỹ)'),
      RegExp(r'(Ỳ|Ý|Ỵ|Ỷ|Ỹ)')
    ];

    for (var i = 0; i < vietnameseRegex.length; i++) {
      str = str.replaceAll(vietnameseRegex[i], vietnamese[i]);
    }
    return str.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '-').replaceAll(RegExp(r'-+'), '-');
  }

  // --- 1. LẤY DANH SÁCH ---
  Future<void> _fetchGenders() async {
    try {
      final headers = await _getHeaders(json: false);
      final res = await http.get(Uri.parse(apiUrl), headers: headers);
      if (!mounted) return;

      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        setState(() {
          if (body['data'] != null) {
            genders = body['data'];
          } else if (body is List) {
            genders = body;
          }
          isLoading = false;
        });
      } else {
        setState(() => isLoading = false);
      }
    } catch (e) {
      print("Lỗi: $e");
      if (mounted) setState(() => isLoading = false);
    }
  }

  // --- 2. DIALOG THÊM / SỬA ---
  Future<void> _showAddEditDialog({Map<String, dynamic>? item}) async {
    final nameCtrl = TextEditingController(text: item != null ? item['name'] : "");
    final nameEnCtrl = TextEditingController(text: item != null ? item['nameEn'] : "");
    final slugCtrl = TextEditingController(text: item != null ? item['slug'] : "");

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(item == null ? "THÊM GIỚI TÍNH" : "SỬA GIỚI TÍNH", 
          style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Tên tiếng Việt
            TextField(
              controller: nameCtrl,
              style: const TextStyle(color: Color(0xFF1E293B)),
              decoration: _inputDecor("Tên (VD: Nam)"),
              onChanged: (val) {
                // Tự động tạo slug khi nhập tên
                if (item == null) { // Chỉ auto khi thêm mới
                  slugCtrl.text = _generateSlug(val);
                }
              },
            ),
            const SizedBox(height: 16),
            
            // Tên tiếng Anh
            TextField(
              controller: nameEnCtrl,
              style: const TextStyle(color: Color(0xFF1E293B)),
              decoration: _inputDecor("Tên tiếng Anh (VD: Male)"),
            ),
            const SizedBox(height: 16),

            // Slug (Đường dẫn tĩnh) - Quan trọng cho Backend
            TextField(
              controller: slugCtrl,
              style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.w500),
              decoration: _inputDecor("Slug (Tự động tạo)"),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: Text("Hủy", style: TextStyle(color: Colors.grey.shade600))
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade700, 
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () {
              if (nameCtrl.text.isEmpty || slugCtrl.text.isEmpty) return;
              Navigator.pop(context);
              
              if (item == null) {
                _createGender(nameCtrl.text, nameEnCtrl.text, slugCtrl.text);
              } else {
                _updateGender(item['_id'], nameCtrl.text, nameEnCtrl.text, slugCtrl.text);
              }
            },
            child: const Text("Lưu", style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _createGender(String name, String nameEn, String slug) async {
    try {
      final headers = await _getHeaders();
      final res = await http.post(
        Uri.parse(apiUrl),
        headers: headers,
        // Gửi đủ name, nameEn, slug theo yêu cầu Backend
        body: jsonEncode({
          "name": name, 
          "nameEn": nameEn, 
          "slug": slug,
          "isActive": true,
          "displayOrder": genders.length + 1
        }),
      );
      if (res.statusCode == 200 || res.statusCode == 201) {
        _showSnack("Thêm thành công!", Colors.green);
        _fetchGenders();
      } else {
        _showSnack("Lỗi: ${res.body}", Colors.red);
      }
    } catch (e) {
      _showSnack("Lỗi kết nối", Colors.red);
    }
  }

  Future<void> _updateGender(String id, String name, String nameEn, String slug) async {
    try {
      final headers = await _getHeaders();
      final res = await http.put(
        Uri.parse("$apiUrl/$id"),
        headers: headers,
        body: jsonEncode({"name": name, "nameEn": nameEn, "slug": slug}),
      );
      if (res.statusCode == 200) {
        _showSnack("Cập nhật thành công!", Colors.green);
        _fetchGenders();
      } else {
        _showSnack("Lỗi cập nhật", Colors.red);
      }
    } catch (e) {
      _showSnack("Lỗi kết nối", Colors.red);
    }
  }

  // --- 3. XÓA ---
  Future<void> _deleteGender(String id) async {
    bool confirm = await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700, size: 28),
            const SizedBox(width: 12),
            const Text("Xác nhận xóa", style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text("Bạn có chắc muốn xóa giới tính này?", style: TextStyle(color: Color(0xFF64748B))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false), 
            child: Text("Hủy", style: TextStyle(color: Colors.grey.shade600))
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true), 
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600),
            child: const Text("Xóa", style: TextStyle(color: Colors.white))
          ),
        ],
      ),
    ) ?? false;

    if (!confirm) return;

    try {
      final headers = await _getHeaders(json: false);
      final res = await http.delete(Uri.parse("$apiUrl/$id"), headers: headers);
      if (res.statusCode == 200) {
        _showSnack("Đã xóa!", Colors.green);
        _fetchGenders();
      } else {
        _showSnack("Lỗi xóa", Colors.red);
      }
    } catch (e) {
      _showSnack("Lỗi kết nối", Colors.red);
    }
  }

  // --- WIDGET HELPER ---
  InputDecoration _inputDecor(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xFF64748B)),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.black12)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.black12)),
      focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.blue.shade300, width: 2), borderRadius: BorderRadius.circular(10)),
    );
  }

  void _showSnack(String msg, Color color) {
    if (!mounted) return;
    AppNotificationService.show(msg, type: color == Colors.green ? AppNotificationType.success : AppNotificationType.error);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "QUẢN LÝ GIỚI TÍNH", 
          style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold, letterSpacing: 1.2)
        ),
        centerTitle: true,
      ),
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: Colors.blue.shade700))
          : genders.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("Chưa có danh mục giới tính", style: TextStyle(color: Color(0xFF64748B))),
                      const SizedBox(height: 16),
                      // Nút khởi tạo nhanh dữ liệu mẫu (Gọi API initializeDefaultGenders)
                      ElevatedButton(
                         onPressed: () async {
                           final headers = await _getHeaders();
                           http.post(Uri.parse("$apiUrl/initialize"), headers: headers).then((_) => _fetchGenders());
                         },
                         style: ElevatedButton.styleFrom(
                           backgroundColor: Colors.blue.shade50,
                           foregroundColor: Colors.blue.shade700,
                           elevation: 0,
                         ),
                         child: const Text("Tạo dữ liệu mẫu (Nam, Nữ, Unisex)"),
                      )
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: genders.length,
                  itemBuilder: (context, index) {
                    final item = genders[index];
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
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(color: Colors.blue.shade50, shape: BoxShape.circle),
                          child: Icon(Icons.wc, color: Colors.blue.shade700, size: 20),
                        ),
                        title: Text(item['name'] ?? "No Name", style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 16)),
                        subtitle: Text("${item['nameEn']} | Slug: ${item['slug']}", style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(icon: Icon(Icons.edit_outlined, color: Colors.blue.shade600), onPressed: () => _showAddEditDialog(item: item)),
                            IconButton(icon: Icon(Icons.delete_outline, color: Colors.red.shade400), onPressed: () {
                              _deleteGender(item['_id']);
                            }),
                          ],
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blue.shade700,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => _showAddEditDialog(),
      ),
    );
  }
}
