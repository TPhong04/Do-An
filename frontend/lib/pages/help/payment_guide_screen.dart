import 'package:flutter/material.dart';
import '../../widgets/top_header.dart';
import '../../widgets/footer_widget.dart';

class PaymentGuideScreen extends StatelessWidget {
  const PaymentGuideScreen({super.key});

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
                          "HƯỚNG DẪN THANH TOÁN",
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          "WatchStore hỗ trợ các phương thức thanh toán sau:",
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildSection(context, "1. Thanh toán khi nhận hàng (COD)", 
                          "Quý khách hàng sẽ thanh toán tiền mặt trực tiếp cho nhân viên giao hàng khi nhận được sản phẩm."),
                        _buildSection(context, "2. Chuyển khoản ngân hàng", 
                          "Quý khách vui lòng chuyển khoản vào tài khoản sau:\n"
                          "- Ngân hàng: Vietcombank\n"
                          "- Số tài khoản: 0123456789\n"
                          "- Chủ tài khoản: CÔNG TY TNHH WATCHSTORE\n"
                          "- Nội dung: [Mã đơn hàng] - [Số điện thoại]"),
                        _buildSection(context, "3. Thanh toán thẻ quốc tế (Visa/Mastercard)", 
                          "Hỗ trợ thanh toán qua cổng thanh toán trực tuyến bảo mật."),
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
