import 'package:http/http.dart' as http;
import 'package:webfeed/webfeed.dart'; // Thư viện phân tích RSS
import 'dart:convert'; // Thư viện xử lý tiếng Việt (UTF-8)

class NewsService {
  // Danh sách RSS từ nhiều nguồn: Kinh doanh, Số hóa, Công nghệ...
  final List<String> _rssUrls = [
    'https://vnexpress.net/rss/kinh-doanh.rss',
    'https://vnexpress.net/rss/so-hoa.rss',
    'https://thanhnien.vn/rss/cong-nghe-game.rss',
    'https://tuoitre.vn/rss/cong-nghe.rss',
  ];

  Future<List<RssItem>?> getNews() async {
    try {
      // Fetch song song tất cả các nguồn
      final futures = _rssUrls.map((url) => _fetchRss(url));
      final results = await Future.wait(futures);

      // Gộp tất cả kết quả lại
      List<RssItem> allNews = [];
      for (var list in results) {
        if (list != null) {
          allNews.addAll(list);
        }
      }

      // Sắp xếp theo thời gian mới nhất
      allNews.sort((a, b) {
        final dateA = a.pubDate ?? DateTime(2000);
        final dateB = b.pubDate ?? DateTime(2000);
        return dateB.compareTo(dateA); // Mới nhất lên đầu
      });

      if (allNews.isEmpty) return _getFallbackData();
      return allNews;
    } catch (e) {
      // print("Lỗi tổng hợp tin tức: $e");
      return _getFallbackData();
    }
  }

  Future<List<RssItem>?> _fetchRss(String url) async {
    try {
      final proxyUrl = Uri.parse('https://api.allorigins.win/raw?url=$url');
      final response = await http.get(proxyUrl);
      
      if (response.statusCode == 200) {
        var decodedResponse = utf8.decode(response.bodyBytes);
        var rssFeed = RssFeed.parse(decodedResponse);
        return rssFeed.items;
      }
    } catch (_) {
      // Lỗi nguồn này thì bỏ qua, không crash app
    }
    return null;
  }

  // HÀM TẠO DỮ LIỆU GIẢ (FALLBACK DATA)
  // Giúp web luôn có nội dung kể cả khi mất mạng
  List<RssItem> _getFallbackData() {
    return [
      RssItem(
        title: "Thị trường đồng hồ xa xỉ phục hồi mạnh mẽ dịp cuối năm",
        pubDate: DateTime.now(),
        link: "https://vnexpress.net/kinh-doanh",
        // Giả lập thẻ HTML img để code giao diện tự tách ảnh ra
        description: 'src="https://vcdn1-kinhdoanh.vnecdn.net/2024/03/15/dong-ho-1-1710475678.jpg?w=1200&h=0&q=100&dpr=1&fit=crop&s=TestImage" <br> Các thương hiệu lớn như Rolex, Patek Philippe ghi nhận doanh số tăng trưởng ấn tượng trong quý vừa qua nhờ nhu cầu mua sắm quà tặng...',
      ),
      RssItem(
        title: "Giá vàng và trang sức biến động, người dân đổ xô đi mua",
        pubDate: DateTime.now().subtract(const Duration(hours: 5)),
        link: "https://vnexpress.net/kinh-doanh",
        description: 'src="https://vcdn1-kinhdoanh.vnecdn.net/2024/05/10/vang-1715309623-1628-1715309720.jpg?w=1200&h=0&q=100&dpr=1&fit=crop&s=B8XyWwWq9XqQyQyQyQyQyQ" <br> Giá vàng trong nước sáng nay tiếp tục phá đỉnh do ảnh hưởng từ thị trường thế giới, kéo theo sự quan tâm lớn tới các mặt hàng trang sức giá trị cao...',
      ),
      RssItem(
        title: "Apple Watch thế hệ mới: Cạnh tranh gay gắt với đồng hồ truyền thống",
        pubDate: DateTime.now().subtract(const Duration(days: 1)),
        link: "https://vnexpress.net/so-hoa",
        description: 'src="https://vcdn1-sohoa.vnecdn.net/2023/09/13/apple-watch-s9-1-1694541738.jpg?w=1200&h=0&q=100&dpr=1&fit=crop&s=TestImage" <br> Các dòng Smartwatch ngày càng hoàn thiện về thiết kế và tính năng, tạo áp lực không nhỏ lên phân khúc đồng hồ Quartz thời trang...',
      ),
    ];
  }
}