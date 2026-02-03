import 'package:flutter/material.dart';
import 'package:webfeed/webfeed.dart';
import '../services/news_service.dart';
import '../widgets/news_item.dart';
import '../widgets/top_header.dart';
import '../widgets/footer_widget.dart';

class NewsPage extends StatefulWidget {
  const NewsPage({super.key});

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  final NewsService _newsService = NewsService();

  @override
  Widget build(BuildContext context) {
    // Lấy kích thước màn hình để vẽ hạt
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor, // Màu nền Dark Tech
      body: Stack(
        children: [
          // Bỏ hiệu ứng hạt

          // --- LỚP 2: NỘI DUNG CHÍNH ---
          SingleChildScrollView(
            child: Column(
              children: [
                // Header & Menu
                const TopHeader(initialIndex: 4,),
                // --- BANNER TIÊU ĐỀ (STYLE CÔNG NGHỆ) ---
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white.withOpacity(0.05) : Theme.of(context).cardColor, // Nền kính mờ
                    border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
                  ),
                  child: Column(
                    children: [
                      Text(
                        "TIN TỨC THỊ TRƯỜNG",
                        style: TextStyle(
                          fontSize: 28, 
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                          color: isDark ? Colors.white : Theme.of(context).colorScheme.primary, // Chữ trắng
                          shadows: const [],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text("Cập nhật xu hướng đồng hồ và công nghệ mới nhất", style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color, fontSize: 16)),
                      const SizedBox(height: 15),
                      // Đường gạch chân trang trí Neon
                      Container(
                        width: 100,
                        height: 3,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.secondary,
                          boxShadow: const [],
                        ),
                      )
                    ],
                  ),
                ),

                // --- DANH SÁCH TIN TỨC ---
                Container(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: FutureBuilder<List<RssItem>?>(
                    future: _newsService.getNews(),
                    builder: (context, snapshot) {
                      // 1. Đang tải
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return SizedBox(
                          height: 400,
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(color: Theme.of(context).colorScheme.secondary), // Loading màu Cyan
                                const SizedBox(height: 15),
                                Text("Đang tải dữ liệu...", style: TextStyle(color: isDark ? Colors.white70 : Colors.black54)),
                              ],
                            ),
                          ),
                        );
                      }
                      
                      // 2. Có lỗi
                      if (snapshot.hasError) {
                        return SizedBox(
                          height: 300,
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.error_outline, size: 50, color: Colors.redAccent),
                                const SizedBox(height: 10),
                                Text("Lỗi kết nối: ${snapshot.error}", style: TextStyle(color: isDark ? Colors.white : Colors.black)),
                                const SizedBox(height: 10),
                                ElevatedButton(
                                  onPressed: () {
                                    setState(() {}); 
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Theme.of(context).colorScheme.secondary,
                                    foregroundColor: isDark ? Colors.black : Colors.white
                                  ),
                                  child: const Text("Thử lại"),
                                )
                              ],
                            ),
                          ),
                        );
                      }
                      
                      // 3. Có dữ liệu
                      if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                        return GridView.builder(
                          shrinkWrap: true, 
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 300,
                            mainAxisSpacing: 20,
                            crossAxisSpacing: 20,
                            childAspectRatio: 0.75,
                          ),
                          itemCount: snapshot.data!.length,
                          itemBuilder: (context, index) {
                            return NewsItem(item: snapshot.data![index]);
                          },
                        );
                      }

                      // 4. Không có dữ liệu
                      return SizedBox(
                        height: 300,
                        child: Center(child: Text("Hiện chưa có tin tức nào mới.", style: TextStyle(color: isDark ? Colors.white : Colors.black))),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 50),

                // --- FOOTER ---
                FooterWidget(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
