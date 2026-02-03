import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../widgets/app_notification.dart';

class AdminStaffDetailScreen extends StatefulWidget {
  final String staffId;
  const AdminStaffDetailScreen({super.key, required this.staffId});

  @override
  State<AdminStaffDetailScreen> createState() => _AdminStaffDetailScreenState();
}

class _AdminStaffDetailScreenState extends State<AdminStaffDetailScreen> {
  dynamic _data;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchStats();
  }

  Future<void> _fetchStats() async {
    setState(() => _isLoading = true);
    try {
      final res = await ApiService.get("/users/staff-stats/${widget.staffId}");
      if (res != null && res['success'] == true) {
        setState(() {
          _data = res['data'];
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
        AppNotificationService.show(res?['message'] ?? "Lỗi tải dữ liệu", type: AppNotificationType.error);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      AppNotificationService.show("Lỗi kết nối", type: AppNotificationType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(title: const Text("ĐANG TẢI..."), centerTitle: true),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_data == null) {
      return Scaffold(
        appBar: AppBar(title: const Text("LỖI"), centerTitle: true),
        body: const Center(child: Text("Không thể tải dữ liệu nhân viên")),
      );
    }

    final staff = _data['staff'] ?? {};
    final stats = _data['stats'] ?? {};
    final logs = (_data['logs'] ?? []) as List;
    final currencyFormat = NumberFormat.currency(locale: 'vi_VN', symbol: 'đ');

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          "CHI TIẾT NHÂN VIÊN",
          style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Staff Header Info
            _buildStaffCard(staff),
            const SizedBox(height: 24),

            // 2. Statistics Summary
            _buildStatsSection(stats, currencyFormat),
            const SizedBox(height: 24),

            // 3. Activity Logs
            const Text(
              "LỊCH SỬ HOẠT ĐỘNG",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E293B)),
            ),
            const SizedBox(height: 12),
            _buildLogsList(logs),
          ],
        ),
      ),
    );
  }

  Widget _buildStaffCard(dynamic staff) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 35,
            backgroundColor: Colors.blue.shade50,
            child: Icon(Icons.person, size: 40, color: Colors.blue.shade700),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  staff['username'] ?? "N/A",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: Color(0xFF1E293B)),
                ),
                Text(staff['email'] ?? "", style: const TextStyle(color: Color(0xFF64748B))),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
                  child: Text(
                    (staff['role'] ?? "staff").toString().toUpperCase(),
                    style: TextStyle(color: Colors.blue.shade700, fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsSection(dynamic stats, NumberFormat format) {
    return Row(
      children: [
        _buildStatItem(
          "Doanh thu",
          format.format(stats['totalRevenue'] ?? 0),
          Icons.monetization_on_outlined,
          Colors.green,
        ),
        const SizedBox(width: 16),
        _buildStatItem(
          "Đơn đã xử lý",
          "${stats['processedOrders'] ?? 0}",
          Icons.shopping_bag_outlined,
          Colors.orange,
        ),
      ],
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 12),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFF1E293B))),
            Text(label, style: const TextStyle(color: Color(0xFF64748B), fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildLogsList(List logs) {
    if (logs.isEmpty) {
      return const Center(child: Padding(
        padding: EdgeInsets.all(40),
        child: Text("Chưa có lịch sử hoạt động", style: TextStyle(color: Colors.grey)),
      ));
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: logs.length,
      itemBuilder: (ctx, idx) {
        final log = logs[idx];
        final time = DateTime.parse(log['createdAt']);
        final timeStr = DateFormat('HH:mm - dd/MM/yyyy').format(time.toLocal());

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.black.withOpacity(0.03)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: _getLogColor(log['action']).withOpacity(0.1), shape: BoxShape.circle),
                child: Icon(_getLogIcon(log['action']), color: _getLogColor(log['action']), size: 18),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      log['description'] ?? "",
                      style: const TextStyle(fontSize: 14, color: Color(0xFF1E293B), fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 4),
                    Text(timeStr, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  IconData _getLogIcon(String action) {
    if (action.contains("ORDER")) return Icons.receipt_long_outlined;
    if (action.contains("PRODUCT")) return Icons.inventory_2_outlined;
    if (action.contains("PAYMENT")) return Icons.payment_outlined;
    return Icons.history;
  }

  Color _getLogColor(String action) {
    if (action.contains("CREATE")) return Colors.green;
    if (action.contains("DELETE")) return Colors.red;
    if (action.contains("UPDATE")) return Colors.blue;
    return Colors.grey;
  }
}
