import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../widgets/app_notification.dart';

class AdminCreateOutboundScreen extends StatefulWidget {
  const AdminCreateOutboundScreen({super.key});

  @override
  State<AdminCreateOutboundScreen> createState() => _AdminCreateOutboundScreenState();
}

class _AdminCreateOutboundScreenState extends State<AdminCreateOutboundScreen> {
  final _reasonController = TextEditingController();
  final _noteController = TextEditingController();
  String _selectedType = 'adjustment';
  List<Map<String, dynamic>> _selectedItems = [];
  bool _isSaving = false;

  final List<FocusNode> _qtyFocusNodes = [];

  final List<Map<String, String>> _outboundTypes = [
    {'value': 'adjustment', 'label': 'Cân bằng kho'},
    {'value': 'return', 'label': 'Trả hàng NCC'},
    {'value': 'other', 'label': 'Khác'},
  ];

  @override
  void dispose() {
    _reasonController.dispose();
    _noteController.dispose();
    for (var node in _qtyFocusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _addItem(dynamic variant) {
    if (variant == null || variant['product'] == null) return;
    setState(() {
      int index = _selectedItems.indexWhere((element) => element['variantId'] == variant['_id']);
      if (index == -1) {
        _selectedItems.add({
          'variantId': variant['_id'],
          'sku': variant['sku'] ?? 'N/A',
          'productName': variant['product']['productname'] ?? 'Không tên',
          'color': variant['color'] != null ? (variant['color'] is Map ? variant['color']['name'] : variant['color']) : 'N/A',
          'hasSerial': variant['hasSerial'] ?? false,
          'quantity': 1,
          'stock': variant['stock'] ?? 0,
          'serials': <String>[],
        });
        
        _qtyFocusNodes.add(FocusNode());
        final newIndex = _selectedItems.length - 1;

        Future.delayed(const Duration(milliseconds: 100), () {
          if (newIndex < _qtyFocusNodes.length) {
            _qtyFocusNodes[newIndex].requestFocus();
          }
        });

        if (variant['hasSerial'] ?? false) {
          Future.delayed(const Duration(milliseconds: 300), () {
             _showSerialPicker(newIndex);
          });
        }
      } else {
        if (_selectedItems[index]['quantity'] < _selectedItems[index]['stock']) {
          _selectedItems[index]['quantity']++;
          _qtyFocusNodes[index].requestFocus();
        } else {
          AppNotificationService.show("Vượt quá tồn kho khả dụng", type: AppNotificationType.warning);
        }
      }
    });
  }

  Future<void> _showSerialPicker(int index) async {
    final item = _selectedItems[index];
    final variantId = item['variantId'];
    
    // Fetch available serials
    final res = await ApiService.get('/products/variants/$variantId/available-serials');
    if (res == null || res['success'] != true) {
      AppNotificationService.show("Không thể lấy danh sách Serial", type: AppNotificationType.error);
      return;
    }

    final List<String> availableSerials = (res['data'] as List).map((e) => e['serialNumber'].toString()).toList();
    if (availableSerials.isEmpty) {
      AppNotificationService.show("Sản phẩm này không có Serial nào trong kho", type: AppNotificationType.warning);
      return;
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => _SerialPickerModal(
        sku: item['sku'],
        quantity: item['quantity'],
        availableSerials: availableSerials,
        initialSelected: List<String>.from(item['serials']),
        onConfirm: (serials) {
          setState(() {
            _selectedItems[index]['serials'] = serials;
            _selectedItems[index]['quantity'] = serials.length;
          });
        },
      ),
    );
  }

  Future<void> _submit(bool isConfirm) async {
    if (_reasonController.text.isEmpty) {
      AppNotificationService.show("Vui lòng nhập lý do xuất", type: AppNotificationType.warning);
      return;
    }
    if (_selectedItems.isEmpty) {
      AppNotificationService.show("Vui lòng chọn ít nhất 1 sản phẩm", type: AppNotificationType.warning);
      return;
    }

    for (var item in _selectedItems) {
      if (item['hasSerial'] && item['serials'].length != item['quantity']) {
        AppNotificationService.show("Sản phẩm ${item['sku']} chưa chọn đủ Serial", type: AppNotificationType.warning);
        return;
      }
    }

    setState(() => _isSaving = true);
    try {
      final body = {
        "type": _selectedType,
        "reason": _reasonController.text,
        "note": _noteController.text,
        "items": _selectedItems.map((e) => {
          "variant": e['variantId'],
          "quantity": e['quantity'],
          "serials": e['serials'],
        }).toList(),
      };

      final res = await ApiService.post('/outbounds', data: body);
      if (res != null && res['success'] == true) {
        if (isConfirm) {
          final outId = res['data']['_id'];
          final confirmRes = await ApiService.post('/outbounds/$outId/confirm', data: {});
          if (confirmRes != null && confirmRes['success'] == true) {
            AppNotificationService.show("Đã xuất kho thành công", type: AppNotificationType.success);
            Navigator.pop(context, true);
          } else {
            AppNotificationService.show(confirmRes?['message'] ?? "Lỗi khi xác nhận xuất", type: AppNotificationType.error);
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
          "TẠO PHIẾU XUẤT KHO", 
          style: TextStyle(color: Colors.blue.shade900, fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1.2)
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: Colors.blue.shade900, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: Colors.blue.shade50, height: 1),
        ),
      ),
      body: Row(
        children: [
          // Bên trái: Thông tin phiếu
          Container(
            width: 380,
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(right: BorderSide(color: Colors.black12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue.shade700, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      "THÔNG TIN PHIẾU", 
                      style: TextStyle(color: Colors.blue.shade900, fontWeight: FontWeight.bold, fontSize: 14)
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                
                // Loại xuất
                Text("Loại xuất", style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 13, fontWeight: FontWeight.w500)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: Colors.blueGrey.shade50.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blueGrey.shade100),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedType,
                      dropdownColor: Colors.white,
                      style: TextStyle(color: Colors.blueGrey.shade900, fontWeight: FontWeight.bold),
                      isExpanded: true,
                      items: _outboundTypes.map((t) => DropdownMenuItem(
                        value: t['value'],
                        child: Text(t['label']!),
                      )).toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedType = val);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _buildTextField(_reasonController, "Lý do xuất", Icons.help_outline),
                const SizedBox(height: 20),
                _buildTextField(_noteController, "Ghi chú (tùy chọn)", Icons.note_add_outlined, maxLines: 3),
                const Spacer(),
                const Divider(color: Colors.black12, height: 40),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: _isSaving ? null : () => _submit(false),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.blue.shade700, width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: Text("LƯU NHÁP", style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : () => _submit(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade700,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: _isSaving 
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text("XÁC NHẬN XUẤT KHO", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProductSearch(),
                  const SizedBox(height: 24),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.black12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: _selectedItems.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.shopping_basket_outlined, size: 64, color: Colors.blueGrey.shade100),
                                const SizedBox(height: 16),
                                Text("Chưa có sản phẩm nào được chọn", style: TextStyle(color: Colors.blueGrey.shade300, fontSize: 16)),
                              ],
                            )
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(20),
                            itemCount: _selectedItems.length,
                            separatorBuilder: (context, index) => const Divider(color: Colors.black12, height: 32),
                            itemBuilder: (context, index) {
                              final item = _selectedItems[index];
                              return _buildOutboundItemRow(index, item, _qtyFocusNodes[index]);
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 13, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          maxLines: maxLines,
          style: TextStyle(color: Colors.blueGrey.shade900, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: "Nhập $label...",
            hintStyle: TextStyle(color: Colors.blueGrey.shade300, fontSize: 14),
            prefixIcon: Icon(icon, color: Colors.blue.shade700, size: 20),
            filled: true,
            fillColor: Colors.blueGrey.shade50.withOpacity(0.5),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blueGrey.shade100)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade700, width: 2)),
          ),
        ),
      ],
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
              final res = await ApiService.get('/products?mode=search_variants&search=${textEditingValue.text}');
              if (res != null && res['success'] == true) {
                return (res['data'] as List).map((e) => e as Map<String, dynamic>).toList();
              }
              return const Iterable<Map<String, dynamic>>.empty();
            },
            onSelected: (option) => _addItem(option),
            fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
                  ],
                ),
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  style: TextStyle(color: Colors.blueGrey.shade900, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    hintText: "Tìm kiếm sản phẩm theo tên hoặc SKU...",
                    hintStyle: TextStyle(color: Colors.blueGrey.shade300),
                    prefixIcon: Icon(Icons.search, color: Colors.blue.shade700),
                    filled: true,
                    fillColor: Colors.white,
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Colors.black12)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.blue.shade700, width: 2)),
                  ),
                ),
              );
            },
            optionsViewBuilder: (context, onSelected, options) {
              return Align(
                alignment: Alignment.topLeft,
                child: Material(
                  color: Colors.white,
                  elevation: 8,
                  shadowColor: Colors.black26,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Colors.black12)),
                  child: Container(
                    width: MediaQuery.of(context).size.width * 0.5,
                    constraints: const BoxConstraints(maxHeight: 400),
                    child: ListView.separated(
                      padding: EdgeInsets.zero,
                      shrinkWrap: true,
                      itemCount: options.length,
                      separatorBuilder: (c, i) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final option = options.elementAt(index);
                        final product = option['product'] as Map<String, dynamic>?;
                        final color = option['color'] as Map<String, dynamic>?;
                        return ListTile(
                          onTap: () => onSelected(option),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          title: Text(
                            product?['productname'] ?? 'Không tên', 
                            style: TextStyle(color: Colors.blueGrey.shade900, fontWeight: FontWeight.bold, fontSize: 14)
                          ),
                          subtitle: Text(
                            "Màu: ${color?['name'] ?? 'N/A'} • SKU: ${option['sku']} • Tồn: ${option['stock'] ?? 0}",
                            style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 12),
                          ),
                          trailing: Icon(Icons.add_circle_outline, color: Colors.blue.shade700, size: 20),
                        );
                      },
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildOutboundItemRow(int index, Map<String, dynamic> item, FocusNode focusNode) {
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item['productName'], 
                style: TextStyle(color: Colors.blueGrey.shade900, fontWeight: FontWeight.bold, fontSize: 15)
              ),
              const SizedBox(height: 4),
              Text(
                "SKU: ${item['sku']} • Màu: ${item['color']}", 
                style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 12)
              ),
              if (item['hasSerial'])
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: InkWell(
                    onTap: () => _showSerialPicker(index),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue.shade100),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.qr_code_scanner, size: 16, color: Colors.blue.shade700),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              item['serials'].isEmpty 
                                ? "CHỌN MÃ SERIAL (BẮT BUỘC)" 
                                : "Đã chọn: ${item['serials'].join(', ')}",
                              style: TextStyle(color: Colors.blue.shade700, fontSize: 11, fontWeight: FontWeight.bold),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 24),
        // Số lượng
        SizedBox(
          width: 140,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Số lượng", style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 11)),
              const SizedBox(height: 4),
              TextField(
                focusNode: focusNode,
                enabled: !item['hasSerial'], 
                keyboardType: TextInputType.number,
                style: TextStyle(color: Colors.blueGrey.shade900, fontWeight: FontWeight.bold, fontSize: 16),
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: item['hasSerial'] ? Colors.blueGrey.shade50 : Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Colors.black12)),
                  disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Colors.black12)),
                  focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.blue.shade700, width: 2)),
                ),
                controller: TextEditingController(text: item['quantity'].toString())..selection = TextSelection.fromPosition(TextPosition(offset: item['quantity'].toString().length)),
                onChanged: (val) {
                  int? qty = int.tryParse(val);
                  if (qty != null) {
                    if (qty > item['stock']) {
                      AppNotificationService.show("Vượt quá tồn kho", type: AppNotificationType.warning);
                      return;
                    }
                    setState(() => item['quantity'] = qty);
                  }
                },
              ),
              const SizedBox(height: 2),
              Text("Kho: ${item['stock']}", style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 10)),
            ],
          ),
        ),
        const SizedBox(width: 24),
        IconButton(
          onPressed: () {
            setState(() {
              _selectedItems.removeAt(index);
              _qtyFocusNodes.removeAt(index).dispose();
            });
          },
          icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
          tooltip: "Xóa mặt hàng",
        ),
      ],
    );
  }
}

