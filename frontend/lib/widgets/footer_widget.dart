import 'package:flutter/material.dart';
import '../pages/help/shopping_guide_screen.dart';
import '../pages/help/payment_guide_screen.dart';
import '../pages/help/return_policy_screen.dart';
import '../pages/help/complaint_handling_screen.dart';
import '../pages/home_screen.dart';

class FooterWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      color: isDark ? const Color(0xFF0B1026) : const Color(0xFF616161), 
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Container(
        color: isDark ? const Color(0xFF1E2439) : Colors.white, // Màu nền nội dung Footer
        padding: const EdgeInsets.symmetric(horizontal: 100, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
            children: [
            // Hàng chứa 4 cột
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
              _buildFooterColumn(context, "Giới thiệu", [
                {"title": "Chính sách quy định chung", "onTap": () {}},
                {"title": "Chính sách bảo mật", "onTap": () {}},
                {"title": "Sơ đồ website", "onTap": () {}},
                {"title": "Liên hệ", "onTap": () {}},
              ], isDark),
              _buildFooterColumn(context, "Trợ giúp", [
                {"title": "Hướng dẫn mua hàng", "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ShoppingGuideScreen()))},
                {"title": "Hướng dẫn thanh toán", "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (context) => const PaymentGuideScreen()))},
                {"title": "Hướng dẫn đổi trả", "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ReturnPolicyScreen()))},
                {"title": "Quy trình xử lý khiếu nại", "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ComplaintHandlingScreen()))},
              ], isDark),
              _buildFooterColumn(context, "Danh mục", [
                {"title": "Đồng hồ nam", "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (context) => const HomeScreen(initialGenderName: 'Nam')))},
                {"title": "Đồng hồ nữ", "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (context) => const HomeScreen(initialGenderName: 'Nữ')))},
              ], isDark),
              _buildFooterColumn(context, "Kết nối với chúng tôi", [
              ], isDark),
              ],
            ),
            const SizedBox(height: 30),
            Divider(color: isDark ? Colors.white24 : Colors.grey[300]),
            const SizedBox(height: 20),
            
            // Hàng chứa logo thanh toán
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
              Image.asset('assets/visa.jpg', height: 80),
              const SizedBox(width: 40),
              Image.asset('assets/paypal.jpg', height: 80),
              const SizedBox(width: 40),
              Image.asset('assets/mastercard.jpg', height: 80),
              const SizedBox(width: 40),
              Image.asset('assets/stripe.jpg', height: 80),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Widget con để xây dựng 1 cột
  Widget _buildFooterColumn(BuildContext context, String title, List<Map<String, dynamic>> items, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black),
        ),
        // Dấu gạch ngang dưới tiêu đề
        Container(
          width: 40,
          height: 2,
          color: Theme.of(context).colorScheme.primary,
          margin: const EdgeInsets.symmetric(vertical: 10),
        ),
        // Danh sách các liên kết
        ...items.map((item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6.0),
              child: TextButton( // Dùng TextButton để có thể nhấn vào
                onPressed: item['onTap'],
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  alignment: Alignment.centerLeft,
                ),
                child: Text(
                  item['title'],
                  style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.grey[700], 
                    fontWeight: FontWeight.normal // Đảm bảo chữ không bị in đậm
                  ),
                ),
              ),
            )).toList(),
      ],
    );
  }
}
