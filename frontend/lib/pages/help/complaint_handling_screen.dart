import 'package:flutter/material.dart';
import '../../widgets/top_header.dart';
import '../../widgets/footer_widget.dart';

class ComplaintHandlingScreen extends StatelessWidget {
  const ComplaintHandlingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          // Bỏ hiệu ứng hạt
          SingleChildScrollView(
            child: Column(
              children: [
                const TopHeader(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 100, vertical: 40),
                  child: Container(
                    padding: const EdgeInsets.all(30),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.black.withOpacity(0.6) : Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: isDark ? Theme.of(context).colorScheme.secondary.withOpacity(0.3) : Theme.of(context).dividerColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "QUY TRÌNH XỬ LÝ KHIẾU NẠI",
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          "WatchStore luôn mong muốn mang đến sự hài lòng tuyệt đối cho khách hàng. Nếu có bất kỳ vấn đề nào, vui lòng thực hiện theo quy trình sau:",
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildSection(context, "Bước 1: Tiếp nhận khiếu nại", 
                          "Khách hàng vui lòng liên hệ qua:\n"
                          "- Hotline: 093.189.2222\n"
                          "- Email: support@watchstore.vn\n"
                          "- Trực tiếp tại cửa hàng."),
                        _buildSection(context, "Bước 2: Xác minh thông tin", 
                          "Bộ phận CSKH sẽ tiếp nhận thông tin, kiểm tra đơn hàng và xác minh vấn đề trong vòng 24h."),
                        _buildSection(context, "Bước 3: Đề xuất giải pháp", 
                          "Chúng tôi sẽ liên hệ lại với khách hàng để đưa ra phương án giải quyết (đổi hàng, hoàn tiền, bảo hành...) phù hợp nhất."),
                        _buildSection(context, "Bước 4: Thực hiện và hoàn tất", 
                          "Sau khi thống nhất, WatchStore sẽ thực hiện xử lý theo cam kết và thông báo kết quả cho khách hàng."),
                      ],
                    ),
                  ),
                ),
                FooterWidget(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.secondary)),
          const SizedBox(height: 8),
          Text(content, style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    );
  }
}
