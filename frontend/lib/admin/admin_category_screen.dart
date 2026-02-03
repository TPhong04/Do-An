// ignore_for_file: unused_element_parameter, unused_import

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/api_service.dart';
import '../services/realtime_service.dart';
import '../widgets/app_notification.dart';

class AdminCategoryScreen extends StatefulWidget {
  const AdminCategoryScreen({super.key});

  @override
  State<AdminCategoryScreen> createState() => _AdminCategoryScreenState();
}

class _AdminCategoryScreenState extends State<AdminCategoryScreen> {
  List categories = [];
  bool isLoading = true;
  
  // URL API (Đổi localhost -> 10.0.2.2 nếu chạy Android Emulator)
  final String baseUrl = "${ApiService.baseUrl}/categories"; 

  @override
  void initState() {
    super.initState();
    fetchCategories();
    
    // ⭐ LẮNG NGHE CẬP NHẬT REALTIME
    RealtimeService.categoryUpdateStream.listen((_) {
      if (mounted && !isLoading) {
        fetchCategories();
      }
    });
  }

  // 1. Lấy danh sách danh mục
  Future<void> fetchCategories() async {
    try {
      final data = await ApiService.get('/categories');
      if (mounted) {
        setState(() {
          categories = (data is List) ? data : [];
          isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Lỗi tải danh mục: $e");
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _addCategory(String name) async {
    try {
      final res = await ApiService.post('/categories', data: {'categoryname': name});
      if (res is Map && res['category'] != null) {
        AppNotificationService.show("Thêm danh mục thành công", type: AppNotificationType.success);
        await fetchCategories();
      } else {
        final msg = (res is Map && res['message'] != null) ? res['message'].toString() : "Không thể thêm danh mục";
        AppNotificationService.show("Lỗi: $msg", type: AppNotificationType.error);
      }
    } catch (e) {
      AppNotificationService.show("Lỗi kết nối: $e", type: AppNotificationType.error);
    }
  }

  Future<void> _updateCategory(String id, String name) async {
    try {
      final res = await ApiService.put('/categories/$id', data: {'categoryname': name});
      if (res is Map && res['category'] != null) {
        AppNotificationService.show("Cập nhật danh mục thành công", type: AppNotificationType.success);
        await fetchCategories();
      } else {
        final msg = (res is Map && res['message'] != null) ? res['message'].toString() : "Không thể cập nhật danh mục";
        AppNotificationService.show("Lỗi: $msg", type: AppNotificationType.error);
      }
    } catch (e) {
      AppNotificationService.show("Lỗi kết nối: $e", type: AppNotificationType.error);
    }
  }

  Future<void> _deleteCategory(String id) async {
    final confirm = await showDialog<bool>(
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
        content: const Text("Bạn có chắc muốn xóa danh mục này?", style: TextStyle(color: Color(0xFF64748B))),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false), 
            child: Text("Hủy", style: TextStyle(color: Colors.grey.shade600))
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true), 
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600),
            child: const Text("Xóa", style: TextStyle(color: Colors.white))
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final res = await ApiService.delete('/categories/$id');
        if (res is Map && (res['success'] == true || res['message'] != null)) {
          AppNotificationService.show("Xóa danh mục thành công", type: AppNotificationType.success);
          await fetchCategories();
        } else {
          AppNotificationService.show("Không thể xóa danh mục", type: AppNotificationType.error);
        }
      } catch (e) {
        AppNotificationService.show("Lỗi kết nối: $e", type: AppNotificationType.error);
      }
    }
  }

  Future<void> _showDialog({Map? category}) async {
    final controller = TextEditingController(text: category?['categoryname']?.toString() ?? "");
    final isEdit = category != null;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(isEdit ? "SỬA DANH MỤC" : "THÊM DANH MỤC", 
          style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Color(0xFF1E293B)),
          decoration: InputDecoration(
            labelText: "Tên danh mục",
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
            onPressed: () => Navigator.of(ctx).pop(), 
            child: Text("Hủy", style: TextStyle(color: Colors.grey.shade600))
          ),
          ElevatedButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isEmpty) {
                AppNotificationService.show("Vui lòng nhập tên danh mục", type: AppNotificationType.warning);
                return;
              }
              if (isEdit) {
                final id = category!['_id']?.toString() ?? "";
                if (id.isEmpty) {
                  AppNotificationService.show("Thiếu ID danh mục", type: AppNotificationType.error);
                } else {
                  _updateCategory(id, name);
                }
              } else {
                _addCategory(name);
              }
              Navigator.of(ctx).pop();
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
          "QUẢN LÝ DANH MỤC", 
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
            itemCount: categories.length,
            itemBuilder: (context, index) {
              final item = categories[index];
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
                    child: Icon(Icons.category_outlined, color: Colors.blue.shade700, size: 20),
                  ),
                  title: Text(
                    item['categoryname'] ?? "Chưa đặt tên",
                    style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(Icons.edit_outlined, color: Colors.blue.shade600),
                        onPressed: () => _showDialog(category: item),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
                        onPressed: () => _deleteCategory(item['_id']?.toString() ?? ""),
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
