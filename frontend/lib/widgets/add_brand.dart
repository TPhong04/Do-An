import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../widgets/app_notification.dart';

class AddBrandScreen extends StatefulWidget {
  const AddBrandScreen({super.key});

  @override
  State<AddBrandScreen> createState() => _AddBrandScreenState();
}

class _AddBrandScreenState extends State<AddBrandScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _brandNameController = TextEditingController();
  bool _isLoading = false;

  Future<void> _addBrand() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final body = jsonEncode({
      "brandname": _brandNameController.text.trim(),
    });

    try {
      final res = await http.post(
        Uri.parse("http://localhost:5000/api/brands"),
        headers: {"Content-Type": "application/json"},
        body: body,
      );

      final data = jsonDecode(res.body);

      if (res.statusCode == 201) {
        AppNotificationService.show("Thêm thương hiệu thành công", type: AppNotificationType.success);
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
        title: const Text("Thêm thương hiệu"),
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
                    controller: _brandNameController,
                    decoration: const InputDecoration(
                      labelText: "Tên thương hiệu",
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        v!.isEmpty ? "Vui lòng nhập tên thương hiệu" : null,
                  ),
                  const SizedBox(height: 20),
                  _isLoading
                      ? const CircularProgressIndicator()
                      : ElevatedButton.icon(
                          onPressed: _addBrand,
                          icon: const Icon(Icons.save, color: Colors.white),
                          label: const Text(
                            "Thêm thương hiệu",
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
