import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../services/realtime_service.dart';
import '../widgets/app_notification.dart';

class AdminOrderTab extends StatefulWidget {
  const AdminOrderTab({super.key});

  @override
  State<AdminOrderTab> createState() => _AdminOrderTabState();
}

class _AdminOrderTabState extends State<AdminOrderTab> {
  bool isLoading = true;
  List<dynamic> orders = [];
  final Map<String, String> _staffNameCache = {};
  final Set<String> _fetchingStaffIds = {};
  
  // Mapping trạng thái sang Tiếng Việt
  final Map<String, String> statusMap = {
    "pending": "Chờ xác nhận",
    "confirmed": "Đã xác nhận (Xuất kho)",
    "preparing": "Đang chuẩn bị",
    "shipping": "Đang giao hàng",
    "delivered": "Đã giao",    
    "cancelled": "Đã hủy",
    "failed": "Thất bại"
  };

  @override
  void initState() {
    super.initState();
    _fetchOrders();
    
    // Lắng nghe đơn hàng mới để tự động cập nhật danh sách
    RealtimeService.adminNewOrderStream.listen((_) {
      if (mounted) {
        _fetchOrders();
      }
    });
  }

  // --- HÀM XỬ LÝ ẢNH CHUẨN ---
  String _processImageUrl(dynamic rawImage) {
    if (rawImage == null) return "";
    
    String img = rawImage.toString();

    // 1. Fix lỗi undefined
    if (img.contains("undefined")) {
      img = img.replaceFirst("undefined", "");
    }
    
    if (img.isEmpty) return "";

    // 2. Link online
    if (img.startsWith("http")) {
      return img;
    }
    
    // 3. Link local (Sử dụng ApiService.imageUrl trực tiếp)
    String cleanPath = img.startsWith('/') ? img : '/$img';
    return "${ApiService.imageUrl}$cleanPath";
  }

  // --- 1. LẤY DANH SÁCH ĐƠN HÀNG ---
  Future<void> _fetchStaffName(String id) async {
    if (id.isEmpty || _fetchingStaffIds.contains(id) || _staffNameCache.containsKey(id)) return;
    _fetchingStaffIds.add(id);
    try {
      final res = await ApiService.get("/users/$id");
      String? name;
      if (res is Map) {
        name = (res['username'] ?? res['name'] ?? res['fullName'] ?? (res['user'] is Map ? (res['user']['username'] ?? res['user']['name'] ?? res['user']['fullName']) : null))?.toString();
      }
      if (name != null && name.isNotEmpty) {
        _staffNameCache[id] = name;
        if (mounted) setState(() {});
      }
    } catch (_) {
    } finally {
      _fetchingStaffIds.remove(id);
    }
  }

