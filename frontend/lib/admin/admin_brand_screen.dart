import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../services/realtime_service.dart';
import '../widgets/app_notification.dart';

class AdminBrandScreen extends StatefulWidget {
  const AdminBrandScreen({super.key});

  @override
  State<AdminBrandScreen> createState() => _AdminBrandScreenState();
}

class _AdminBrandScreenState extends State<AdminBrandScreen> {
  List brands = [];
  bool isLoading = true;
  
  // URL API (Lấy từ ApiService để tự động fix localhost cho Android)
  final String baseUrl = "${ApiService.baseUrl}/brands"; 

  @override
  void initState() {
    super.initState();
    fetchBrands();
    
    // ⭐ LẮNG NGHE CẬP NHẬT REALTIME
    RealtimeService.brandUpdateStream.listen((_) {
      if (mounted && !isLoading) {
        fetchBrands();
      }
    });
  }

  // Helper để lấy token
  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");
    return {
      "Content-Type": "application/json",
      if (token != null && token.isNotEmpty) "Authorization": "Bearer $token",
    };
  }

  // 1. Lấy danh sách thương hiệu
  Future<void> fetchBrands() async {
    try {
      final headers = await _getHeaders();
      final res = await http.get(Uri.parse(baseUrl), headers: headers);
      if (res.statusCode == 200) {
        setState(() {
          brands = jsonDecode(res.body); 
          isLoading = false;
        });
      }
    } catch (e) {
      print("Lỗi tải thương hiệu: $e");
      setState(() => isLoading = false);
    }
  }

  // 2. Thêm mới / Cập nhật
  Future<void> _saveBrand({String? id, required String name}) async {
    try {
      final headers = await _getHeaders();
      final body = jsonEncode({"brandname": name}); 
      http.Response res;

      if (id == null) {
        // Thêm mới (POST)
        res = await http.post(Uri.parse(baseUrl), headers: headers, body: body);
      } else {
        // Cập nhật (PUT)
        res = await http.put(Uri.parse("$baseUrl/$id"), headers: headers, body: body);
      }

      if (res.statusCode == 200 || res.statusCode == 201) {
        fetchBrands(); // Tải lại danh sách
        if (mounted) {
          Navigator.pop(context);
          AppNotificationService.show("Thành công!", type: AppNotificationType.success);
        }
      } else {
        final errorMsg = jsonDecode(res.body)['message'] ?? "Có lỗi xảy ra";
        if (mounted) {
          AppNotificationService.show("Lỗi: $errorMsg", type: AppNotificationType.error);
        }
      }
    } catch (e) {
      print("Lỗi lưu: $e");
    }
  }

  // 3. Xóa thương hiệu
  Future<void> _deleteBrand(String id) async {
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
        content: const Text("Bạn có chắc muốn xóa thương hiệu này?", style: TextStyle(color: Color(0xFF64748B))),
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
    );

    if (confirm == true) {
      try {
        final headers = await _getHeaders();
        await http.delete(Uri.parse("$baseUrl/$id"), headers: headers);
        fetchBrands(); // Tải lại danh sách sau khi xóa
        if (mounted) {
          AppNotificationService.show("Đã xóa thành công", type: AppNotificationType.success);
        }
      } catch (e) {
        print("Lỗi xóa: $e");
      }
    }
  }

  // 4. Hiển thị Hộp thoại Nhập liệu
  void _showDialog({Map<String, dynamic>? brand}) {
    final controller = TextEditingController(text: brand?['brandname'] ?? "");
    bool isEdit = brand != null;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(isEdit ? "SỬA THƯƠNG HIỆU" : "THÊM THƯƠNG HIỆU", 
          style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Color(0xFF1E293B)),
          decoration: InputDecoration(
            labelText: "Tên thương hiệu",
            labelStyle: const TextStyle(color: Color(0xFF64748B)),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.black12)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.black12)),
            focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.blue.shade300, width: 2), borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: Text("Hủy", style: TextStyle(color: Colors.grey.shade600))
          ),
          ElevatedButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                _saveBrand(id: brand?['_id'], name: controller.text.trim());
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue.shade700, foregroundColor: Colors.white),
            child: Text(isEdit ? "Cập nhật" : "Thêm mới", style: const TextStyle(fontWeight: FontWeight.bold)),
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
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "QUẢN LÝ THƯƠNG HIỆU", 
          style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold, letterSpacing: 1.2)
        ),
        centerTitle: true,
      ),
      
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blue.shade700,
        child: const Icon(Icons.add, color: Colors.white),
        onPressed: () => _showDialog(),
      ),
      
      body: isLoading 
        ? Center(child: CircularProgressIndicator(color: Colors.blue.shade700))
        : ListView.builder(
            padding: const EdgeInsets.all(24),
            itemCount: brands.length,
            itemBuilder: (context, index) {
              final item = brands[index];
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
                    child: Icon(Icons.branding_watermark, color: Colors.blue.shade700, size: 20),
                  ),
                  title: Text(
                    item['brandname'] ?? "Chưa đặt tên",
                    style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(Icons.edit_outlined, color: Colors.blue.shade600),
                        onPressed: () => _showDialog(brand: item),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
                        onPressed: () => _deleteBrand(item['_id']),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
    );
  }
}
