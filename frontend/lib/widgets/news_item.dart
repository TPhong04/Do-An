import 'package:flutter/material.dart';
import 'package:webfeed/webfeed.dart';
import 'package:url_launcher/url_launcher.dart'; // Thư viện mở link

class NewsItem extends StatelessWidget {
  final RssItem item;

  const NewsItem({super.key, required this.item});

  // 1. Hàm tách link ảnh từ đoạn HTML mô tả
  String? _extractImage(String? description) {
    if (description == null) return null;
    // Tìm đoạn chứa src="...link ảnh..."
    RegExp exp = RegExp(r'src="([^"]+)"'); 
    var match = exp.firstMatch(description);
    return match?.group(1);
  }

  // 2. Hàm làm sạch đoạn mô tả (xóa thẻ HTML <br>, </a>...)
  String _cleanDescription(String? description) {
    if (description == null) return "";
    // Xóa thẻ img trước để không hiện code ảnh
    String temp = description.replaceAll(RegExp(r'<img[^>]*>'), '');
    // Xóa các thẻ html khác
    return temp.replaceAll(RegExp(r'<[^>]*>'), '').trim();
  }

  // 3. Hàm mở bài báo trên trình duyệt
  Future<void> _launchURL(String? urlString) async {
    if (urlString == null || urlString.isEmpty) return;
    
    final Uri url = Uri.parse(urlString);
    
    try {
      if (!await launchUrl(url, mode: LaunchMode.platformDefault)) {
        throw Exception('Không thể mở link $url');
      }
    } catch (e) {
      print("Lỗi mở link: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    String? imageUrl = _extractImage(item.description);
    String cleanDesc = _cleanDescription(item.description);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            _launchURL(item.link);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. ẢNH ĐẠI DIỆN (FULL WIDTH)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                child: imageUrl != null
                    ? Image.network(
                        imageUrl,
                        width: double.infinity,
                        height: 160,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            Container(
                              width: double.infinity, 
                              height: 160, 
                              color: Colors.grey[200],
                              child: const Icon(Icons.broken_image, color: Colors.grey),
                            ),
                      )
                    : Container(
                        width: double.infinity,
                        height: 160,
                        color: Colors.grey[200],
                        child: const Icon(Icons.newspaper, size: 50, color: Colors.grey),
                      ),
              ),
              
              // 2. NỘI DUNG CHỮ
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Tiêu đề
                      Text(
                        item.title ?? "Không có tiêu đề",
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      // Mô tả ngắn
                      Expanded(
                        child: Text(
                          cleanDesc,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black54,
                            height: 1.4,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Ngày đăng
                      Align(
                        alignment: Alignment.bottomRight,
                        child: Text(
                          item.pubDate != null 
                            ? "${item.pubDate!.day}/${item.pubDate!.month}/${item.pubDate!.year}" 
                            : "Mới cập nhật",
                          style: const TextStyle(fontSize: 11, color: Colors.blueGrey, fontStyle: FontStyle.italic),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}