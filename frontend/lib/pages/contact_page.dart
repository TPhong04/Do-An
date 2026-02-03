import 'package:flutter/material.dart';
// 2. IMPORT PACKAGE ĐỂ MỞ LINK (MAPS)
import 'package:url_launcher/url_launcher.dart';

import '../widgets/top_header.dart';
import '../widgets/footer_widget.dart';

class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});

  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _messageController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  // --- LOGIC MỞ BẢN ĐỒ ---
  Future<void> _openMap() async {
    // Query tìm kiếm trên Google Maps (Đã encode cho URL)
    // Địa chỉ: WatchStore Q12 - Trường Cao Đẳng Viễn Đông...
    const String query = "Trường Cao Đẳng Viễn Đông, Lô 2, Công Viên Phần Mềm Quang Trung, Quận 12, TP.HCM";
    final Uri googleMapsUrl = Uri.parse("https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}");

    try {
      if (!await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication)) {
        throw Exception('Could not launch map');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Không thể mở ứng dụng bản đồ.")),
        );
      }
    }
  }

  void _submitForm() {
    if (_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Cảm ơn bạn đã liên hệ! Chúng tôi sẽ phản hồi sớm.'),
          backgroundColor: Theme.of(context).colorScheme.secondary,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _nameController.clear();
      _emailController.clear();
      _phoneController.clear();
      _messageController.clear();
    }
  }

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

          // --- LỚP 2: NỘI DUNG CHÍNH ---
            Positioned.fill(
            child: Column(
              children: [
                const TopHeader(initialIndex: 8),

                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                          child: Column(
                            children: [
                              Text(
                                "LIÊN HỆ VỚI CHÚNG TÔI",
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.secondary,
                                  letterSpacing: 1.5,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                "Ghé thăm showroom hoặc để lại lời nhắn cho chúng tôi.",
                                style: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 40),

                              LayoutBuilder(
                                builder: (context, constraints) {
                                  if (constraints.maxWidth > 800) {
                                    return Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(child: _buildContactInfo(isDark)),
                                        const SizedBox(width: 40),
                                        Expanded(child: _buildContactForm(isDark)),
                                      ],
                                    );
                                  } else {
                                    return Column(
                                      children: [
                                        _buildContactInfo(isDark),
                                        const SizedBox(height: 40),
                                        _buildContactForm(isDark),
                                      ],
                                    );
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 50),
                        FooterWidget(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- CÁC WIDGET CON ---

  Widget _buildContactInfo(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("THÔNG TIN LIÊN HỆ", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
          const SizedBox(height: 30),
          
          // --- THAY THẾ ĐỊA CHỈ CŨ BẰNG CARD SHOWROOM (MỚI) ---
          _buildShowroomCard(isDark), 
          const SizedBox(height: 25),
          // ----------------------------------------------------

          _buildContactItem(Icons.phone, "Hotline", "093.189.2222", isDark),
          const SizedBox(height: 20),
          _buildContactItem(Icons.email, "Email", "support@watchstore.vn", isDark),
          const SizedBox(height: 20),
          _buildContactItem(Icons.access_time, "Giờ làm việc", "8:00 - 21:00 (Hàng ngày)", isDark),
          
          const SizedBox(height: 40),
          Text("MẠNG XÃ HỘI", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
          const SizedBox(height: 15),
          Row(
            children: [
              _buildSocialButton(Icons.facebook, Colors.blue, isDark),
              const SizedBox(width: 10),
              _buildSocialButton(Icons.video_library, Colors.red, isDark),
              const SizedBox(width: 10),
              _buildSocialButton(Icons.camera_alt, Colors.pink, isDark),
            ],
          )
        ],
      ),
    );
  }

  // WIDGET SHOWROOM CARD (PHƯƠNG ÁN B) - MỚI
  Widget _buildShowroomCard(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E2C) : Colors.white, // Nền tối đậm hơn chút
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Theme.of(context).dividerColor),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(isDark ? 0.3 : 0.1), blurRadius: 10, offset: const Offset(0, 5))
        ]
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. HÌNH ẢNH SHOWROOM (TOP)
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            child: Image.asset(
              "assets/showroom_cao_dang_vien_dong.jpg",
              height: 180, // Chiều cao ảnh
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 180,
                color: Colors.grey[800],
                child: const Center(child: Icon(Icons.store, size: 50, color: Colors.white54)),
              ),
            ),
          ),
          
          // 2. THÔNG TIN & NÚT BẤM
          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on, color: Colors.redAccent, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      "WatchStore Quận 12",
                  style: TextStyle(color: Theme.of(context).colorScheme.secondary, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  "Trường Cao Đẳng Viễn Đông, Lô 2, Công Viên Phần Mềm Quang Trung, Quận 12, TP.HCM",
                  style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, height: 1.4),
                ),
                const SizedBox(height: 15),
                
                // NÚT CHỈ ĐƯỜNG
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _openMap, // Gọi hàm mở Map
                    icon: Icon(Icons.map, size: 18, color: isDark ? Colors.white : Colors.black),
                    label: const Text("CHỈ ĐƯỜNG ĐẾN ĐÂY"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? Colors.white.withOpacity(0.1) : Colors.grey.shade100,
                      foregroundColor: isDark ? Colors.white : Colors.black,
                      elevation: 0,
                      side: BorderSide(color: isDark ? Colors.white24 : Colors.grey.shade300),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                )
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactForm(bool isDark) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("GỬI TIN NHẮN", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black)),
          const SizedBox(height: 20),
          _buildTextField(controller: _nameController, label: "Họ và tên", icon: Icons.person, validator: (value) => value!.isEmpty ? 'Vui lòng nhập họ tên' : null, isDark: isDark),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(child: _buildTextField(controller: _emailController, label: "Email", icon: Icons.email, validator: (value) => !value!.contains('@') ? 'Email không hợp lệ' : null, isDark: isDark)),
              const SizedBox(width: 15),
              Expanded(child: _buildTextField(controller: _phoneController, label: "Số điện thoại", icon: Icons.phone, validator: (value) => value!.length < 10 ? 'Số điện thoại không hợp lệ' : null, isDark: isDark)),
            ],
          ),
          const SizedBox(height: 15),
          _buildTextField(controller: _messageController, label: "Nội dung tin nhắn", icon: Icons.message, maxLines: 5, validator: (value) => value!.isEmpty ? 'Vui lòng nhập nội dung' : null, isDark: isDark),
          const SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: _submitForm,
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.secondary,
                foregroundColor: isDark ? Colors.black : Colors.white,
                elevation: 5,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              child: const Text("GỬI NGAY", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({required TextEditingController controller, required String label, required IconData icon, int maxLines = 1, String? Function(String?)? validator, required bool isDark}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      style: TextStyle(color: isDark ? Colors.white : Colors.black),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: isDark ? Colors.white60 : Colors.grey.shade600),
        prefixIcon: Icon(icon, color: Theme.of(context).colorScheme.secondary),
        prefixIconColor: Theme.of(context).colorScheme.secondary,
        filled: true,
        fillColor: isDark ? Colors.white.withOpacity(0.05) : Theme.of(context).cardColor,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: isDark ? Colors.white.withOpacity(0.1) : Colors.grey.shade300)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Theme.of(context).colorScheme.secondary)),
        errorStyle: const TextStyle(color: Colors.redAccent),
      ),
      validator: validator,
    );
  }

  Widget _buildContactItem(IconData icon, String title, String value, bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Theme.of(context).colorScheme.secondary.withOpacity(0.3)),
          ),
      child: Icon(icon, color: Theme.of(context).colorScheme.secondary),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: isDark ? Colors.white60 : Colors.black54)),
              const SizedBox(height: 4),
              Text(value, style: TextStyle(fontSize: 16, color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSocialButton(IconData icon, Color color, bool isDark) {
    return InkWell(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: isDark ? Colors.white24 : Colors.grey.shade300),
        ),
        child: Icon(icon, color: isDark ? Colors.white : Colors.black54, size: 24),
      ),
    );
  }
}
