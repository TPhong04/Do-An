import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http_parser/http_parser.dart' as http_parser;
import 'package:http/http.dart' as http;
import '../services/api_service.dart';
import '../widgets/app_notification.dart';

class AdminEditProduct extends StatefulWidget {
  final Map<String, dynamic>? product;

  const AdminEditProduct({super.key, this.product});

  @override
  State<AdminEditProduct> createState() => _AdminEditProductState();
}

class _AdminEditProductState extends State<AdminEditProduct> {
  final _formKey = GlobalKey<FormState>();
  
  final _nameCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _descCtrl = TextEditingController();

  // --- THAY ĐỔI: Lưu danh sách ảnh đã chọn ---
  List<XFile> selectedImages = []; // Lưu file ảnh từ máy
  List<String> existingImageUrls = []; // Lưu link ảnh cũ (khi edit)

  List<dynamic> categories = [];
  List<dynamic> brands = [];
  List<dynamic> genders = []; 
  
  String? selectedCategoryId;
  String? selectedBrandId;
  String? selectedGenderId;

  // --- THÊM: Quản lý danh sách phiên bản (Variants) ---
  List<Map<String, dynamic>> variantItems = [];
  List<dynamic> allColors = []; 

  List<Map<String, TextEditingController>> specControllers = [];

  final ImagePicker _picker = ImagePicker();

  List<dynamic> _parseList(dynamic body) {
    if (body is List) return body;
    if (body is Map && body['data'] is List) return body['data'];
    return [];
  }

  @override
  void initState() {
  super.initState();
  
  // Tải metadata (category, brand, gender, color)
  _fetchMetadata();

  // Đổ dữ liệu sản phẩm cũ ra UI ngay lập tức
  if (widget.product != null) {
    _fillData();
  }
}

  Future<void> _fetchMetadata() async {
    try {
      final results = await Future.wait([
        ApiService.get('/categories'),
        ApiService.get('/brands'),
        ApiService.get('/genders'),
        ApiService.get('/colors'),
      ]);

      if (!mounted) return;

      setState(() {
        categories = _parseList(results[0]);
        brands = _parseList(results[1]);
        genders = _parseList(results[2]);
        allColors = _parseList(results[3]);
        
        if (widget.product != null) _fillData();
      });
    } catch (e) {
      print("Lỗi tải data: $e");
    }
  }

  void _fillData() {
    final p = widget.product!;
    _nameCtrl.text = p['productname'] ?? "";
    _priceCtrl.text = p['basePrice'].toString();
    _descCtrl.text = p['description'] ?? "";
    
    String? getId(dynamic item) => (item is Map) ? item['_id'] : item;

    selectedCategoryId = getId(p['category']);
    selectedBrandId = getId(p['brand']);
    selectedGenderId = getId(p['gender']);

    // Đổ dữ liệu variants nếu có
    if (p['variants'] != null) {
      variantItems = List<Map<String, dynamic>>.from((p['variants'] as List).map((v) {
        return {
          'id': v['_id'],
          'colorId': getId(v['color']),
          'stock': v['stock'].toString(),
          'sku': v['sku'] ?? "",
          'price': v['price'].toString(),
          'hasSerial': v['hasSerial'] ?? false,
        };
      }));
    }

    // Lưu ảnh cũ vào existingImageUrls
    if (p['images'] != null && (p['images'] as List).isNotEmpty) {
      existingImageUrls = List<String>.from(
        (p['images'] as List).map((img) {
          img = img.toString();
          return img.startsWith("http")
                  ? img
                  : "${ApiService.imageUrl}$img";
            })
          );
      }

    if (p['specifications'] != null) {
      Map<String, dynamic> specs = p['specifications'];
      specs.forEach((key, value) {
        specControllers.add({
          "key": TextEditingController(text: key),
          "value": TextEditingController(text: value.toString()),
        });
      });
    }
  }

  // --- HÀM THÊM PHIÊN BẢN MỚI ---
  void _addVariant() {
    setState(() {
      variantItems.add({
        'colorId': null,
        'stock': '0',
        'sku': '',
        'price': _priceCtrl.text, // Mặc định lấy giá gốc
        'hasSerial': false,
      });
    });
  }