class _SerialPickerModal extends StatefulWidget {
  final String sku;
  final int quantity;
  final List<String> availableSerials;
  final List<String> initialSelected;
  final Function(List<String>) onConfirm;

  const _SerialPickerModal({
    required this.sku,
    required this.quantity,
    required this.availableSerials,
    required this.initialSelected,
    required this.onConfirm,
  });

  @override
  State<_SerialPickerModal> createState() => _SerialPickerModalState();
}

class _SerialPickerModalState extends State<_SerialPickerModal> {
  late List<String> _selectedSerials;
  String _search = "";

  @override
  void initState() {
    super.initState();
    _selectedSerials = List<String>.from(widget.initialSelected);
  }

  @override
  Widget build(BuildContext context) {
    final filteredSerials = widget.availableSerials.where((s) => s.toLowerCase().contains(_search.toLowerCase())).toList();

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("CHỌN SERIAL", style: TextStyle(color: Colors.blue.shade900, fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 4),
          Text(
            "SKU: ${widget.sku} • Đã chọn: ${_selectedSerials.length} / ${widget.quantity}", 
            style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 13, fontWeight: FontWeight.w500)
          ),
        ],
      ),
      content: SizedBox(
        width: 450,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              onChanged: (val) => setState(() => _search = val),
              style: TextStyle(color: Colors.blueGrey.shade900, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                hintText: "Tìm mã serial...",
                hintStyle: TextStyle(color: Colors.blueGrey.shade300),
                prefixIcon: Icon(Icons.search, color: Colors.blue.shade700, size: 20),
                filled: true,
                fillColor: Colors.blueGrey.shade50,
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.black12)),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.blue.shade700, width: 2)),
              ),
            ),
            const SizedBox(height: 20),
            Flexible(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 350),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.black12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: filteredSerials.length,
                  separatorBuilder: (c, i) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final s = filteredSerials[index];
                    final isSelected = _selectedSerials.contains(s);
                    return CheckboxListTile(
                      value: isSelected,
                      title: Text(s, style: TextStyle(color: Colors.blueGrey.shade800, fontWeight: FontWeight.w600, fontSize: 14)),
                      activeColor: Colors.blue.shade700,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                      onChanged: (val) {
                        setState(() {
                          if (val == true) {
                            if (_selectedSerials.length < widget.quantity || widget.quantity == 0) {
                              _selectedSerials.add(s);
                            } else {
                              AppNotificationService.show("Đã chọn đủ số lượng", type: AppNotificationType.warning);
                            }
                          } else {
                            _selectedSerials.remove(s);
                          }
                        });
                      },
                    );
                  },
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
            widget.onConfirm(_selectedSerials);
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
