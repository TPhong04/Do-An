import 'package:flutter/material.dart';
import '../../widgets/top_header.dart';
import '../../widgets/footer_widget.dart';

class ReturnPolicyScreen extends StatelessWidget {
  const ReturnPolicyScreen({super.key});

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
                          "HƯỚNG DẪN ĐỔI TRẢ",
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildSection(context, "1. Điều kiện đổi trả", 
                          "- Sản phẩm còn nguyên tem, mác, hộp và phụ kiện đi kèm.\n"
                          "- Sản phẩm chưa qua sử dụng, không bị trầy xước, móp méo.\n"
                          "- Thời gian đổi trả: Trong vòng 7 ngày kể từ ngày nhận hàng."),
                        _buildSection(context, "2. Các trường hợp được đổi trả", 
                          "- Sản phẩm bị lỗi kỹ thuật do nhà sản xuất.\n"
                          "- Sản phẩm giao không đúng mẫu mã, màu sắc như đơn đặt hàng.\n"
                          "- Sản phẩm bị hư hỏng trong quá trình vận chuyển."),
                        _buildSection(context, "3. Quy trình đổi trả", 
                          "Bước 1: Liên hệ hotline 093.189.2222 hoặc email support@watchstore.vn để thông báo.\n"
                          "Bước 2: Gửi sản phẩm về địa chỉ của WatchStore.\n"
                          "Bước 3: Chúng tôi sẽ kiểm tra và thực hiện đổi sản phẩm mới hoặc hoàn tiền trong vòng 3-5 ngày làm việc."),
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
