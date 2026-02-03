import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'admin_edit_product.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../services/realtime_service.dart';
import '../widgets/app_notification.dart';


class AdminProductTab extends StatefulWidget {
  const AdminProductTab({super.key});

  @override
  State<AdminProductTab> createState() => _AdminProductTabState();
}

class _AdminProductTabState extends State<AdminProductTab> {
  List products = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchProducts();
    
    // ⭐ LẮNG NGHE CẬP NHẬT REALTIME
    RealtimeService.productUpdateStream.listen((_) => _onRealtimeUpdate());
    RealtimeService.inventoryUpdateStream.listen((_) => _onRealtimeUpdate());
  }

  void _onRealtimeUpdate() {
    if (mounted) {
      // Chỉ tự động nạp lại nếu không đang trong quá trình xóa hoặc tải
      if (!isLoading) {
        fetchProducts();
      }
    }
  }

  // Lấy danh sách sản phẩm
  Future<void> fetchProducts() async {
    setState(() => isLoading = true);
    
    try {
      final res = await ApiService.get('/products');
      if (res != null && res['success'] == true) {
        if (mounted) {
          setState(() {
            products = res['data'] ?? [];
          });
        }
      } else {
        throw Exception(res?['message'] ?? 'Failed to load products');
      }
    } catch (e) {
      print("Lỗi kết nối: $e");
      if (mounted) {
        AppNotificationService.show("Lỗi tải dữ liệu: $e", type: AppNotificationType.error);
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // Xóa sản phẩm với loading indicator + ApiService
  Future<void> deleteProduct(String id, int index) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700, size: 28),
            const SizedBox(width: 12),
            const Text("Xác nhận xóa", style: TextStyle(color: Color(0xFF1E293B), fontSize: 20, fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text(
          "Bạn có chắc muốn xóa sản phẩm này?\n\n⚠️ Lưu ý: Sản phẩm sẽ bị xóa vĩnh viễn!",
          style: TextStyle(color: Color(0xFF64748B), fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text("Hủy", style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Xóa", style: TextStyle(color: Colors.white, fontSize: 16)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        products[index]['_deleting'] = true;
      });

      try {
        final res = await ApiService.delete("/products/$id");

        if (res != null && res['success'] == true) {
          setState(() {
            products.removeAt(index);
          });

          if (mounted) {
            AppNotificationService.show("Đã xóa sản phẩm thành công", type: AppNotificationType.success, duration: const Duration(seconds: 2));
          }
        } else {
          throw Exception(res?['message'] ?? "Lỗi khi xóa sản phẩm");
        }
      } catch (e) {
        setState(() {
          products[index].remove('_deleting');
        });

        if (mounted) {
          AppNotificationService.show("Lỗi xóa sản phẩm: $e", type: AppNotificationType.error);
        }
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.blue.shade700,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("Thêm SP", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdminEditProduct()),
          ).then((_) => fetchProducts());
        },
      ),
      body: RefreshIndicator(
        color: Colors.blue.shade700,
        onRefresh: fetchProducts,
        child: isLoading
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Colors.blue.shade700),
                    const SizedBox(height: 16),
                    const Text("Đang tải sản phẩm...", style: TextStyle(color: Color(0xFF64748B))),
                  ],
                ),
              )
            : products.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inventory_2_outlined, size: 80, color: Colors.blue.shade100),
                        const SizedBox(height: 16),
                        const Text(
                          "Chưa có sản phẩm nào",
                          style: TextStyle(color: Color(0xFF64748B), fontSize: 18),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const AdminEditProduct()),
                            ).then((_) => fetchProducts());
                          },
                          icon: const Icon(Icons.add),
                          label: const Text("Thêm sản phẩm đầu tiên"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue.shade700,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(24),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final item = products[index];
                      final isDeleting = item['_deleting'] == true;

                      String imgUrl = "";
                      if (item['images'] != null && (item['images'] as List).isNotEmpty) {
                        imgUrl = item['images'][0];
                        if (!imgUrl.startsWith("http")) {
                          imgUrl = "${ApiService.imageUrl}$imgUrl";
                        }
                      }

                      String catName = item['category'] is Map 
                          ? item['category']['categoryname'] ?? "N/A"
                          : "N/A";
                      String brandName = item['brand'] is Map 
                          ? item['brand']['brandname'] ?? "N/A"
                          : "N/A";

                      return AnimatedOpacity(
                        opacity: isDeleting ? 0.5 : 1.0,
                        duration: const Duration(milliseconds: 300),
                        child: Container(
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
                            border: Border.all(
                              color: isDeleting 
                                  ? Colors.red.withOpacity(0.2)
                                  : Colors.blue.shade50,
                            ),
                          ),
                          child: Stack(
                            children: [
                              ListTile(
                                contentPadding: const EdgeInsets.all(16),
                                leading: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: imgUrl.isNotEmpty
                                      ? Image.network(
                                          imgUrl,
                                          width: 70,
                                          height: 70,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => Container(
                                            width: 70,
                                            height: 70,
                                            color: Colors.grey.shade100,
                                            child: const Icon(Icons.broken_image, color: Colors.grey),
                                          ),
                                        )
                                      : Container(
                                          width: 70,
                                          height: 70,
                                          decoration: BoxDecoration(
                                            color: Colors.blue.shade50,
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Icon(Icons.watch, color: Colors.blue.shade300, size: 35),
                                        ),
                                ),
                                title: Text(
                                  item['productname'] ?? "Không tên",
                                  style: const TextStyle(
                                    color: Color(0xFF1E293B),
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 8),
                                    Text(
                                      NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(item['basePrice'] ?? 0),
                                      style: TextStyle(
                                        color: Colors.blue.shade700,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    // 🟢 HIỂN THỊ TỔNG TỒN KHO VÀ TÓM TẮT PHIÊN BẢN
                                    Row(
                                      children: [
                                        Icon(Icons.inventory_2_outlined, color: Colors.blueGrey.shade300, size: 14),
                                        const SizedBox(width: 6),
                                        Text(
                                          "Tổng tồn: ${item['totalStock'] ?? 0}",
                                          style: TextStyle(color: Colors.orange.shade800, fontSize: 13, fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item['variantSummary'] ?? "Chưa có phiên bản",
                                      style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 12, fontStyle: FontStyle.italic),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.blue.shade50,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            "$brandName | $catName",
                                            style: TextStyle(color: Colors.blue.shade700, fontSize: 11, fontWeight: FontWeight.w500),
                                          ),
                                        ),
                                        if (item['availableColors'] != null && (item['availableColors'] as List).isNotEmpty) ...[
                                          const SizedBox(width: 12),
                                          Wrap(
                                            spacing: 6,
                                            children: (item['availableColors'] as List).map((c) {
                                              if (c is Map && c['hexCode'] != null) {
                                                String hex = c['hexCode'].toString().replaceAll('#', '');
                                                return Container(
                                                  width: 12,
                                                  height: 12,
                                                  decoration: BoxDecoration(
                                                    color: Color(int.parse("0xFF$hex")),
                                                    shape: BoxShape.circle,
                                                    border: Border.all(color: Colors.black12, width: 1),
                                                  ),
                                                );
                                              }
                                              return const SizedBox.shrink();
                                            }).toList(),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                                trailing: isDeleting
                                    ? SizedBox(
                                        width: 24,
                                        height: 24,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.red.shade600,
                                        ),
                                      )
                                    : Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: Icon(Icons.edit_rounded, color: Colors.blue.shade600),
                                            tooltip: "Sửa",
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (_) => AdminEditProduct(product: item),
                                                ),
                                              ).then((_) => fetchProducts());
                                            },
                                          ),
                                          IconButton(
                                            icon: Icon(Icons.delete_rounded, color: Colors.red.shade400),
                                            tooltip: "Xóa",
                                            onPressed: () { deleteProduct(item['_id'], index); },
                                          ),
                                        ],
                                      ),
                              ),
                              if (isDeleting)
                                Positioned.fill(
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.6),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Center(
                                      child: Text(
                                        "Đang xóa...",
                                        style: TextStyle(
                                          color: Colors.red.shade700,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
