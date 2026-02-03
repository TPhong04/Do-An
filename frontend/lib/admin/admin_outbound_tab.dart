import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';
import '../services/realtime_service.dart';
import '../widgets/app_notification.dart';
import '../models/OutboundOrderModel.dart';
import 'admin_create_outbound_screen.dart';
import '../services/outbound_service.dart';

class AdminOutboundTab extends StatefulWidget {
  const AdminOutboundTab({super.key});

  @override
  State<AdminOutboundTab> createState() => _AdminOutboundTabState();
}

class _AdminOutboundTabState extends State<AdminOutboundTab> {
  List<OutboundOrderModel> _outbounds = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchOutbounds();
    
    // ⭐ LẮNG NGHE CẬP NHẬT REALTIME
    RealtimeService.inventoryUpdateStream.listen((_) {
      if (mounted && !_isLoading) {
        _fetchOutbounds();
      }
    });
  }

  Future<void> _fetchOutbounds() async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiService.get('/outbounds');
      if (res != null && res['success'] == true) {
        final List<dynamic> data = res['data'] ?? [];
        setState(() {
          _outbounds = data.map((e) => OutboundOrderModel.fromJson(e)).toList();
        });
      }
    } catch (e) {
      print("Error fetching outbounds: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _confirmOutbound(String id) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text("Xác nhận xuất kho?", style: TextStyle(color: Colors.blue.shade900, fontWeight: FontWeight.bold)),
        content: Text("Hành động này sẽ trừ tồn kho và cập nhật Serial. Bạn có chắc chắn?", style: TextStyle(color: Colors.blueGrey.shade700)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false), 
            child: Text("Hủy", style: TextStyle(color: Colors.blueGrey.shade400, fontWeight: FontWeight.bold))
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade700,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text("Xác nhận", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final res = await ApiService.post('/outbounds/$id/confirm', data: {});
      if (res != null && res['success'] == true) {
        AppNotificationService.show("Xác nhận xuất kho thành công", type: AppNotificationType.success);
        _fetchOutbounds();
      } else {
        AppNotificationService.show(res?['message'] ?? "Lỗi xác nhận", type: AppNotificationType.error);
      }
    } catch (e) {
      AppNotificationService.show("Lỗi kết nối", type: AppNotificationType.error);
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

  String _getTypeText(String type) {
    switch (type) {
      case 'sale': return "BÁN HÀNG";
      case 'return': return "TRẢ NCC";
      case 'adjustment': return "CÂN BẰNG";
      default: return "KHÁC";
    }
  }

  Future<void> _downloadOutbound(String id, String format, {String? outCode}) async {
    final safeCode = (outCode ?? 'PXK').replaceAll(' ', '_');
    final fileName = format == 'pdf' ? 'PXK_$safeCode.pdf' : 'PXK_$safeCode.xlsx';
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(child: CircularProgressIndicator(color: Colors.blue.shade700)),
    );
    try {
      await OutboundService.downloadOutboundDetail(id: id, format: format, fileName: fileName);
      AppNotificationService.show("Tải file thành công", type: AppNotificationType.success);
    } catch (_) {
      AppNotificationService.show("Lỗi tải file", type: AppNotificationType.error);
    } finally {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }

  Future<void> _downloadAll(String format) async {
    if (_outbounds.isEmpty) return;
    final ids = _outbounds.map((e) => e.id).where((id) => id.isNotEmpty).join(',');
    final monthText = DateFormat('yyyyMM').format(DateTime.now());
    final fileName = format == 'pdf' ? 'Bao_Cao_Kho_$monthText.pdf' : 'Bao_Cao_Kho_$monthText.xlsx';
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Center(child: CircularProgressIndicator(color: Colors.blue.shade700)),
    );
    try {
      await OutboundService.downloadOutboundList(format: format, idsCsv: ids, fileName: fileName);
      AppNotificationService.show("Tải file thành công", type: AppNotificationType.success);
    } catch (_) {
      AppNotificationService.show("Lỗi tải file", type: AppNotificationType.error);
    } finally {
      Navigator.of(context, rootNavigator: true).pop();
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
                  "DANH SÁCH PHIẾU XUẤT KHO",
                  style: TextStyle(
                    color: Colors.blue.shade900, 
                    fontSize: 20, 
                    fontWeight: FontWeight.bold, 
                    letterSpacing: 1.2
                  ),
                ),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const AdminCreateOutboundScreen()),
                        ).then((result) {
                          if (result == true) _fetchOutbounds();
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
                    const SizedBox(width: 12),
                    OutlinedButton.icon(
                      onPressed: () => _downloadAll('pdf'),
                      icon: const Icon(Icons.picture_as_pdf, color: Color(0xFFEF4444), size: 18),
                      label: const Text("XUẤT TOÀN BỘ PDF", style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFEF4444)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () => _downloadAll('excel'),
                      icon: const Icon(Icons.table_view, color: Color(0xFF0EA5E9), size: 18),
                      label: const Text("XUẤT TOÀN BỘ EXCEL", style: TextStyle(color: Color(0xFF0EA5E9), fontWeight: FontWeight.bold)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFF0EA5E9)),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            Expanded(
              child: _isLoading
                  ? Center(child: CircularProgressIndicator(color: Colors.blue.shade700))
                  : _outbounds.isEmpty
                      ? Center(child: Text("Chưa có phiếu xuất kho nào", style: TextStyle(color: Colors.blueGrey.shade400)))
                      : ListView.builder(
                          itemCount: _outbounds.length,
                          itemBuilder: (context, index) {
                            final out = _outbounds[index];
                            final statusColor = _getStatusColor(out.status);
                            return Container(
                              margin: const EdgeInsets.only(bottom: 16),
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
                              child: Theme(
                                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                                child: ExpansionTile(
                                  leading: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: statusColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      out.status.toUpperCase(),
                                      style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  title: Text(
                                    out.outCode,
                                    style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                  subtitle: Text(
                                    "${_getTypeText(out.type)} • ${out.createdAt != null ? DateFormat('dd/MM/yyyy HH:mm').format(out.createdAt!) : ''}",
                                    style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 12),
                                  ),
                                  trailing: out.status == 'draft'
                                      ? ElevatedButton(
                                          onPressed: () => _confirmOutbound(out.id),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.green.shade600, 
                                            padding: const EdgeInsets.symmetric(horizontal: 12),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                          ),
                                          child: const Text("XÁC NHẬN", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                        )
                                      : const Icon(Icons.expand_more, color: Colors.blueGrey),
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                      child: Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: Colors.blueGrey.shade50.withOpacity(0.5),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            if (out.referenceCode != null)
                                              Padding(
                                                padding: const EdgeInsets.only(bottom: 12.0),
                                                child: Row(
                                                  children: [
                                                    Text("Tham chiếu: ", style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 13)),
                                                    Text(out.referenceCode!, style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold, fontSize: 13)),
                                                  ],
                                                ),
                                              ),

                                            // Hiển thị người tạo và thời gian xác nhận
                                            Padding(
                                              padding: const EdgeInsets.only(bottom: 12.0),
                                              child: Column(
                                                children: [
                                                  Row(
                                                    children: [
                                                      Icon(Icons.person_outline, size: 14, color: Colors.blueGrey.shade400),
                                                      const SizedBox(width: 8),
                                                      Text("Người tạo: ", style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 13)),
                                                      Text(out.createdBy ?? "N/A", style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.w500, fontSize: 13)),
                                                    ],
                                                  ),
                                                  if (out.confirmedAt != null) ...[
                                                    const SizedBox(height: 6),
                                                    Row(
                                                      children: [
                                                        Icon(Icons.check_circle_outline, size: 14, color: Colors.green.shade400),
                                                        const SizedBox(width: 8),
                                                        Text("Xác nhận lúc: ", style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 13)),
                                                        Text(
                                                          DateFormat('dd/MM/yyyy HH:mm').format(out.confirmedAt!),
                                                          style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.w500, fontSize: 13)
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),

                                            Text(
                                              "DANH SÁCH MẶT HÀNG", 
                                              style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.1)
                                            ),
                                            const SizedBox(height: 8),
                                            ...out.items.map((item) => Padding(
                                              padding: const EdgeInsets.only(bottom: 8.0),
                                              child: Row(
                                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      "${item.productName ?? 'Sản phẩm'} (${item.sku ?? 'N/A'})",
                                                      style: TextStyle(color: Colors.blueGrey.shade800, fontSize: 14),
                                                    ),
                                                  ),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                                    decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(4)),
                                                    child: Text("x${item.quantity}", style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold, fontSize: 13)),
                                                  ),
                                                ],
                                              ),
                                            )),
                                            const SizedBox(height: 12),
                                            Row(
                                              children: [
                                                OutlinedButton.icon(
                                                  onPressed: () => _downloadOutbound(out.id, 'pdf', outCode: out.outCode),
                                                  icon: const Icon(Icons.picture_as_pdf, color: Color(0xFFEF4444), size: 18),
                                                  label: const Text("TẢI PDF", style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.bold)),
                                                  style: OutlinedButton.styleFrom(
                                                    side: const BorderSide(color: Color(0xFFEF4444)),
                                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                OutlinedButton.icon(
                                                  onPressed: () => _downloadOutbound(out.id, 'excel', outCode: out.outCode),
                                                  icon: const Icon(Icons.table_view, color: Color(0xFF0EA5E9), size: 18),
                                                  label: const Text("TẢI EXCEL", style: TextStyle(color: Color(0xFF0EA5E9), fontWeight: FontWeight.bold)),
                                                  style: OutlinedButton.styleFrom(
                                                    side: const BorderSide(color: Color(0xFF0EA5E9)),
                                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (out.note != null && out.note!.isNotEmpty)
                                              Padding(
                                                padding: const EdgeInsets.only(top: 12.0),
                                                child: Row(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Icon(Icons.note_alt_outlined, size: 14, color: Colors.blueGrey.shade300),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      child: Text(
                                                        "Ghi chú: ${out.note}", 
                                                        style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 12, fontStyle: FontStyle.italic)
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    )
                                  ],
                                ),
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
}
