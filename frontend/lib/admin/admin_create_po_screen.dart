import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:file_picker/file_picker.dart';
import 'package:spreadsheet_decoder/spreadsheet_decoder.dart';
import 'dart:math';
import '../services/api_service.dart';
import '../widgets/app_notification.dart';

class AdminCreatePOScreen extends StatefulWidget {
  const AdminCreatePOScreen({super.key});

  @override
  State<AdminCreatePOScreen> createState() => _AdminCreatePOScreenState();
}

class _AdminCreatePOScreenState extends State<AdminCreatePOScreen> {
  final _supplierController = TextEditingController();
  final _noteController = TextEditingController();
  List<Map<String, dynamic>> _selectedItems = [];
  bool _isSaving = false;

  // 🟢 QUẢN LÝ FOCUS NODES CHO CÁC DÒNG SẢN PHẨM
  final List<FocusNode> _qtyFocusNodes = [];

  @override
  void dispose() {
    _supplierController.dispose();
    _noteController.dispose();
    for (var node in _qtyFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  double get _totalAmount {
    return _selectedItems.fold(0, (sum, item) {
      double qty = double.tryParse(item['quantity'].toString()) ?? 0;
      double price = double.tryParse(item['importPrice'].toString()) ?? 0;
      return sum + (qty * price);
    });
  }

  void _addItem(dynamic variant) {
    if (variant == null || variant['product'] == null) return;
    setState(() {
      // Kiểm tra xem đã có trong list chưa
      int index = _selectedItems.indexWhere((element) => element['variantId'] == variant['_id']);
      if (index == -1) {
        // Thêm mới
        _selectedItems.add({
          'variantId': variant['_id'],
          'sku': variant['sku'] ?? 'N/A',
          'productName': variant['product']['productname'] ?? 'Không tên',
          'color': variant['color'] != null ? (variant['color'] is Map ? variant['color']['colorName'] : variant['color']) : 'N/A',
          'hasSerial': variant['hasSerial'] ?? false,
          'quantity': 1,
          'importPrice': (variant['costPrice'] ?? 0).toDouble(),
          'serials': <String>[],
        });
        
        // Thêm FocusNode mới
        _qtyFocusNodes.add(FocusNode());
        final newIndex = _selectedItems.length - 1;

        // 🟡 TỰ ĐỘNG FOCUS VÀO Ô SỐ LƯỢNG CỦA DÒNG VỪA THÊM
        Future.delayed(const Duration(milliseconds: 100), () {
          if (newIndex < _qtyFocusNodes.length) {
            _qtyFocusNodes[newIndex].requestFocus();
          }
        });

        // 🟡 TỰ ĐỘNG MỞ DIALOG SERIAL NẾU CẦN (Sau khi focus)
        if (variant['hasSerial'] ?? false) {
          Future.delayed(const Duration(milliseconds: 300), () {
             _showSerialDialog(newIndex);
          });
        }
      } else {
        // Nếu đã có, chỉ tăng số lượng và focus vào dòng đó
        _selectedItems[index]['quantity']++;
        _qtyFocusNodes[index].requestFocus();
      }
    });
  }

  void _showSerialDialog(int index) {
    final item = _selectedItems[index];
    final qty = int.tryParse(item['quantity'].toString()) ?? 0;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => _SerialInputModal(
        sku: item['sku'],
        quantity: qty,
        initialSerials: List<String>.from(item['serials']),
        onConfirm: (serials) {
          setState(() {
            _selectedItems[index]['serials'] = serials;
          });
        },
      ),
    );
  }

  Future<void> _submit(bool isConfirm) async {
    if (_supplierController.text.isEmpty) {
      AppNotificationService.show("Vui lòng nhập nhà cung cấp", type: AppNotificationType.warning);
      return;
    }
    if (_selectedItems.isEmpty) {
      AppNotificationService.show("Vui lòng chọn ít nhất 1 sản phẩm", type: AppNotificationType.warning);
      return;
    }

    // Validate Serials nếu confirm
    if (isConfirm) {
      for (var item in _selectedItems) {
        if (item['hasSerial'] && item['serials'].length != item['quantity']) {
          AppNotificationService.show("Sản phẩm ${item['sku']} chưa nhập đủ Serial", type: AppNotificationType.warning);
          return;
        }
      }
    }

    setState(() => _isSaving = true);
    try {
      final body = {
        "supplier": _supplierController.text,
        "note": _noteController.text,
        "items": _selectedItems.map((e) => {
          "variant": e['variantId'],
          "quantity": e['quantity'],
          "importPrice": e['importPrice'],
          "serials": e['serials'],
        }).toList(),
      };

      final res = await ApiService.post('/pos', data: body);
      if (res != null && res['success'] == true) {
        if (isConfirm) {
          final poId = res['data']['_id'];
          final confirmRes = await ApiService.post('/pos/$poId/confirm', data: {});
          if (confirmRes != null && confirmRes['success'] == true) {
            AppNotificationService.show("Đã nhập kho thành công", type: AppNotificationType.success);
            Navigator.pop(context, true);
          } else {
            AppNotificationService.show(confirmRes?['message'] ?? "Lỗi khi xác nhận kho", type: AppNotificationType.error);
          }
        } else {
          AppNotificationService.show("Đã lưu phiếu nháp", type: AppNotificationType.success);
          Navigator.pop(context, true);
        }
      }
    } catch (e) {
      AppNotificationService.show("Lỗi: $e", type: AppNotificationType.error);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        title: Text(
          "TẠO PHIẾU NHẬP HÀNG", 
          style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold, fontSize: 18)
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.blue.shade800),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: Colors.black12, height: 1),
        ),
      ),
      body: Row(
        children: [
          // Bên trái: Thông tin phiếu
          Container(
            width: 350,
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(right: BorderSide(color: Colors.black12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "THÔNG TIN PHIẾU", 
                  style: TextStyle(color: Colors.blue.shade900, fontWeight: FontWeight.bold, letterSpacing: 1.1)
                ),
                const SizedBox(height: 24),
                _buildTextField(_supplierController, "Nhà cung cấp", Icons.business),
                const SizedBox(height: 16),
                _buildTextField(_noteController, "Ghi chú", Icons.note_outlined, maxLines: 3),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("TỔNG TIỀN:", style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                      Text(
                        NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(_totalAmount),
                        style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold, fontSize: 20),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton(
                    onPressed: _isSaving ? null : () => _submit(false),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.blue.shade700),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text("LƯU NHÁP", style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : () => _submit(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade700,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: _isSaving 
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("XÁC NHẬN NHẬP KHO", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
          // Bên phải: Danh sách sản phẩm
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  _buildProductSearch(),
                  const SizedBox(height: 24),
                  Expanded(
                    child: Container(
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
                        border: Border.all(color: Colors.black12),
                      ),
                      child: _selectedItems.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_shopping_cart, size: 64, color: Colors.blue.shade100),
                                const SizedBox(height: 16),
                                const Text("Chưa có sản phẩm nào được chọn", style: TextStyle(color: Color(0xFF94A3B8))),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(20),
                            itemCount: _selectedItems.length,
                            separatorBuilder: (context, index) => const Divider(color: Colors.black12),
                            itemBuilder: (context, index) {
                              final item = _selectedItems[index];
                              return _buildOrderItemRow(index, item, _qtyFocusNodes[index]);
                            },
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {int maxLines = 1}) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(color: Color(0xFF1E293B)),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 14),
        prefixIcon: Icon(icon, color: Colors.blue.shade300, size: 20),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.black12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Colors.black12),
        ),
      ),
    );
  }

  Widget _buildProductSearch() {
    return Row(
      children: [
        Expanded(
          child: Autocomplete<Map<String, dynamic>>(
            displayStringForOption: (option) {
              final product = option['product'] as Map<String, dynamic>?;
              return "${option['sku'] ?? 'N/A'} - ${product?['productname'] ?? 'Không tên'}";
            },
            optionsBuilder: (TextEditingValue textEditingValue) async {
              if (textEditingValue.text == '') return const Iterable<Map<String, dynamic>>.empty();
              
              // 🟢 Gọi API tìm kiếm với mode search_variants để lấy đầy đủ thông tin màu sắc và tồn kho
              final res = await ApiService.get('/products?mode=search_variants&search=${textEditingValue.text}');
              List<Map<String, dynamic>> options = [];

              if (res != null && res['success'] == true) {
                final List<dynamic> data = res['data'] ?? [];
                options = data.map((e) => e as Map<String, dynamic>).toList();
              }
              return options;
            },
            onSelected: (option) {
              _addItem(option);
            },
            optionsViewBuilder: (context, onSelected, options) {
              return Align(
                alignment: Alignment.topLeft,
                child: Material(
                  elevation: 8.0,
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 500,
                    constraints: const BoxConstraints(maxHeight: 400),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.black12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: ListView.builder(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: options.length,
                      itemBuilder: (BuildContext context, int index) {
                        final option = options.elementAt(index);
                        final product = option['product'] as Map<String, dynamic>?;
                        final color = option['color'] as Map<String, dynamic>?;
                        
                        String imgUrl = "";
                        if (product?['images'] != null && (product?['images'] as List).isNotEmpty) {
                          imgUrl = product?['images'][0];
                          if (!imgUrl.startsWith("http")) imgUrl = "${ApiService.imageUrl}$imgUrl";
                        }

                        return ListTile(
                          onTap: () => onSelected(option),
                          leading: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: imgUrl.isNotEmpty
                                ? Image.network(imgUrl, width: 44, height: 44, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const Icon(Icons.watch, color: Colors.blue))
                                : const Icon(Icons.watch, color: Colors.blue),
                          ),
                          title: Text(
                            product?['productname'] ?? 'Không tên',
                            style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          subtitle: Text(
                            "Màu: ${color?['name'] ?? 'N/A'} - SKU: ${option['sku']} - Tồn: ${option['stock'] ?? 0}",
                            style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                          ),
                          trailing: Text(
                            "${option['price'] ?? 0} đ",
                            style: TextStyle(color: Colors.blue.shade700, fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              );
            },
            fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
              return TextField(
                controller: controller,
                focusNode: focusNode,
                style: const TextStyle(color: Color(0xFF1E293B)),
                decoration: InputDecoration(
                  hintText: "Tìm sản phẩm theo tên hoặc SKU...",
                  hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
                  prefixIcon: Icon(Icons.search, color: Colors.blue.shade700),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.black12)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.black12)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade300, width: 2)),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 16),
        Tooltip(
          message: "Thêm nhanh sản phẩm mới",
          child: Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.shade100),
            ),
            child: IconButton(
              icon: Icon(Icons.add_box_rounded, color: Colors.blue.shade700),
              onPressed: () {
                // Mở Modal tạo nhanh
                showDialog(
                  context: context,
                  builder: (context) => const QuickCreateProductModal(),
                ).then((newVariant) {
                  if (newVariant != null) {
                    _addItem(newVariant);
                    AppNotificationService.show("Đã thêm sản phẩm mới vào phiếu!", type: AppNotificationType.success);
                  }
                });
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOrderItemRow(int index, Map<String, dynamic> item, FocusNode qtyFocusNode) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['productName'], 
                  style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 14)
                ),
                const SizedBox(height: 4),
                Text(
                  "${item['sku']} - Màu: ${item['color']}", 
                  style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: _buildInlineInput(
              initialValue: item['quantity'].toString(),
              label: "SL",
              focusNode: qtyFocusNode,
              onChanged: (val) => setState(() => _selectedItems[index]['quantity'] = int.tryParse(val) ?? 0),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 3,
            child: _buildInlineInput(
              initialValue: item['importPrice'].toString(),
              label: "Giá nhập",
              onChanged: (val) => setState(() => _selectedItems[index]['importPrice'] = double.tryParse(val) ?? 0),
            ),
          ),
          const SizedBox(width: 16),
          if (item['hasSerial'])
            SizedBox(
              width: 100,
              child: ElevatedButton(
                onPressed: () => _showSerialDialog(index),
                style: ElevatedButton.styleFrom(
                  backgroundColor: item['serials'].length == item['quantity'] ? Colors.green.shade50 : Colors.orange.shade50,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                ),
                child: Text(
                  item['serials'].length == item['quantity'] ? "ĐỦ SERIAL" : "NHẬP SERIAL",
                  style: TextStyle(
                    fontSize: 10, 
                    fontWeight: FontWeight.bold,
                    color: item['serials'].length == item['quantity'] ? Colors.green.shade700 : Colors.orange.shade700
                  ),
                ),
              ),
            ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () => setState(() {
              _selectedItems.removeAt(index);
              _qtyFocusNodes.removeAt(index).dispose();
            }),
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildInlineInput({required String initialValue, required String label, required Function(String) onChanged, FocusNode? focusNode}) {
    return TextFormField(
      initialValue: initialValue,
      focusNode: focusNode,
      keyboardType: TextInputType.number,
      style: const TextStyle(color: Color(0xFF1E293B), fontSize: 14),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Color(0xFF64748B), fontSize: 11, fontWeight: FontWeight.bold),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Colors.black12)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Colors.black12)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.blue.shade300)),
      ),
    );
  }
}

class _SerialInputModal extends StatefulWidget {
  final String sku;
  final int quantity;
  final List<String> initialSerials;
  final Function(List<String>) onConfirm;

  const _SerialInputModal({
    required this.sku,
    required this.quantity,
    required this.initialSerials,
    required this.onConfirm,
  });

  @override
  State<_SerialInputModal> createState() => _SerialInputModalState();
}

class _SerialInputModalState extends State<_SerialInputModal> {
  late List<TextEditingController> _controllers;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(widget.quantity, (i) {
      String text = (widget.initialSerials.length > i) ? widget.initialSerials[i] : "";
      return TextEditingController(text: text);
    });
  }

  @override
  void dispose() {
    for (var c in _controllers) {
      c.dispose();
    }
    _scrollController.dispose();
    super.dispose();
  }

  void _autoGenerate() {
    final prefixController = TextEditingController(text: widget.sku);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Tự động tạo Serial", style: TextStyle(color: Colors.blue.shade900, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: prefixController,
              style: TextStyle(color: Colors.blueGrey.shade900),
              decoration: InputDecoration(
                labelText: "Tiền tố (Prefix)",
                labelStyle: TextStyle(color: Colors.blueGrey.shade400),
                enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.blueGrey.shade100)),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.blue.shade700)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: Text("HỦY", style: TextStyle(color: Colors.blueGrey.shade400, fontWeight: FontWeight.bold))
          ),
          ElevatedButton(
            onPressed: () {
              final prefix = prefixController.text.trim().toUpperCase();
              final timestamp = DateTime.now().millisecondsSinceEpoch.toString().substring(8);
              setState(() {
                for (int i = 0; i < _controllers.length; i++) {
                  if (_controllers[i].text.isEmpty) {
                    final random = Random().nextInt(999).toString().padLeft(3, '0');
                    _controllers[i].text = "$prefix-$timestamp$i$random";
                  }
                }
              });
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange.shade700,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text("TẠO MÃ", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Future<void> _importExcel() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls', 'csv'],
      );

      if (result != null) {
        final bytes = result.files.first.bytes;
        if (bytes == null) return;

        var decoder = SpreadsheetDecoder.decodeBytes(bytes);
        List<String> importedSerials = [];

        for (var table in decoder.tables.keys) {
          for (var row in decoder.tables[table]!.rows) {
            if (row.isNotEmpty && row[0] != null) {
              String val = row[0].toString().trim().toUpperCase();
              if (val.isNotEmpty && val != "SERIAL" && val != "IMEI") {
                importedSerials.add(val);
              }
            }
          }
        }

        int addedCount = 0;
        int skipCount = 0;
        
        setState(() {
          int currentIdx = 0;
          for (String serial in importedSerials) {
            while (currentIdx < _controllers.length && _controllers[currentIdx].text.isNotEmpty) {
              currentIdx++;
            }
            
            if (currentIdx < _controllers.length) {
              _controllers[currentIdx].text = serial;
              addedCount++;
              currentIdx++;
            } else {
              skipCount++;
            }
          }
        });

        AppNotificationService.show(
          "Đã nhập $addedCount serial. Bỏ qua $skipCount mã do hết chỗ.",
          type: AppNotificationType.success,
        );
      }
    } catch (e) {
      AppNotificationService.show("Lỗi khi đọc file: $e", type: AppNotificationType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("NHẬP SERIAL", style: TextStyle(color: Colors.blue.shade900, fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 4),
          Text("SKU: ${widget.sku} • Số lượng: ${widget.quantity}", style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 13)),
        ],
      ),
      content: SizedBox(
        width: 500,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _autoGenerate,
                    icon: const Icon(Icons.flash_on, size: 16, color: Colors.white),
                    label: const Text("TỰ ĐỘNG TẠO", style: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange.shade700, 
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _importExcel,
                    icon: const Icon(Icons.file_upload, size: 16, color: Colors.white),
                    label: const Text("NHẬP EXCEL", style: TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade600, 
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(color: Colors.black12),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.builder(
                controller: _scrollController,
                shrinkWrap: true,
                itemCount: widget.quantity,
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: TextField(
                    controller: _controllers[i],
                    style: TextStyle(color: Colors.blueGrey.shade900, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
                      labelText: "Serial ${i + 1}",
                      labelStyle: TextStyle(color: Colors.blueGrey.shade400, fontSize: 13),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.blueGrey.shade100)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.blue.shade700, width: 2)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      filled: true,
                      fillColor: Colors.blueGrey.shade50.withOpacity(0.5),
                    ),
                    textCapitalization: TextCapitalization.characters,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text("HỦY", style: TextStyle(color: Colors.blueGrey.shade400, fontWeight: FontWeight.bold)),
        ),
        ElevatedButton(
          onPressed: () {
            final serials = _controllers
                .map((c) => c.text.trim().toUpperCase())
                .where((s) => s.isNotEmpty)
                .toList();
            widget.onConfirm(serials);
            Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue.shade700,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            elevation: 0,
          ),
          child: const Text("XÁC NHẬN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}

class QuickCreateProductModal extends StatefulWidget {
  final String? initialName;
  const QuickCreateProductModal({super.key, this.initialName});

  @override
  State<QuickCreateProductModal> createState() => _QuickCreateProductModalState();
}

class _QuickCreateProductModalState extends State<QuickCreateProductModal> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  final _skuController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _costPriceController = TextEditingController();

  bool _isLoading = false; 
  bool _isFetchingMetadata = true; 
  bool _hasSerial = false; 
  
  bool _isExistingProduct = false;
  Map<String, dynamic>? _selectedProduct;

  List<dynamic> _categories = [];
  List<dynamic> _brands = [];
  List<dynamic> _genders = [];
  List<dynamic> _colors = [];

  String? _selectedCategory;
  String? _selectedBrand;
  String? _selectedGender;
  String? _selectedColor;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
    _fetchMetadata();
  }

  void _onProductSelected(Map<String, dynamic>? product) {
    if (product == null) {
      setState(() {
        _isExistingProduct = false;
        _selectedProduct = null;
        _selectedCategory = null;
        _selectedBrand = null;
        _selectedGender = null;
        _nameController.text = "";
      });
      return;
    }

    setState(() {
      _isExistingProduct = true;
      _selectedProduct = product;
      _nameController.text = product['productname'] ?? "";
      
      final cat = product['category'];
      _selectedCategory = (cat is Map) ? cat['_id'] : cat;
      
      final br = product['brand'];
      _selectedBrand = (br is Map) ? br['_id'] : br;
      
      final gen = product['gender'];
      _selectedGender = (gen is Map) ? gen['_id'] : gen;

      _priceController.text = (product['basePrice'] ?? 0).toString();
    });
  }

  List<dynamic> _extractData(dynamic res) {
    if (res == null) return [];
    if (res is List) return res;
    if (res is Map) return res['data'] ?? [];
    return [];
  }

  Future<void> _fetchMetadata() async {
    if (!mounted) return;
    setState(() => _isFetchingMetadata = true);

    try {
      final results = await Future.wait([
        ApiService.get('/categories'),
        ApiService.get('/brands'),
        ApiService.get('/genders'),
        ApiService.get('/colors'),
      ]);

      if (mounted) {
        setState(() {
          _categories = _extractData(results[0]);
          _brands = _extractData(results[1]);
          _genders = _extractData(results[2]);
          _colors = _extractData(results[3]);
          _isFetchingMetadata = false;
        });
      }
    } catch (e) {
      debugPrint("Lỗi tải metadata: $e");
      if (mounted) {
        setState(() => _isFetchingMetadata = false);
        AppNotificationService.show("Không thể tải danh sách danh mục/thương hiệu", type: AppNotificationType.error);
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategory == null || _selectedBrand == null || _selectedGender == null || _selectedColor == null) {
      AppNotificationService.show("Vui lòng chọn đầy đủ danh mục, thương hiệu, giới tính và màu sắc", type: AppNotificationType.warning);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final double price = double.tryParse(_priceController.text) ?? 0;
      final double costPrice = double.tryParse(_costPriceController.text) ?? 0;

      if (_isExistingProduct && _selectedProduct != null) {
        final productId = _selectedProduct!['_id'];
        final variantBody = {
          "color": _selectedColor,
          "sku": _skuController.text.isNotEmpty ? _skuController.text : "SKU-${DateTime.now().millisecondsSinceEpoch}",
          "price": price,
          "costPrice": costPrice,
          "stock": 0,
          "hasSerial": _hasSerial
        };

        final res = await ApiService.post('/products/$productId/variants', data: variantBody);
        
        if (res != null && res['success'] == true) {
          final createdVariant = res['data'];
          createdVariant['costPrice'] = costPrice; 
          createdVariant['product'] = _selectedProduct; 
          
          if (createdVariant['color'] is Map) {
              createdVariant['color']['colorName'] = createdVariant['color']['name'];
          }
          
          if (mounted) Navigator.pop(context, createdVariant);
          return;
        } else {
          AppNotificationService.show(res?['message'] ?? "Lỗi thêm phiên bản", type: AppNotificationType.error);
        }
      } else {
        final productBody = {
          "productname": _nameController.text,
          "description": _descriptionController.text.isNotEmpty 
              ? _descriptionController.text 
              : "Tạo nhanh từ màn hình nhập kho",
          "category": _selectedCategory,
          "brand": _selectedBrand,
          "gender": _selectedGender,
          "basePrice": price,
          "availableColors": [_selectedColor],
          "variants": [
            {
              "color": _selectedColor,
              "sku": _skuController.text.isNotEmpty ? _skuController.text : "SKU-${DateTime.now().millisecondsSinceEpoch}",
              "price": price,
              "costPrice": costPrice,
              "stock": 0,
              "hasSerial": _hasSerial
            }
          ]
        };

        final res = await ApiService.post('/products', data: productBody);
        
        if (res != null && res['success'] == true) {
          final product = res['data'];
          final String productId = product['_id'];

          final variantRes = await ApiService.get('/products/$productId/variants');
          if (variantRes != null && variantRes['success'] == true) {
            final List<dynamic> variants = variantRes['data'] ?? [];
            if (variants.isNotEmpty) {
              final createdVariant = variants.first;
              createdVariant['costPrice'] = costPrice; 
              createdVariant['product'] = product; 
              
              if (createdVariant['color'] is Map) {
                  createdVariant['color']['colorName'] = createdVariant['color']['name'];
              }
              
              if (mounted) Navigator.pop(context, createdVariant);
              return;
            }
          }
          AppNotificationService.show("Tạo sản phẩm thành công nhưng không lấy được thông tin variant", type: AppNotificationType.warning);
          if (mounted) Navigator.pop(context);
        } else {
          AppNotificationService.show(res?['message'] ?? "Lỗi tạo sản phẩm", type: AppNotificationType.error);
        }
      }
    } catch (e) {
      AppNotificationService.show("Lỗi: $e", type: AppNotificationType.error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text("TẠO NHANH SẢN PHẨM", style: TextStyle(color: Colors.blue.shade900, fontWeight: FontWeight.bold, fontSize: 20)),
      content: SizedBox(
        width: 550,
        child: _isFetchingMetadata 
          ? SizedBox(
              height: 300,
              child: Center(child: CircularProgressIndicator(color: Colors.blue.shade700)),
            )
          : SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Autocomplete<Map<String, dynamic>>(
                      displayStringForOption: (option) => option['productname'] ?? "",
                      optionsBuilder: (textEditingValue) async {
                        if (textEditingValue.text == "") return const Iterable<Map<String, dynamic>>.empty();
                        final res = await ApiService.get('/products?search=${textEditingValue.text}');
                        if (res != null && res['success'] == true) {
                          return List<Map<String, dynamic>>.from(res['data'] ?? []);
                        }
                        return const Iterable<Map<String, dynamic>>.empty();
                      },
                      onSelected: _onProductSelected,
                      fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                        return TextField(
                          controller: controller,
                          focusNode: focusNode,
                          style: TextStyle(color: Colors.blue.shade900, fontWeight: FontWeight.bold, fontSize: 14),
                          decoration: InputDecoration(
                            labelText: "Tìm sản phẩm hiện có (để thêm màu mới)",
                            labelStyle: TextStyle(color: Colors.blue.shade700, fontSize: 13, fontWeight: FontWeight.bold),
                            prefixIcon: Icon(Icons.search, color: Colors.blue.shade700),
                            filled: true,
                            fillColor: Colors.blue.shade50,
                            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade100)),
                            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade700, width: 2)),
                            suffixIcon: _isExistingProduct 
                              ? IconButton(
                                  icon: const Icon(Icons.close, color: Colors.redAccent),
                                  onPressed: () {
                                    controller.clear();
                                    _onProductSelected(null);
                                  },
                                )
                              : null,
                          ),
                        );
                      },
                    ),
                    
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20.0),
                      child: Divider(color: Colors.black12),
                    ),

                    _buildTextField(
                      _nameController, 
                      "Tên sản phẩm", 
                      readOnly: _isExistingProduct,
                      validator: (v) => v!.isEmpty ? "Cần nhập tên" : null
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(_skuController, "Mã SKU (Bỏ trống để tự tạo)"),
                    const SizedBox(height: 16),
                    _buildTextField(_descriptionController, "Mô tả ngắn", readOnly: _isExistingProduct),

                    const SizedBox(height: 24),

                    _buildDropdown(
                      "Danh mục", 
                      _categories, 
                      _selectedCategory, 
                      _isExistingProduct ? null : (v) => setState(() => _selectedCategory = v)
                    ),
                    const SizedBox(height: 16),
                    _buildDropdown(
                      "Thương hiệu", 
                      _brands, 
                      _selectedBrand, 
                      _isExistingProduct ? null : (v) => setState(() => _selectedBrand = v)
                    ),
                    const SizedBox(height: 16),
                    _buildDropdown(
                      "Giới tính", 
                      _genders, 
                      _selectedGender, 
                      _isExistingProduct ? null : (v) => setState(() => _selectedGender = v)
                    ),
                    const SizedBox(height: 16),
                    _buildDropdown("Màu sắc (PHIÊN BẢN MỚI)", _colors, _selectedColor, (v) => setState(() => _selectedColor = v)),

                    const SizedBox(height: 24),

                    Row(
                      children: [
                        Expanded(child: _buildTextField(_priceController, "Giá bán", isNumber: true)),
                        const SizedBox(width: 16),
                        Expanded(child: _buildTextField(_costPriceController, "Giá vốn", isNumber: true)),
                      ],
                    ),
                    const SizedBox(height: 24),

                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.blueGrey.shade50.withOpacity(0.5),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.blueGrey.shade100),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Quản lý theo Serial/IMEI", style: TextStyle(color: Colors.blueGrey.shade900, fontWeight: FontWeight.bold, fontSize: 14)),
                              Text("Bật cho hàng hiệu, tắt cho phụ kiện", style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 11)),
                            ],
                          ),
                          Switch(
                            value: _hasSerial,
                            onChanged: (v) => setState(() => _hasSerial = v),
                            activeColor: Colors.blue.shade700,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      actions: [
        TextButton(
          onPressed: _isLoading ? null : () => Navigator.pop(context), 
          child: Text("HỦY", style: TextStyle(color: Colors.blueGrey.shade400, fontWeight: FontWeight.bold))
        ),
        ElevatedButton(
          onPressed: _isLoading ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue.shade700,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            elevation: 0,
          ),
          child: _isLoading 
            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
            : const Text("LƯU & CHỌN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, {bool isNumber = false, bool readOnly = false, String? Function(String?)? validator}) {
    return TextFormField(
      controller: controller,
      validator: validator,
      readOnly: readOnly,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: TextStyle(color: readOnly ? Colors.blueGrey.shade400 : Colors.blueGrey.shade900, fontWeight: FontWeight.bold, fontSize: 14),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Colors.blueGrey.shade500, fontSize: 13, fontWeight: FontWeight.w500),
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        filled: true,
        fillColor: readOnly ? Colors.blueGrey.shade50.withOpacity(0.5) : Colors.white,
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.black12)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.blue.shade700, width: 2)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }

  Widget _buildDropdown(String label, List<dynamic> items, String? value, Function(String?)? onChanged) {
    try {
      final bool isReadOnly = onChanged == null;
      final validItems = items.where((item) => item != null && item is Map && item['_id'] != null).toList();

      return DropdownButtonFormField<String>(
        value: validItems.any((i) => i['_id'] == value) ? value : null,
        dropdownColor: Colors.white,
        isExpanded: true,
        style: TextStyle(color: isReadOnly ? Colors.blueGrey.shade400 : Colors.blueGrey.shade900, fontWeight: FontWeight.bold, fontSize: 14),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: Colors.blueGrey.shade500, fontSize: 13, fontWeight: FontWeight.w500),
          floatingLabelBehavior: FloatingLabelBehavior.auto,
          filled: true,
          fillColor: isReadOnly ? Colors.blueGrey.shade50.withOpacity(0.5) : Colors.white,
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.black12)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.blue.shade700, width: 2)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        ),
        items: validItems.isEmpty 
          ? [const DropdownMenuItem(value: null, enabled: false, child: Text("Không có dữ liệu", style: TextStyle(color: Colors.blueGrey)))]
          : validItems.map<DropdownMenuItem<String>>((item) {
              String displayText = item['name'] ?? item['categoryname'] ?? item['brandname'] ?? 'Không xác định';
              
              Widget content = Text(
                displayText, 
                style: TextStyle(color: isReadOnly ? Colors.blueGrey.shade400 : Colors.blueGrey.shade900),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              );

              if (item['hexCode'] != null) {
                try {
                  String hex = item['hexCode'].toString().replaceAll('#', '');
                  Color color = (hex.length == 6) ? Color(int.parse("0xFF$hex")) : Colors.transparent;
                  if (color != Colors.transparent) {
                    content = Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.black12, width: 1),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            displayText, 
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: isReadOnly ? Colors.blueGrey.shade400 : Colors.blueGrey.shade900)
                          )
                        ),
                      ],
                    );
                  }
                } catch (_) {}
              }

              return DropdownMenuItem<String>(
                value: item['_id'],
                child: content,
              );
            }).toList(),
        onChanged: onChanged,
      );
    } catch (e) {
      return Text("Lỗi: $label", style: const TextStyle(color: Colors.redAccent, fontSize: 12));
    }
  }
}
