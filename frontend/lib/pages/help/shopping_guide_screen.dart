import 'package:flutter/material.dart';
import '../../widgets/top_header.dart';
import '../../widgets/footer_widget.dart';

class ShoppingGuideScreen extends StatelessWidget {
  const ShoppingGuideScreen({super.key});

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
                          "HƯỚNG DẪN MUA HÀNG",
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          "Chào mừng bạn đến với WatchStore. Để mua hàng, bạn vui lòng thực hiện theo các bước sau:",
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildStep(context, "Bước 1: Tìm kiếm sản phẩm", 
                          "Bạn có thể tìm kiếm sản phẩm theo danh mục (Đồng hồ nam, Đồng hồ nữ...) hoặc nhập tên sản phẩm vào ô tìm kiếm."),
                        _buildStep(context, "Bước 2: Chọn sản phẩm", 
                          "Nhấn vào sản phẩm để xem chi tiết. Tại đây bạn có thể xem thông số kỹ thuật, hình ảnh và giá cả."),
                        _buildStep(context, "Bước 3: Thêm vào giỏ hàng", 
                          "Chọn số lượng và nhấn nút 'Thêm vào giỏ'. Bạn có thể tiếp tục mua sắm hoặc đi đến giỏ hàng."),
                        _buildStep(context, "Bước 4: Thanh toán", 
                          "Tại trang giỏ hàng, kiểm tra lại sản phẩm và nhấn 'Thanh toán'. Điền thông tin giao hàng và chọn phương thức thanh toán."),
                        _buildStep(context, "Bước 5: Hoàn tất đơn hàng", 
                          "Xác nhận đơn hàng. Chúng tôi sẽ gửi email xác nhận và liên hệ giao hàng sớm nhất."),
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

  Widget _buildStep(BuildContext context, String title, String content) {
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
