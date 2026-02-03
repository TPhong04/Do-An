import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../services/realtime_service.dart';
import '../widgets/app_notification.dart';
import 'admin_create_po_screen.dart';

import '../models/PurchaseOrderModel.dart';

class AdminPurchaseOrderTab extends StatefulWidget {
  const AdminPurchaseOrderTab({super.key});

  @override
  State<AdminPurchaseOrderTab> createState() => _AdminPurchaseOrderTabState();
}

class _AdminPurchaseOrderTabState extends State<AdminPurchaseOrderTab> {
  List<PurchaseOrderModel> _pos = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchPOs();
    
    // ⭐ LẮNG NGHE CẬP NHẬT REALTIME
    RealtimeService.inventoryUpdateStream.listen((_) {
      if (mounted && !_isLoading) {
        _fetchPOs();
      }
    });
  }

  Future<void> _fetchPOs() async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiService.get('/pos');
      if (res != null && res['success'] == true) {
        final List<dynamic> data = res['data'] ?? [];
        setState(() {
          _pos = data.map((e) => PurchaseOrderModel.fromJson(e)).toList();
        });
      }
    } catch (e) {
      print("Error fetching POs: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'completed': return Colors.green.shade600;
      case 'draft': return Colors.orange.shade700;
      case 'cancelled': return Colors.red.shade600;
      default: return Colors.blueGrey.shade400;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'completed': return "ĐÃ NHẬP KHO";
      case 'draft': return "PHIẾU NHÁP";
      case 'cancelled': return "ĐÃ HỦY";
      default: return status.toUpperCase();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "DANH SÁCH PHIẾU NHẬP HÀNG",
                  style: TextStyle(
                    color: Colors.blue.shade900, 
                    fontSize: 20, 
                    fontWeight: FontWeight.bold, 
                    letterSpacing: 1.2
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const AdminCreatePOScreen()),
                    ).then((result) {
                      if (result == true) _fetchPOs();
                    });
                  },
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: const Text("TẠO PHIẾU MỚI", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Expanded(
              child: _isLoading
                  ? Center(child: CircularProgressIndicator(color: Colors.blue.shade700))
                  : _pos.isEmpty
                      ? Center(child: Text("Chưa có phiếu nhập hàng nào", style: TextStyle(color: Colors.blueGrey.shade400)))
                      : ListView.builder(
                          itemCount: _pos.length,
                          itemBuilder: (context, index) {
                            final po = _pos[index];
                            final status = po.status;
                            final statusColor = _getStatusColor(status);
                            return Container(
                              margin: const EdgeInsets.only(bottom: 16),
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.blueGrey.shade50),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.03),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: statusColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(Icons.receipt_long, color: statusColor, size: 28),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          po.poCode,
                                          style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold, fontSize: 16),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          "Nhà cung cấp: ${po.supplier}",
                                          style: TextStyle(color: Colors.blueGrey.shade700, fontWeight: FontWeight.w500),
                                        ),
                                        if (po.createdAt != null)
                                          Text(
                                            "Ngày tạo: ${DateFormat('dd/MM/yyyy HH:mm').format(po.createdAt!)}",
                                            style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 12),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(po.totalAmount),
                                        style: TextStyle(color: Colors.blueGrey.shade900, fontWeight: FontWeight.bold, fontSize: 16),
                                      ),
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: statusColor.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          _getStatusText(status),
                                          style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 12),
                                  IconButton(
                                    onPressed: () => _showPODetail(po),
                                    icon: Icon(Icons.chevron_right, color: Colors.blueGrey.shade300),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPODetail(PurchaseOrderModel po) {
    List<int> tempQuantities = po.items.map((e) => e.quantity).toList();
    List<List<String>> tempSerials = po.items.map((e) => List<String>.from(e.serials)).toList();
    bool isModified = false;
    bool isProcessing = false;

    showDialog(
      context: context,
      barrierDismissible: false, // Ngăn đóng dialog khi đang xử lý
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          double totalAmount = 0;
          for (int i = 0; i < po.items.length; i++) {
            totalAmount += tempQuantities[i] * po.items[i].importPrice;
          }

          // Hàm nội bộ để mở dialog nhập Serial trong detail
          void showSerialEditDialog(int index) {
            final qty = tempQuantities[index];
            final controllers = List.generate(qty, (i) {
              String initial = (tempSerials[index].length > i) ? tempSerials[index][i] : "";
              return TextEditingController(text: initial);
            });

            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                backgroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                title: Text("Nhập $qty mã Serial", style: TextStyle(color: Colors.blue.shade900, fontWeight: FontWeight.bold)),
                content: SizedBox(
                  width: 400,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.6),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: qty,
                      itemBuilder: (context, i) => Padding(
                        padding: const EdgeInsets.only(bottom: 12.0),
                        child: TextField(
                          controller: controllers[i],
                          style: TextStyle(color: Colors.blueGrey.shade900),
                          decoration: InputDecoration(
                            labelText: "Serial ${i + 1}",
                            labelStyle: TextStyle(color: Colors.blueGrey.shade400),
                            enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.blueGrey.shade100)),
                            focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Colors.blue.shade700, width: 2)),
                            filled: true,
                            fillColor: Colors.blueGrey.shade50.withOpacity(0.3),
                          ),
                          textCapitalization: TextCapitalization.characters,
                        ),
                      ),
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context), 
                    child: Text("HỦY", style: TextStyle(color: Colors.blueGrey.shade400, fontWeight: FontWeight.bold))
                  ),
                  ElevatedButton(
                    onPressed: () {
                      setDialogState(() {
                        tempSerials[index] = controllers.map((c) => c.text.trim().toUpperCase()).where((s) => s.isNotEmpty).toList();
                        isModified = true;
                      });
                      Navigator.pop(context);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade700,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text("XÁC NHẬN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          }

          return AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Icon(Icons.receipt_long, color: Colors.blue.shade700),
                const SizedBox(width: 12),
                Text("Phiếu: ${po.poCode}", style: TextStyle(color: Colors.blue.shade900, fontWeight: FontWeight.bold, fontSize: 20)),
                const Spacer(),
                if (isProcessing)
                  SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.blue.shade700)),
              ],
            ),
            content: SizedBox(
              width: 550,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildDetailRow("Nhà cung cấp:", po.supplier),
                    _buildDetailRow("Trạng thái:", _getStatusText(po.status), color: _getStatusColor(po.status)),
                    _buildDetailRow("Người tạo:", po.createdBy?['username'] ?? "N/A"),
                    _buildDetailRow("Ngày tạo:", _formatDate(po.createdAt)),
                    if (po.confirmedAt != null)
                      _buildDetailRow("Ngày xác nhận:", _formatDate(po.confirmedAt)),
                    _buildDetailRow("Ghi chú:", po.note ?? "Không có ghi chú"),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16.0),
                      child: Divider(color: Colors.black12),
                    ),
                    Text(
                      "DANH SÁCH SẢN PHẨM", 
                      style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.1)
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(po.items.length, (index) {
                      final item = po.items[index];
                      final variant = item.variant;
                      final hasSerial = variant?.hasSerial ?? false;
                      final currentSerials = tempSerials[index];
                      final isSerialValid = !hasSerial || currentSerials.length == tempQuantities[index];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSerialValid ? Colors.blueGrey.shade50.withOpacity(0.3) : Colors.red.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: isSerialValid ? Colors.blueGrey.shade100 : Colors.red.shade200),
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        variant?.product?.productname ?? "Sản phẩm không tên", 
                                        style: TextStyle(color: Colors.blueGrey.shade900, fontWeight: FontWeight.bold, fontSize: 15)
                                      ),
                                      Text("SKU: ${variant?.sku ?? 'N/A'}", style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 12)),
                                    ],
                                  ),
                                ),
                                if (po.status == 'draft')
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        icon: Icon(Icons.remove_circle_outline, color: Colors.blueGrey.shade400, size: 24),
                                        onPressed: isProcessing || tempQuantities[index] <= 1 ? null : () {
                                          setDialogState(() {
                                            tempQuantities[index]--;
                                            if (tempSerials[index].length > tempQuantities[index]) {
                                              tempSerials[index] = tempSerials[index].sublist(0, tempQuantities[index]);
                                            }
                                            isModified = true;
                                          });
                                        },
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: Colors.blueGrey.shade100),
                                        ),
                                        child: Text(
                                          "${tempQuantities[index]}", 
                                          style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold, fontSize: 16)
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        icon: Icon(Icons.add_circle_outline, color: Colors.blueGrey.shade400, size: 24),
                                        onPressed: isProcessing ? null : () {
                                          setDialogState(() {
                                            tempQuantities[index]++;
                                            isModified = true;
                                          });
                                        },
                                      ),
                                    ],
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(6)),
                                    child: Text("x${item.quantity}", style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold)),
                                  ),
                                const SizedBox(width: 12),
                                Text(
                                  "${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(item.importPrice)}", 
                                  style: TextStyle(color: Colors.blueGrey.shade700, fontSize: 13, fontWeight: FontWeight.w500)
                                ),
                              ],
                            ),
                            if (hasSerial)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: Row(
                                  children: [
                                    Icon(Icons.qr_code, size: 14, color: isSerialValid ? Colors.orange.shade700 : Colors.red.shade700),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        currentSerials.isEmpty ? "Chưa có Serial" : "Serial: ${currentSerials.join(', ')}",
                                        style: TextStyle(
                                          color: isSerialValid ? Colors.orange.shade800 : Colors.red.shade800, 
                                          fontSize: 11, 
                                          fontStyle: FontStyle.italic,
                                          fontWeight: FontWeight.w500
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (po.status == 'draft')
                                      TextButton(
                                        onPressed: isProcessing ? null : () => showSerialEditDialog(index),
                                        style: TextButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                          minimumSize: Size.zero,
                                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                          backgroundColor: Colors.blue.shade50,
                                        ),
                                        child: Text(
                                          isSerialValid ? "SỬA" : "NHẬP MÃ", 
                                          style: TextStyle(fontSize: 11, color: Colors.blue.shade700, fontWeight: FontWeight.bold)
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      );
                    }),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16.0),
                      child: Divider(color: Colors.black12),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("TỔNG TIỀN THANH TOÁN:", style: TextStyle(color: Colors.blueGrey.shade700, fontWeight: FontWeight.bold)),
                        Text(
                          NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(totalAmount),
                          style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold, fontSize: 22),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            actions: [
              TextButton(
                onPressed: isProcessing ? null : () => Navigator.pop(context),
                child: Text("ĐÓNG", style: TextStyle(color: Colors.blueGrey.shade400, fontWeight: FontWeight.bold)),
              ),
              if (po.status == 'draft' && isModified)
                ElevatedButton(
                  onPressed: isProcessing ? null : () {
                    for (int i = 0; i < po.items.length; i++) {
                      if ((po.items[i].variant?.hasSerial ?? true) && tempSerials[i].length != tempQuantities[i]) {
                        AppNotificationService.show("Vui lòng nhập đủ Serial cho sản phẩm ${po.items[i].variant?.sku}", type: AppNotificationType.warning);
                        return;
                      }
                    }

                    setDialogState(() => isProcessing = true);
                    final List<Map<String, dynamic>> updatedItems = [];
                    for (int i = 0; i < po.items.length; i++) {
                      updatedItems.add({
                        "variant": po.items[i].variant?.id,
                        "quantity": tempQuantities[i],
                        "importPrice": po.items[i].importPrice,
                        "serials": tempSerials[i],
                      });
                    }

                    ApiService.put("/pos/${po.id}", data: {"items": updatedItems}).then((res) {
                      if (res != null && res['success'] == true) {
                        _fetchPOs();
                        AppNotificationService.show("Đã cập nhật phiếu nhập", type: AppNotificationType.success);
                        if (context.mounted) Navigator.pop(context);
                      } else {
                        AppNotificationService.show(res?['message'] ?? "Lỗi cập nhật", type: AppNotificationType.error);
                        setDialogState(() => isProcessing = false);
                      }
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text("LƯU THAY ĐỔI", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              if (po.status == 'draft' && !isModified)
                ElevatedButton(
                  onPressed: isProcessing ? null : () {
                    setDialogState(() => isProcessing = true);
                    ApiService.post("/pos/${po.id}/confirm", data: {}).then((res) {
                      if (res != null && res['success'] == true) {
                        AppNotificationService.show("Xác nhận nhập kho thành công!", type: AppNotificationType.success);
                        _fetchPOs();
                        if (context.mounted) Navigator.pop(context);
                      } else {
                        AppNotificationService.show(res?['message'] ?? "Lỗi khi xác nhận kho", type: AppNotificationType.error);
                        setDialogState(() => isProcessing = false);
                      }
                    }).catchError((e) {
                      AppNotificationService.show("Lỗi: $e", type: AppNotificationType.error);
                      setDialogState(() => isProcessing = false);
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade600,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text("XÁC NHẬN NHẬP KHO", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
            ],
          );
        }
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(label, style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 14, fontWeight: FontWeight.w500))),
          Expanded(child: Text(value, style: TextStyle(color: color ?? Colors.blueGrey.shade800, fontSize: 14, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  String _formatDate(dynamic date) {
    if (date == null) return "N/A";
    if (date is DateTime) return DateFormat('dd/MM/yyyy HH:mm').format(date);
    try {
      return DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(date.toString()));
    } catch (e) {
      return "N/A";
    }
  }

  Future<void> _confirmPO(String id) async {
    try {
      // 🟢 FIX: Thêm {} vào data để đảm bảo backend nhận được body rỗng (tránh lỗi một số cấu hình server)
      final res = await ApiService.post("/pos/$id/confirm", data: {});
      if (res != null && res['success'] == true) {
        AppNotificationService.show("Xác nhận nhập kho thành công!", type: AppNotificationType.success);
        _fetchPOs();
      } else {
        AppNotificationService.show(res?['message'] ?? "Lỗi khi xác nhận kho", type: AppNotificationType.error);
      }
    } catch (e) {
      AppNotificationService.show("Lỗi: $e", type: AppNotificationType.error);
    }
  }
}
