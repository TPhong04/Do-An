import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/api_service.dart';
import '../widgets/app_notification.dart';

class AddProductWidget extends StatefulWidget {
  const AddProductWidget({super.key});

  @override
  State<AddProductWidget> createState() => _AddProductWidgetState();
}

class _AddProductWidgetState extends State<AddProductWidget> {
  final _formKey = GlobalKey<FormState>();
  final _productnameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _basePriceController = TextEditingController();
  final _imageController = TextEditingController();
  final _specKeyController = TextEditingController();
  final _specValueController = TextEditingController();

  Map<String, String> specifications = {};
  bool _isLoading = false;

  List categories = [];
  List brands = [];
  List genders = [];
  String? selectedCategory;
  String? selectedBrand;
  String? selectedGender;

  @override
  void initState() {
    super.initState();
    fetchCategories();
    fetchBrands();
    fetchGenders();
  }

  // ✅ SỬA: Xử lý cấu trúc response đúng cách
  Future<void> fetchCategories() async {
    try {
      final res = await http.get(Uri.parse("${ApiService.baseUrl}/categories"));
      
      debugPrint("📦 Categories response status: ${res.statusCode}");
      debugPrint("📦 Categories response body: ${res.body}");
      
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        
        setState(() {
          // Xử lý cả trường hợp trả về List hoặc Map với key "data"
          if (body is List) {
            categories = body;
          } else if (body is Map) {
            categories = body["data"] ?? body["categories"] ?? [];
          }
        });
        
        debugPrint("✅ Loaded ${categories.length} categories");
      }
    } catch (e) {
      debugPrint("❌ Lỗi tải danh mục: $e");
    }
  }

  // ✅ SỬA: Xử lý cấu trúc response đúng cách
  Future<void> fetchBrands() async {
    try {
      final res = await http.get(Uri.parse("http://localhost:5000/api/brands"));
      
      debugPrint("📦 Brands response status: ${res.statusCode}");
      debugPrint("📦 Brands response body: ${res.body}");
      
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        
        setState(() {
          // Xử lý cả trường hợp trả về List hoặc Map với key "data"
          if (body is List) {
            brands = body;
          } else if (body is Map) {
            brands = body["data"] ?? body["brands"] ?? [];
          }
        });
        
        debugPrint("✅ Loaded ${brands.length} brands");
      }
    } catch (e) {
      debugPrint("❌ Lỗi tải thương hiệu: $e");
    }
  }

  Future<void> fetchGenders() async {
    try {
      final res = await http.get(Uri.parse("http://localhost:5000/api/genders"));
      
      debugPrint("📦 Genders response status: ${res.statusCode}");
      debugPrint("📦 Genders response body: ${res.body}");
      
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        
        setState(() {
          if (body is List) {
            genders = body;
          } else if (body is Map) {
            genders = body["data"] ?? body["genders"] ?? [];
          }
        });
        
        debugPrint("✅ Loaded ${genders.length} genders");
      }
    } catch (e) {
      debugPrint("❌ Lỗi tải giới tính: $e");
    }
  }

  Future<void> _addProduct() async {
    if (!_formKey.currentState!.validate()) return;
    if (selectedCategory == null || selectedBrand == null || selectedGender == null) {
      AppNotificationService.show("Vui lòng chọn danh mục, thương hiệu và giới tính", type: AppNotificationType.warning);
      return;
    }

    // ✅ SỬA: Validate giá trước khi gửi
    final basePrice = double.tryParse(_basePriceController.text.trim());
    if (basePrice == null || basePrice <= 0) {
      AppNotificationService.show("Vui lòng nhập giá hợp lệ (số > 0)", type: AppNotificationType.warning);
      return;
    }

    setState(() => _isLoading = true);

    final productData = {
      "productname": _productnameController.text.trim(),
      "description": _descriptionController.text.trim(),
      "category": selectedCategory,
      "brand": selectedBrand,
      "gender": selectedGender,
      "basePrice": basePrice, // ✅ Đã validate
      "images": _imageController.text.isNotEmpty
          ? _imageController.text.split(",").map((e) => e.trim()).toList()
          : [],
      "specifications": specifications, // ✅ Đã là Map<String, String>
    };

    debugPrint("📤 Sending product data:");
    debugPrint(jsonEncode(productData));

    try {
      final res = await http.post(
        Uri.parse("${ApiService.baseUrl}/products"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(productData),
      );

      debugPrint("📥 Response status: ${res.statusCode}");
      debugPrint("📥 Response body: ${res.body}");

      final responseData = jsonDecode(res.body);

      if (res.statusCode == 201) {
        AppNotificationService.show('Thêm sản phẩm thành công', type: AppNotificationType.success);
        Navigator.pop(context, true);
      } else {
        AppNotificationService.show("Lỗi: ${responseData['message']}", type: AppNotificationType.error);
      }
    } catch (e) {
      debugPrint("❌ Lỗi kết nối: $e");
      AppNotificationService.show("Lỗi kết nối: $e", type: AppNotificationType.error);
    }

    setState(() => _isLoading = false);
  }

  void _addSpecification() {
    final key = _specKeyController.text.trim();
    final value = _specValueController.text.trim();
    
    if (key.isEmpty || value.isEmpty) {
      AppNotificationService.show("Vui lòng nhập đầy đủ tên và giá trị", type: AppNotificationType.warning);
      return;
    }
    
    setState(() {
      specifications[key] = value;
      _specKeyController.clear();
      _specValueController.clear();
    });
    
    debugPrint("✅ Added spec: $key = $value");
    debugPrint("📋 Current specs: $specifications");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Thêm sản phẩm"),
        backgroundColor: const Color(0xFFFFC23E),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    TextFormField(
                      controller: _productnameController,
                      decoration: const InputDecoration(
                        labelText: "Tên sản phẩm *",
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) => v!.isEmpty ? "Nhập tên sản phẩm" : null,
                    ),
                    const SizedBox(height: 16),
                    
                    TextFormField(
                      controller: _descriptionController,
                      decoration: const InputDecoration(
                        labelText: "Mô tả *",
                        border: OutlineInputBorder(),
                      ),
                      maxLines: 3,
                      validator: (v) => v!.isEmpty ? "Nhập mô tả" : null,
                    ),
                    const SizedBox(height: 16),

                    // ✅ Dropdown chọn danh mục
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: "Danh mục *",
                        border: OutlineInputBorder(),
                      ),
                      value: selectedCategory,
                      items: categories.isEmpty
                          ? []
                          : categories
                              .map<DropdownMenuItem<String>>((cat) => DropdownMenuItem(
                                    value: cat["_id"],
                                    child: Text(cat["categoryname"] ?? "N/A"),
                                  ))
                              .toList(),
                      onChanged: (value) => setState(() => selectedCategory = value),
                      validator: (v) => v == null ? "Chọn danh mục" : null,
                    ),
                    const SizedBox(height: 16),

                    // ✅ Dropdown chọn thương hiệu
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: "Thương hiệu *",
                        border: OutlineInputBorder(),
                      ),
                      value: selectedBrand,
                      items: brands.isEmpty
                          ? []
                          : brands
                              .map<DropdownMenuItem<String>>((b) => DropdownMenuItem(
                                    value: b["_id"],
                                    child: Text(b["brandname"] ?? "N/A"),
                                  ))
                              .toList(),
                      onChanged: (value) => setState(() => selectedBrand = value),
                      validator: (v) => v == null ? "Chọn thương hiệu" : null,
                    ),
                    const SizedBox(height: 16),

                    // ✅ Dropdown chọn giới tính
                    DropdownButtonFormField<String>(
                      decoration: const InputDecoration(
                        labelText: "Giới tính *",
                        border: OutlineInputBorder(),
                      ),
                      value: selectedGender,
                      items: genders.isEmpty
                          ? []
                          : genders
                              .map<DropdownMenuItem<String>>((g) => DropdownMenuItem(
                                    value: g["_id"],
                                    child: Text(g["name"] ?? "N/A"),
                                  ))
                              .toList(),
                      onChanged: (value) => setState(() => selectedGender = value),
                      validator: (v) => v == null ? "Chọn giới tính" : null,
                    ),
                    const SizedBox(height: 16),

                    // ✅ SỬA: Thêm validator cho giá
                    TextFormField(
                      controller: _basePriceController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: "Giá cơ bản (VNĐ) *",
                        border: OutlineInputBorder(),
                        hintText: "Ví dụ: 1500000",
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return "Nhập giá sản phẩm";
                        final price = double.tryParse(v);
                        if (price == null || price <= 0) return "Giá phải là số dương";
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    TextFormField(
                      controller: _imageController,
                      decoration: const InputDecoration(
                        labelText: "Link ảnh (cách nhau bằng dấu ,)",
                        border: OutlineInputBorder(),
                        hintText: "https://example.com/image1.jpg, https://...",
                      ),
                    ),
                    const SizedBox(height: 24),

                    // ✅ Thông số kỹ thuật
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Thông số kỹ thuật",
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 12),
                          
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _specKeyController,
                                  decoration: const InputDecoration(
                                    hintText: "Tên thuộc tính",
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextField(
                                  controller: _specValueController,
                                  decoration: const InputDecoration(
                                    hintText: "Giá trị",
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add_circle, color: Colors.green, size: 32),
                                onPressed: _addSpecification,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // ✅ Hiển thị danh sách specs đã thêm
                          if (specifications.isNotEmpty) ...[
                            const Divider(),
                            const Text(
                              "Đã thêm:",
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 8),
                            ...specifications.entries.map((e) => Card(
                                  child: ListTile(
                                    title: Text(
                                      "${e.key}: ${e.value}",
                                      style: const TextStyle(fontSize: 14),
                                    ),
                                    trailing: IconButton(
                                      icon: const Icon(Icons.delete, color: Colors.red),
                                      onPressed: () {
                                        setState(() {
                                          specifications.remove(e.key);
                                        });
                                      },
                                    ),
                                  ),
                                )),
                          ] else
                            const Text(
                              "Chưa có thông số kỹ thuật nào",
                              style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
                            ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 30),
                    
                    _isLoading
                        ? const CircularProgressIndicator()
                        : ElevatedButton.icon(
                            onPressed: _addProduct,
                            icon: const Icon(Icons.save, color: Colors.white),
                            label: const Text(
                              "Thêm sản phẩm",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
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
      ),
    );
  }
  
  @override
  void dispose() {
    _productnameController.dispose();
    _descriptionController.dispose();
    _basePriceController.dispose();
    _imageController.dispose();
    _specKeyController.dispose();
    _specValueController.dispose();
    super.dispose();
  }
}