  Future<void> _removeVariant(int index) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700, size: 28),
            const SizedBox(width: 12),
            const Text("Xác nhận xóa màu", style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text("Bạn có chắc muốn xóa phiên bản màu này? Dữ liệu tồn kho và SKU của màu này sẽ bị mất."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text("Hủy", style: TextStyle(color: Colors.grey.shade600))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Xóa"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        variantItems.removeAt(index);
      });
    }
  }

  // --- HÀM CHỌN ẢNH TỪ MÁY ---
  Future<void> _pickImages() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage();
      if (images.isNotEmpty) {
        setState(() {
          selectedImages.addAll(images);
        });
      }
    } catch (e) {
      AppNotificationService.show("Lỗi chọn ảnh: $e", type: AppNotificationType.error);
    }
  }

  // --- XÓA ẢNH MỚI ---
  void _removeNewImage(int index) {
    setState(() {
      selectedImages.removeAt(index);
    });
  }

  // --- XÓA ẢNH CŨ (Cần xác nhận) ---
  Future<void> _removeExistingImage(int index) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.help_outline_rounded, color: Colors.blue.shade700, size: 28),
            const SizedBox(width: 12),
            const Text("Gỡ bỏ ảnh?", style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text("Bạn có chắc muốn gỡ bỏ ảnh này khỏi sản phẩm? Ảnh sẽ chính thức bị xóa khi bạn nhấn 'LƯU THAY ĐỔI'."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text("Hủy", style: TextStyle(color: Colors.grey.shade600))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Gỡ bỏ"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        existingImageUrls.removeAt(index);
      });
    }
  }

  void _addSpecRow() {
    setState(() {
      specControllers.add({
        "key": TextEditingController(),
        "value": TextEditingController(),
      });
    });
  }

  Future<void> _removeSpecRow(int index) async {
    bool? confirm = await showDialog<bool>(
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
        content: const Text("Bạn có chắc muốn xóa dòng thông số kỹ thuật này?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text("Hủy", style: TextStyle(color: Colors.grey.shade600))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Xóa"),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        specControllers.removeAt(index);
      });
    }
  }

  // --- HÀM SUBMIT VỚI UPLOAD ẢNH ---
  Future<void> _submit() async {
  if (!_formKey.currentState!.validate()) return;
  
  if (selectedCategoryId == null || selectedBrandId == null || selectedGenderId == null) {
    AppNotificationService.show("Vui lòng chọn Danh mục, Thương hiệu và Giới tính", type: AppNotificationType.warning);
    return;
  }

  final prefs = await SharedPreferences.getInstance();
  final String? token = prefs.getString("token");
  

  // Chuẩn bị specifications
  Map<String, String> specsMap = {};
  for (var item in specControllers) {
    if (item['key']!.text.isNotEmpty && item['value']!.text.isNotEmpty) {
      specsMap[item['key']!.text] = item['value']!.text;
    }
  }

  final baseUrl = ApiService.baseUrl;
  var uri = Uri.parse(widget.product == null 
    ? "$baseUrl/products" 
    : "$baseUrl/products/${widget.product!['_id']}");
  
  var request = http.MultipartRequest(
    widget.product == null ? 'POST' : 'PUT', 
    uri
  );

  print("\n=== FLUTTER DEBUG - BẮT ĐẦU ===");
  print("Request URI: $uri");
  print("Request Method: ${request.method}");
  print("Số ảnh được chọn: ${selectedImages.length}");

  if (token != null && token.isNotEmpty) {
    request.headers['Authorization'] = 'Bearer $token';
  }
  request.headers['Content-Type'] = 'multipart/form-data';
  
  request.fields['productname'] = _nameCtrl.text.trim();
  request.fields['basePrice'] = _priceCtrl.text.trim();
  request.fields['description'] = _descCtrl.text.trim();
  request.fields['category'] = selectedCategoryId ?? "";
  request.fields['brand'] = selectedBrandId ?? "";
  request.fields['gender'] = selectedGenderId ?? "";
  request.fields['isActive'] = 'true';
  request.fields['specifications'] = jsonEncode(specsMap);

  // --- GỬI DANH SÁCH BIẾN THỂ (VARIANTS) ---
  if (variantItems.isNotEmpty) {
    List<Map<String, dynamic>> variantsToUpload = variantItems.map((v) {
      return {
        'color': v['colorId'],
        'stock': int.tryParse(v['stock'].toString()) ?? 0,
        'sku': v['sku'],
        'price': double.tryParse(v['price'].toString()) ?? double.tryParse(_priceCtrl.text) ?? 0,
        'hasSerial': v['hasSerial'] ?? false,
      };
    }).toList();
    
    request.fields['variants'] = jsonEncode(variantsToUpload);
    
    // Gửi danh sách màu sắc khả dụng để backend cập nhật Product model
    List<String> availableColors = variantItems
        .map((v) => v['colorId']?.toString())
        .where((c) => c != null)
        .cast<String>()
        .toSet()
        .toList();
    request.fields['availableColors'] = jsonEncode(availableColors);
  }

  // --- UPLOAD ẢNH MỚI ---
  if (selectedImages.isNotEmpty) {
    print("\n🖼️ Đang xử lý ${selectedImages.length} ảnh...");
    
    for (int i = 0; i < selectedImages.length; i++) {
      var imageFile = selectedImages[i];
      print("\n📎 Ảnh ${i + 1}:");
      print("  - Tên: ${imageFile.name}");
      print("  - Path: ${imageFile.path}");
      
      try {
        http.MultipartFile multipartFile;
        
        if (kIsWeb) {
          // Web platform
          var bytes = await imageFile.readAsBytes();
          print("  - Kích thước: ${bytes.length} bytes");
          
          // Xác định MIME type
          String mimeType = 'image/jpeg';
          String extension = imageFile.name.split('.').last.toLowerCase();
          if (extension == 'png') mimeType = 'image/png';
          else if (extension == 'gif') mimeType = 'image/gif';
          else if (extension == 'webp') mimeType = 'image/webp';
          
          multipartFile = http.MultipartFile.fromBytes(
            'images', // Field name phải khớp với backend
            bytes,
            filename: imageFile.name,
            contentType: http_parser.MediaType.parse(mimeType),
          );
        } else {
          // Mobile platform
          String mimeType = 'image/jpeg';
          String extension = imageFile.path.split('.').last.toLowerCase();
          if (extension == 'png') mimeType = 'image/png';
          else if (extension == 'gif') mimeType = 'image/gif';
          else if (extension == 'webp') mimeType = 'image/webp';
          
          multipartFile = await http.MultipartFile.fromPath(
            'images', 
            imageFile.path,
            filename: imageFile.name,
            contentType: http_parser.MediaType.parse(mimeType),
          );
        }
        
        request.files.add(multipartFile);
        print("  ✅ Đã thêm vào request");
        
      } catch (e) {
        print("  ❌ LỖI: $e");
      }
    }
  }

  // GỬI DANH SÁCH ẢNH CŨ (khi edit)
  if (existingImageUrls.isNotEmpty) {
    request.fields['existingImages'] = jsonEncode(existingImageUrls);
    print("\n📋 Giữ lại ${existingImageUrls.length} ảnh cũ");
  }

  print("\n📊 TỔNG KẾT:");
  print("  - Số files: ${request.files.length}");
  print("  - Fields: ${request.fields.keys.toList()}");

  try {
    print("\n🚀 Đang gửi request...");
    var streamedResponse = await request.send();
    var response = await http.Response.fromStream(streamedResponse);

    if (!mounted) return;

    print("\n=== RESPONSE ===");
    print("Status: ${response.statusCode}");
    print("Body: ${response.body}");

    if (response.statusCode == 200 || response.statusCode == 201) {
      AppNotificationService.show("Thành công!", type: AppNotificationType.success);
      Navigator.pop(context, true);
    } else {
      String errorMessage = "Lỗi ${response.statusCode}";
      try {
        final resBody = jsonDecode(response.body);
        errorMessage = resBody['message'] ?? errorMessage;
      } catch (e) {
        errorMessage = response.body;
      }
      
      if (mounted) {
        AppNotificationService.show("Lỗi: $errorMessage", type: AppNotificationType.error, duration: const Duration(seconds: 5));
      }
    }
  } catch (e) {
    print("\n❌ ERROR: $e");
    
    if (mounted) {
      AppNotificationService.show("Lỗi kết nối: $e", type: AppNotificationType.error, duration: const Duration(seconds: 5));
    }
  }
}
  @override
  Widget build(BuildContext context) {
    bool isEdit = widget.product != null;
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.blue.shade800),
        title: Text(
          isEdit ? "CẬP NHẬT SẢN PHẨM" : "THÊM SẢN PHẨM MỚI", 
          style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold, fontSize: 18)
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.black12, height: 1),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInput(_nameCtrl, "Tên sản phẩm", icon: Icons.title),
                    const SizedBox(height: 20),
                    _buildInput(_priceCtrl, "Giá bán (VNĐ)", isNumber: true, icon: Icons.payments_outlined),
                    
                    const SizedBox(height: 24),
                    const Text(
                      "Phân loại", 
                      style: TextStyle(color: Color(0xFF1E293B), fontSize: 16, fontWeight: FontWeight.bold)
                    ),
                    const SizedBox(height: 16),
                    
                    _buildDropdown("Danh mục", categories, selectedCategoryId, (val) {
                      setState(() => selectedCategoryId = val);
                    }, labelKey: 'categoryname'),
                    
                    const SizedBox(height: 16),

                    _buildDropdown("Thương hiệu", brands, selectedBrandId, (val) {
                      setState(() => selectedBrandId = val);
                    }, labelKey: 'brandname'),

                    const SizedBox(height: 16),

                    _buildDropdown("Giới tính", genders, selectedGenderId, (val) {
                      setState(() => selectedGenderId = val);
                    }, labelKey: 'name'),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // --- PHẦN QUẢN LÝ PHIÊN BẢN (VARIANTS) ---
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Phiên bản màu sắc", 
                    style: TextStyle(color: Color(0xFF1E293B), fontSize: 16, fontWeight: FontWeight.bold)
                  ),
                  ElevatedButton.icon(
                    onPressed: _addVariant,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text("Thêm màu"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade50,
                      foregroundColor: Colors.blue.shade700,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              if (variantItems.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.palette_outlined, size: 48, color: Colors.blueGrey.shade200),
                      const SizedBox(height: 16),
                      const Text(
                        "Chưa có phiên bản màu sắc nào.\nNhấn 'Thêm màu' để tạo phiên bản.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Color(0xFF64748B), fontSize: 14),
                      ),
                    ],
                  ),
                ),

              ...variantItems.asMap().entries.map((entry) {
                int idx = entry.key;
                var variant = entry.value;
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(20),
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
                    border: Border.all(color: Colors.blue.shade100),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: _buildDropdownSmall("Màu", allColors, variant['colorId'], (val) {
                              setState(() => variant['colorId'] = val);
                            }, labelKey: 'name'),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 1,
                            child: _buildInputSmall("Kho", (val) => variant['stock'] = val, initialValue: variant['stock'], isNumber: true),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: () { _removeVariant(idx); },
                            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildInputSmall("SKU", (val) => variant['sku'] = val, initialValue: variant['sku']),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildInputSmall("Giá (nếu khác)", (val) => variant['price'] = val, initialValue: variant['price'], isNumber: true),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Checkbox(
                            value: variant['hasSerial'] ?? false,
                            activeColor: Colors.blue.shade700,
                            onChanged: (val) => setState(() => variant['hasSerial'] = val),
                          ),
                          const Text("Quản lý theo mã Serial (IMEI)", style: TextStyle(color: Color(0xFF64748B), fontSize: 13)),
                        ],
                      )
                    ],
                  ),
                );
              }).toList(),

              const SizedBox(height: 32),

              // --- PHẦN CHỌN ẢNH TỪ MÁY ---
              const Text(
                "Hình ảnh sản phẩm", 
                style: TextStyle(color: Color(0xFF1E293B), fontSize: 16, fontWeight: FontWeight.bold)
              ),
              const SizedBox(height: 16),
              
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ElevatedButton.icon(
                      onPressed: () { _pickImages(); },
                      icon: const Icon(Icons.add_photo_alternate),
                      label: const Text("Chọn ảnh từ máy"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade700,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Hiển thị ảnh cũ (khi edit)
                    if (existingImageUrls.isNotEmpty) ...[
                      const Text("Ảnh hiện có:", style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: existingImageUrls.asMap().entries.map((entry) {
                          int idx = entry.key;
                          String url = entry.value;
                          return Stack(
                            children: [
                              Container(
                                width: 90,
                                height: 90,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.blue.shade100),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Image.network(url, fit: BoxFit.cover),
                                ),
                              ),
                              Positioned(
                                top: -2,
                                right: -2,
                                child: InkWell(
                                  onTap: () { _removeExistingImage(idx); },
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                    child: const Icon(Icons.close, color: Colors.white, size: 16),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // Hiển thị ảnh mới được chọn
                    if (selectedImages.isNotEmpty) ...[
                      const Text("Ảnh mới được chọn:", style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: selectedImages.asMap().entries.map((entry) {
                          int idx = entry.key;
                          XFile image = entry.value;
                          return Stack(
                            children: [
                              Container(
                                width: 90,
                                height: 90,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.green.shade200),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: kIsWeb
                                    ? Image.network(image.path, fit: BoxFit.cover)
                                    : Image.file(File(image.path), fit: BoxFit.cover),
                                ),
                              ),
                              Positioned(
                                top: -2,
                                right: -2,
                                child: InkWell(
                                  onTap: () { _removeNewImage(idx); },
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                    child: const Icon(Icons.close, color: Colors.white, size: 16),
                                  ),
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 32),
              
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInput(_descCtrl, "Mô tả chi tiết", maxLines: 4, icon: Icons.description_outlined),
                    const SizedBox(height: 32),

                    // Thông số kỹ thuật
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Thông số kỹ thuật", 
                          style: TextStyle(color: Color(0xFF1E293B), fontSize: 16, fontWeight: FontWeight.bold)
                        ),
                        TextButton.icon(
                          onPressed: _addSpecRow, 
                          icon: const Icon(Icons.add_circle_outline, size: 20),
                          label: const Text("Thêm"),
                          style: TextButton.styleFrom(foregroundColor: Colors.blue.shade700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...specControllers.asMap().entries.map((entry) {
                      int idx = entry.key;
                      var controllers = entry.value;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: Row(
                          children: [
                            Expanded(child: _buildInput(controllers['key']!, "Tên (VD: Màu)", isSmall: true)),
                            const SizedBox(width: 12),
                            Expanded(child: _buildInput(controllers['value']!, "Giá trị (VD: Đen)", isSmall: true)),
                            IconButton(
                              onPressed: () { _removeSpecRow(idx); }, 
                              icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent)
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ],
                ),
              ),

              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700, 
                    foregroundColor: Colors.white,
                    elevation: 4,
                    shadowColor: Colors.blue.withOpacity(0.3),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () { _submit(); },
                  child: Text(
                    isEdit ? "LƯU THAY ĐỔI" : "TẠO SẢN PHẨM", 
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: 1.2)
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown(String label, List<dynamic> items, String? currentValue, 
      Function(String?) onChanged, {required String labelKey}) {
    if (currentValue != null && items.isNotEmpty) {
      bool exists = items.any((i) => i['_id'] == currentValue);
      if (!exists) currentValue = null;
    }

    return DropdownButtonFormField<String>(
      value: currentValue,
      dropdownColor: Colors.white,
      style: const TextStyle(color: Color(0xFF1E293B), fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF64748B)),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.black12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.black12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.blue.shade300, width: 2),
        ),
      ),
      items: items.map((item) {
        return DropdownMenuItem<String>(
          value: item['_id'], 
          child: Text(item[labelKey] ?? item['name'] ?? "No Name"), 
        );
      }).toList(),
      onChanged: onChanged,
      validator: (v) => v == null ? "Vui lòng chọn $label" : null,
    );
  }

  Widget _buildDropdownSmall(String label, List<dynamic> items, String? currentValue, 
      Function(String?) onChanged, {required String labelKey}) {
    return DropdownButtonFormField<String>(
      value: currentValue,
      dropdownColor: Colors.white,
      style: const TextStyle(color: Color(0xFF1E293B), fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.black12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.black12),
        ),
      ),
      items: items.map((item) {
        return DropdownMenuItem<String>(
          value: item['_id'], 
          child: Text(item[labelKey] ?? item['name'] ?? "No Name"), 
        );
      }).toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildInputSmall(String label, Function(String) onChanged, {String? initialValue, bool isNumber = false}) {
    return TextFormField(
      initialValue: initialValue,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: const TextStyle(color: Color(0xFF1E293B), fontSize: 13),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.black12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.black12),
        ),
      ),
    );
  }

  Widget _buildInput(TextEditingController ctrl, String label, 
      {bool isNumber = false, int maxLines = 1, bool isSmall = false, IconData? icon}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      maxLines: maxLines,
      style: TextStyle(color: const Color(0xFF1E293B), fontSize: isSmall ? 13 : 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF64748B)),
        prefixIcon: icon != null ? Icon(icon, color: Colors.blue.shade300, size: 20) : null,
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.black12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.black12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: Colors.blue.shade300, width: 2),
        ),
      ),
      validator: isSmall ? null : (v) => v!.isEmpty ? "Không được để trống" : null,
    );
  }
}
