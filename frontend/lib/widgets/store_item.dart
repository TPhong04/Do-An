import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class StoreItem extends StatelessWidget {
  final String name;
  final String address;
  final String phone;
  final String imageUrl;
  final String mapLink;

  const StoreItem({
    super.key,
    required this.name,
    required this.address,
    required this.phone,
    required this.imageUrl,
    required this.mapLink,
  });

  // Hàm mở bản đồ
  Future<void> _openMap() async {
    final Uri url = Uri.parse(mapLink);
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw Exception('Không thể mở map $url');
      }
    } catch (e) {
      print("Lỗi mở map: $e");
    }
  }

  // Hàm gọi điện thoại
  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber.replaceAll(' ', ''), // Xóa khoảng trắng trong sđt
    );
    try {
      await launchUrl(launchUri);
    } catch (e) {
      print("Lỗi gọi điện: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    // Logic: Nếu link ảnh bắt đầu bằng http thì tải online, không thì tải từ assets
    Widget imageWidget;
    if (imageUrl.startsWith('http')) {
      imageWidget = Image.network(
        imageUrl,
        width: 120,
        height: 120,
        fit: BoxFit.cover,
        errorBuilder: (ctx, _, __) => Container(
          width: 120, height: 120, color: Colors.grey[200],
          child: const Icon(Icons.broken_image, size: 50, color: Colors.grey),
        ),
      );
    } else {
      imageWidget = Image.asset(
        imageUrl,
        width: 120,
        height: 120,
        fit: BoxFit.cover,
        errorBuilder: (ctx, _, __) => Container(
          width: 120, height: 120, color: Colors.grey[200],
          child: const Icon(Icons.image_not_supported, size: 50, color: Colors.grey),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        // Đổ bóng nhẹ cho đẹp
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Ảnh cửa hàng (Full Width)
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: SizedBox(
              width: double.infinity,
              height: 220, // Tăng chiều cao ảnh để nhìn bao quát hơn
              child: imageWidget,
            ),
          ),
          
          // 2. Thông tin chi tiết (Bên dưới)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 16, 
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  
                  // Địa chỉ
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.location_on, size: 16, color: Colors.red),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            address, 
                            style: const TextStyle(fontSize: 13, color: Colors.black54),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Số điện thoại (Bấm vào để gọi)
                  InkWell(
                    onTap: () => _makePhoneCall(phone),
                    child: Row(
                      children: [
                        const Icon(Icons.phone, size: 16, color: Colors.green),
                        const SizedBox(width: 4),
                        Text(
                          phone, 
                        style: TextStyle(
                            fontSize: 14, 
                            fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.secondary
                          )
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Nút Chỉ đường
                  SizedBox(
                    height: 35,
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _openMap,
                      icon: const Icon(Icons.map, size: 16, color: Colors.white),
                      label: const Text("Chỉ đường", style: TextStyle(fontSize: 12)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
}
