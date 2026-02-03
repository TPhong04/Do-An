import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../widgets/app_notification.dart';

class AddCategoryScreen extends StatefulWidget {
  const AddCategoryScreen({super.key});

  @override
  State<AddCategoryScreen> createState() => _AddCategoryScreenState();
}

class _AddCategoryScreenState extends State<AddCategoryScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _categoryNameController = TextEditingController();
  bool _isLoading = false;

  Future<void> _addCategory() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final body = jsonEncode({
      "categoryname": _categoryNameController.text.trim(),
    });

    try {
      final res = await http.post(
        Uri.parse("http://localhost:5000/api/categories"),
        headers: {"Content-Type": "application/json"},
        body: body,
      );

      final data = jsonDecode(res.body);

      if (res.statusCode == 201) {
        AppNotificationService.show("Thêm danh mục thành công", type: AppNotificationType.success);
        Navigator.pop(context, true); // ✅ Trả về true
      } else {
        AppNotificationService.show("Lỗi: ${data['message']}", type: AppNotificationType.error);
      }
    } catch (e) {
      AppNotificationService.show("Lỗi kết nối: $e", type: AppNotificationType.error);
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Thêm danh mục"),
        backgroundColor: const Color(0xFFFFC23E),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextFormField(
                    controller: _categoryNameController,
                    decoration: const InputDecoration(
                      labelText: "Tên danh mục",
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        v!.isEmpty ? "Vui lòng nhập tên danh mục" : null,
                  ),
                  const SizedBox(height: 20),
                  _isLoading
                      ? const CircularProgressIndicator()
                      : ElevatedButton.icon(
                          onPressed: _addCategory,
                          icon: const Icon(Icons.save, color: Colors.white),
                          label: const Text(
                            "Thêm danh mục",
                            style: TextStyle(color: Colors.white, fontSize: 16),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFC23E),
                            minimumSize: const Size(double.infinity, 50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