  Future<void> _fetchOrders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");
      final apiUrl = '${ApiService.baseUrl}/order/admin'; 
      final res = await http.get(
        Uri.parse("$apiUrl/all"),
        headers: {
          "Content-Type": "application/json",
          if (token != null && token.isNotEmpty) "Authorization": "Bearer $token"
        },
      );

      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        if (mounted) {
          setState(() {
            orders = body['data'] ?? [];
            isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => isLoading = false);
      }
    } catch (e) {
      print("Lỗi kết nối: $e");
      if (mounted) setState(() => isLoading = false);
    }
  }

  // --- 2. CẬP NHẬT TRẠNG THÁI ---
  Future<void> _updateStatus(String orderId, String newStatus) async {
    // Nếu chuyển sang xác nhận, hỏi khách cho chắc vì nó trừ kho
    if (newStatus == "confirmed") {
      bool? confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700, size: 28),
              const SizedBox(width: 12),
              const Text("Xác nhận xuất kho?", style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
            ],
          ),
          content: const Text(
            "Hành động này sẽ tự động trừ tồn kho và gán mã Serial (nếu có) cho đơn hàng. Bạn có chắc chắn?",
            style: TextStyle(color: Color(0xFF64748B)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false), 
              child: Text("Hủy", style: TextStyle(color: Colors.grey.shade600))
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade700,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text("Xác nhận", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");
      final apiUrl = '${ApiService.baseUrl}/order/admin'; 
      final role = prefs.getString('user_role') ?? 'buyer';

      final res = await http.put(
        Uri.parse("$apiUrl/$orderId/status"),
        headers: {
          "Content-Type": "application/json",
          if (token != null && token.isNotEmpty) "Authorization": "Bearer $token",
        },
        body: jsonEncode({
          "status": newStatus, 
          "createdBy": role == 'admin' ? 'Admin' : (role == 'staff' ? 'Staff' : 'User')
        }),
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        AppNotificationService.show(data['message'] ?? "Đã chuyển sang: ${statusMap[newStatus]}", type: AppNotificationType.success);
        if (newStatus == "confirmed") {
          if (role == 'admin' || role == 'staff') {
            await _createOutboundFromOrder(orderId);
          } else {
            AppNotificationService.show("Đơn đã xác nhận. Quyền hiện tại không tự tạo phiếu xuất kho.", type: AppNotificationType.info);
          }
        }
        _fetchOrders(); 
      } else {
        final data = jsonDecode(res.body);
        AppNotificationService.show(data['message'] ?? "Lỗi cập nhật", type: AppNotificationType.error);
      }
    } catch (e) {
      AppNotificationService.show("Lỗi kết nối", type: AppNotificationType.error);
    }
  }

  Future<void> _createOutboundFromOrder(String orderId) async {
    try {
      final order = orders.firstWhere((o) => (o['_id']?.toString() ?? '') == orderId, orElse: () => null);
      if (order == null) return;
      final items = (order['items'] as List?) ?? [];
      final List<Map<String, dynamic>> outItems = [];
      for (final it in items) {
        final String? variantId = it['variant']?.toString() ?? it['variantId']?.toString() ?? it['productVariant']?.toString();
        final int qty = (it['quantity'] is num) ? (it['quantity'] as num).toInt() : int.tryParse(it['quantity']?.toString() ?? '0') ?? 0;
        final List<String> serials = (it['serials'] is List) ? List<String>.from(it['serials']) : <String>[];
        if (variantId != null && variantId.isNotEmpty && qty > 0) {
          outItems.add({
            "variant": variantId,
            "quantity": qty,
            "serials": serials,
          });
        }
      }
      if (outItems.isEmpty) return;
      final shortId = orderId.length >= 6 ? orderId.substring(0, 6).toUpperCase() : orderId.toUpperCase();
      final body = {
        "type": "sale",
        "reason": "Xuất kho tự động cho đơn hàng",
        "note": "Xuất kho tự động cho đơn hàng ORD-$shortId",
        "referenceId": orderId,
        "referenceCode": "ORD-$shortId",
        "items": outItems,
      };
      final res = await ApiService.post('/outbounds', data: body);
      if (res != null && res['success'] == true && res['data'] != null) {
        final String outId = res['data']['_id']?.toString() ?? '';
        if (outId.isNotEmpty) {
          final confirmRes = await ApiService.post('/outbounds/$outId/confirm', data: {});
          if (confirmRes != null && confirmRes['success'] == true) {
            AppNotificationService.show("Đã tạo và xác nhận phiếu xuất kho", type: AppNotificationType.success);
          } else {
            AppNotificationService.show(confirmRes?['message'] ?? "Đã tạo phiếu nháp. Vào tab Xuất kho để xác nhận.", type: AppNotificationType.info);
          }
        } else {
          AppNotificationService.show("Không lấy được mã phiếu xuất kho", type: AppNotificationType.error);
        }
      } else {
        AppNotificationService.show(res?['message'] ?? "Tạo phiếu xuất kho thất bại", type: AppNotificationType.error);
      }
    } catch (e) {
      AppNotificationService.show("Lỗi tạo phiếu xuất kho", type: AppNotificationType.error);
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case "pending": return Colors.orange;
      case "confirmed": return Colors.blue;
      case "preparing": return Colors.blue;
      case "shipping": return Colors.purple;
      case "completed": 
      case "delivered": return Colors.green;
      case "cancelled": return Colors.grey;
      case "failed": return Colors.red;
      default: return Colors.white;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: isLoading
          ? Center(child: CircularProgressIndicator(color: Colors.blue.shade700))
          : orders.isEmpty 
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.assignment_outlined, size: 80, color: Colors.blue.shade100),
                      const SizedBox(height: 16),
                      const Text("Chưa có đơn hàng nào", style: TextStyle(color: Color(0xFF64748B))),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    final status = order['status'] ?? "pending";
                    final isPickup = order['shippingMethod'] == "pickup";
                    final items = (order['items'] as List?) ?? [];
                    final idStr = (order['_id']?.toString() ?? '').trim();
                    final shortId = idStr.isEmpty ? 'UNKNOWN' : (idStr.length >= 6 ? idStr.substring(0, 6).toUpperCase() : idStr.toUpperCase());

                    return Container(
                      margin: const EdgeInsets.only(bottom: 20),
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
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // --- HEADER: Mã đơn + Dropdown Status ---
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "#$shortId", 
                                      style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold, fontSize: 16)
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      order['createdAt'] != null
                                          ? DateFormat('dd/MM/yyyy HH:mm').format(DateTime.parse(order['createdAt']))
                                          : "---",
                                      style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 11),
                                    ),
                                    if (() {
                                      final hb = order['handledBy'];
                                      if (hb is Map) {
                                        final n = hb['username']?.toString() ?? '';
                                        return n.isNotEmpty;
                                      }
                                      if (hb is String) return hb.trim().isNotEmpty;
                                      return false;
                                    }()) ...[
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(Icons.person_outline, size: 10, color: Colors.blue.shade300),
                                          const SizedBox(width: 4),
                                          Text(
                                            () {
                                              final hb = order['handledBy'];
                                              if (hb is Map) {
                                                final n = hb['username']?.toString() ?? 'N/A';
                                                return "Xử lý bởi: $n";
                                              } else if (hb is String && hb.isNotEmpty) {
                                                final cached = _staffNameCache[hb];
                                                if (cached == null) {
                                                  WidgetsBinding.instance.addPostFrameCallback((_) => _fetchStaffName(hb));
                                                  return "Xử lý bởi: ...";
                                                }
                                                return "Xử lý bởi: $cached";
                                              }
                                              return "Xử lý bởi: N/A";
                                            }(),
                                            style: TextStyle(color: Colors.blue.shade700, fontSize: 10, fontWeight: FontWeight.bold),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                                _buildStatusDropdown(idStr, status),
                              ],
                            ),
                            
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Divider(color: Colors.black12, height: 1),
                            ),
                            
                            // --- THÔNG TIN KHÁCH HÀNG ---
                            _buildInfoRow(Icons.person_outline, "${order['customerName']}", const Color(0xFF1E293B)),
                            const SizedBox(height: 8),
                            _buildInfoRow(Icons.phone_outlined, "${order['customerPhone']}", const Color(0xFF64748B)),
                            const SizedBox(height: 8),

                            // --- THÔNG TIN GIAO NHẬN ---
                            if (isPickup) 
                              Container(
                                margin: const EdgeInsets.only(top: 8, bottom: 8),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.orange.shade50, 
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.orange.shade100)
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(children: [
                                      Icon(Icons.store_outlined, color: Colors.orange.shade800, size: 16),
                                      const SizedBox(width: 8),
                                      Text("NHẬN TẠI CỬA HÀNG", style: TextStyle(color: Colors.orange.shade800, fontWeight: FontWeight.bold, fontSize: 11)),
                                    ]),
                                    const SizedBox(height: 6),
                                    Text(order['pickupStore'] ?? "", style: const TextStyle(color: Color(0xFF1E293B), fontSize: 13, fontWeight: FontWeight.w500)),
                                    const SizedBox(height: 4),
                                    Text("Hẹn: ${order['pickupDate'] ?? '---'}", style: const TextStyle(color: Color(0xFF64748B), fontSize: 12, fontStyle: FontStyle.italic)),
                                  ],
                                ),
                              )
                            else
                              _buildInfoRow(Icons.local_shipping_outlined, "Giao đến: ${order['deliveryAddress'] ?? 'N/A'}", const Color(0xFF64748B)),
                            
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Divider(color: Colors.black12, height: 1),
                            ),

                            // --- DANH SÁCH SẢN PHẨM (EXPANSION TILE) ---
                            Theme(
                              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                              child: ExpansionTile(
                                tilePadding: EdgeInsets.zero,
                                collapsedIconColor: Colors.blue.shade300,
                                iconColor: Colors.blue.shade700,
                                title: Text(
                                  "Chi tiết ${items.length} sản phẩm",
                                  style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                children: items.map<Widget>((item) => _buildProductItem(item)).toList(),
                              ),
                            ),

                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Divider(color: Colors.black12, height: 1),
                            ),
                            
                            // --- TỔNG TIỀN ---
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("Tổng thanh toán:", style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w500)),
                                Text(
                                  NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(order['totalAmount'] ?? 0),
                                  style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold, fontSize: 20),
                                ),
                              ],
                            ),
                            
                            // Hiển thị phương thức thanh toán
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Icon(Icons.payment_outlined, size: 14, color: Colors.blueGrey.shade300),
                                const SizedBox(width: 6),
                                Text(
                                  order['paymentMethod'] == 'cod' ? "Thanh toán khi nhận (COD)" : 
                                  (order['paymentMethod'] == 'pickup_pay' ? "Thanh toán tại quầy" : "Chuyển khoản"),
                                  style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 12),
                                ),
                              ],
                            )
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  // --- Widget Con: Dòng thông tin sản phẩm (ĐÃ SỬA ẢNH) ---
  Widget _buildProductItem(dynamic item) {
    final imageUrl = _processImageUrl(item['productImage']);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.black12, width: 0.5))
      ),
      child: Row(
        children: [
          // Ảnh sản phẩm
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              width: 56, 
              height: 56,
              color: const Color(0xFFF8FAFC),
              child: imageUrl.isNotEmpty
                  ? Image.network(
                      imageUrl, 
                      fit: BoxFit.cover,
                      errorBuilder: (c,e,s) => const Icon(Icons.broken_image, color: Colors.black12, size: 24)
                    )
                  : const Icon(Icons.image_not_supported, color: Colors.black12, size: 24),
            ),
          ),
          const SizedBox(width: 16),
          
          // Tên + Màu sắc
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item['productName'] ?? "Sản phẩm", style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                if (item['color'] != null) 
                  Text("Phân loại: ${item['color']}", style: TextStyle(color: Colors.blue.shade700, fontSize: 12, fontWeight: FontWeight.w500)),
                
                // Hiển thị Serials nếu có
                if (item['serials'] != null && (item['serials'] as List).isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Wrap(
                      spacing: 6,
                      children: (item['serials'] as List).map<Widget>((s) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.blue.shade100, width: 0.5)
                        ),
                        child: Text(s.toString(), style: TextStyle(color: Colors.blue.shade800, fontSize: 10, fontWeight: FontWeight.bold)),
                      )).toList(),
                    ),
                  ),
              ],
            ),
          ),
          
          // Giá x Số lượng
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text("x${item['quantity']}", style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 13, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(
                "${NumberFormat.currency(locale: 'vi_VN', symbol: '').format(item['price'])}đ",
                style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold, fontSize: 14),
              ),
            ],
          )
        ],
      ),
    );
  }

  // --- Widget Con: Dropdown Status ---
  Widget _buildStatusDropdown(String id, String currentStatus) {
    if (!statusMap.containsKey(currentStatus)) currentStatus = "pending";

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: _getStatusColor(currentStatus).withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _getStatusColor(currentStatus).withOpacity(0.3), width: 1.5),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: currentStatus,
          dropdownColor: Colors.white,
          icon: Icon(Icons.keyboard_arrow_down, color: _getStatusColor(currentStatus), size: 18),
          style: TextStyle(color: _getStatusColor(currentStatus), fontWeight: FontWeight.bold, fontSize: 12),
          items: statusMap.entries.map((entry) {
            return DropdownMenuItem(
              value: entry.key, 
              child: Text(entry.value, style: const TextStyle(color: Color(0xFF1E293B)))
            );
          }).toList(),
          onChanged: (val) {
            if (val != null && val != currentStatus) {
              _updateStatus(id, val);
            }
          },
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: Colors.blue.shade300),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: TextStyle(color: color, fontSize: 14), maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}
