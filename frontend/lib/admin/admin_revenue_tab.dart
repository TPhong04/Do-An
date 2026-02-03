import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart'; 
import '../../services/report_service.dart';
import '../../services/api_service.dart';
import '../../services/realtime_service.dart';

class AdminRevenueTab extends StatefulWidget {
  const AdminRevenueTab({super.key});

  @override
  State<AdminRevenueTab> createState() => _AdminRevenueTabState();
}

class _AdminRevenueTabState extends State<AdminRevenueTab> {
  final ReportService _reportService = ReportService();
  
  // --- SỬA LẠI KIỂU DỮ LIỆU Ở ĐÂY ---
  Map<String, dynamic>? dashboardData;
  List<dynamic> revenueData = [];      // Sửa từ Map? thành List
  List<dynamic> topProductsData = [];  // Sửa từ Map? thành List
  // ----------------------------------
  
  bool isLoading = true;
  String selectedPeriod = 'day'; // 'day', 'month', 'year'
  
  final currencyFormatter = NumberFormat.currency(locale: 'vi_VN', symbol: '₫');

  @override
  void initState() {
    super.initState();
    _loadAllData();
    
    // ⭐ LẮNG NGHE CẬP NHẬT REALTIME
    RealtimeService.adminNewOrderStream.listen((_) => _onRealtimeUpdate());
    RealtimeService.inventoryUpdateStream.listen((_) => _onRealtimeUpdate());
  }

  void _onRealtimeUpdate() {
    if (mounted && !isLoading) {
      _loadAllData();
    }
  }

  Future<void> _loadAllData() async {
    setState(() => isLoading = true);
    
    try {
      // Gọi 3 API song song để tiết kiệm thời gian
      final results = await Future.wait([
        _reportService.getDashboardStats(),
        // Lưu ý: tham số bên service là 'period', không phải 'groupBy'
        _reportService.getRevenueReport(period: selectedPeriod), 
        _reportService.getTopSellingProducts(limit: 5)
      ]);
      
      if (mounted) {
        setState(() {
          dashboardData = results[0] as Map<String, dynamic>;
          revenueData = results[1] as List<dynamic>;   // Ép kiểu về List
          topProductsData = results[2] as List<dynamic>; // Ép kiểu về List
          isLoading = false;
        });
      }
    } catch (e) {
      print("Lỗi tải dữ liệu: $e");
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Center(child: CircularProgressIndicator(color: Colors.blue.shade700));
    }

    return Scaffold(
      backgroundColor: Colors.transparent, // Để nền Dashboard hiển thị
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. HEADER & FILTER
            _buildHeaderFilter(),
            const SizedBox(height: 24),

            // 2. THỐNG KÊ TỔNG QUAN (4 CARD)
            if (dashboardData != null) _buildOverviewCards(),
            const SizedBox(height: 32),

            // 3. BIỂU ĐỒ DOANH THU
            Text(
              "BIỂU ĐỒ DOANH THU", 
              style: TextStyle(
                color: Colors.blue.shade900, 
                fontSize: 16, 
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2
              )
            ),
            const SizedBox(height: 16),
            _buildRevenueChart(),
            
            const SizedBox(height: 32),

            // 4. TOP SẢN PHẨM BÁN CHẠY
            Text(
              "TOP SẢN PHẨM BÁN CHẠY", 
              style: TextStyle(
                color: Colors.blue.shade900, 
                fontSize: 16, 
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2
              )
            ),
            const SizedBox(height: 16),
            _buildTopProductsList(),
            
            const SizedBox(height: 50), // Padding bottom
          ],
        ),
      ),
    );
  }

  // --- Widget: Bộ lọc ngày tháng ---
  Widget _buildHeaderFilter() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.blue.shade100),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selectedPeriod,
              dropdownColor: Colors.white,
              style: TextStyle(color: Colors.blue.shade900, fontWeight: FontWeight.bold),
              icon: Icon(Icons.calendar_today, color: Colors.blue.shade700, size: 16),
              items: const [
                DropdownMenuItem(value: 'day', child: Text("Theo Ngày")),
                DropdownMenuItem(value: 'month', child: Text("Theo Tháng")),
                DropdownMenuItem(value: 'year', child: Text("Theo Năm")),
              ],
              onChanged: (val) {
                if (val != null) {
                  setState(() => selectedPeriod = val);
                  _loadAllData(); // Load lại dữ liệu khi đổi bộ lọc
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  // --- Widget: 4 Thẻ thống kê ---
  Widget _buildOverviewCards() {
    return GridView.count(
      crossAxisCount: 2, // 2 cột
      childAspectRatio: 1.8, // Tăng tỷ lệ để card rộng hơn chút
      crossAxisSpacing: 20,
      mainAxisSpacing: 20,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _buildStatCard("Doanh thu thực", dashboardData!['totalRevenue'], Icons.payments_outlined, Colors.blue.shade700, isCurrency: true),
        _buildStatCard("Tổng đơn hàng", dashboardData!['totalOrders'], Icons.shopping_bag_outlined, Colors.indigo.shade600),
        _buildStatCard("Đơn thành công", dashboardData!['completedOrders'], Icons.check_circle_outline, Colors.green.shade600),
        _buildStatCard("Đơn hủy", dashboardData!['cancelledOrders'], Icons.cancel_outlined, Colors.red.shade600),
      ],
    );
  }

  Widget _buildStatCard(String title, dynamic value, IconData icon, Color color, {bool isCurrency = false}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: color.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title, 
                  style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 13, fontWeight: FontWeight.w500)
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    isCurrency ? currencyFormatter.format(value ?? 0) : "${value ?? 0}",
                    style: TextStyle(color: Colors.blueGrey.shade900, fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- Widget: Biểu đồ (Dùng fl_chart) ---
  Widget _buildRevenueChart() {
    if (revenueData.isEmpty) {
      return Container(
        height: 300,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white, 
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black12),
        ),
        child: Text("Chưa có dữ liệu doanh thu", style: TextStyle(color: Colors.blueGrey.shade400)),
      );
    }

    // Chuyển đổi dữ liệu API thành điểm trên biểu đồ
    List<FlSpot> spots = [];
    double maxY = 0;
    
    for (int i = 0; i < revenueData.length; i++) {
      double val = 0;
      try {
        val = double.parse(revenueData[i]['totalRevenue']?.toString() ?? '0');
      } catch (e) {
        val = 0;
      }
      if (val > maxY) maxY = val;
      spots.add(FlSpot(i.toDouble(), val));
    }

    return Container(
      height: 350,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: LineChart(
        LineChartData(
          gridData: FlGridData(
            show: true, 
            drawVerticalLine: false, 
            getDrawingHorizontalLine: (value) => FlLine(color: Colors.blueGrey.shade50, strokeWidth: 1)
          ),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true, 
                reservedSize: 40, 
                getTitlesWidget: (val, meta) => const SizedBox()
              )
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  int index = value.toInt();
                  if (index >= 0 && index < revenueData.length) {
                    String date = revenueData[index]['_id'];
                    return Padding(
                      padding: const EdgeInsets.only(top: 12.0),
                      child: Text(
                        date.substring(date.length - 2), 
                        style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 10, fontWeight: FontWeight.bold)
                      ),
                    );
                  }
                  return const Text('');
                },
                interval: 1,
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: Colors.blue.shade700,
              barWidth: 4,
              dotData: FlDotData(
                show: true, 
                getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                  radius: 5, 
                  color: Colors.white, 
                  strokeColor: Colors.blue.shade700,
                  strokeWidth: 2
                )
              ),
              belowBarData: BarAreaData(
                show: true, 
                color: Colors.blue.shade700.withOpacity(0.1)
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Widget: List Top Sản phẩm ---
  Widget _buildTopProductsList() {
    if (topProductsData.isEmpty) {
      return Center(child: Text("Chưa có dữ liệu bán hàng", style: TextStyle(color: Colors.blueGrey.shade400)));
    }

    return Column(
      children: topProductsData.map((product) {
        String imgUrl = product['productImage'] ?? "";
        if (imgUrl.isNotEmpty && !imgUrl.startsWith('http')) {
          imgUrl = "${ApiService.imageUrl}$imgUrl"; 
        }

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(color: Colors.blueGrey.shade50),
          ),
          child: Row(
            children: [
              // Ảnh
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.blueGrey.shade50),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: imgUrl.isNotEmpty
                      ? Image.network(
                          imgUrl, 
                          width: 56, 
                          height: 56, 
                          fit: BoxFit.cover, 
                          errorBuilder: (c,e,s) => Container(width: 56, height: 56, color: Colors.blueGrey.shade50, child: Icon(Icons.image_not_supported, color: Colors.blueGrey.shade200))
                        )
                      : Container(width: 56, height: 56, color: Colors.blueGrey.shade50, child: Icon(Icons.image, color: Colors.blueGrey.shade200)),
                ),
              ),
              const SizedBox(width: 16),
              
              // Tên & Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product['productName'] ?? "Unknown",
                      style: TextStyle(color: Colors.blueGrey.shade900, fontSize: 15, fontWeight: FontWeight.bold),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${product['color'] ?? ''} ${product['size'] != null ? "• Size ${product['size']}" : ""}',
                      style: TextStyle(color: Colors.blueGrey.shade500, fontSize: 12),
                    ),
                  ],
                ),
              ),
              
              // Số liệu
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    currencyFormatter.format(product['totalRevenue'] ?? 0),
                    style: TextStyle(color: Colors.blue.shade700, fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'Đã bán: ${product['totalQuantity'] ?? 0}',
                      style: TextStyle(color: Colors.blue.shade700, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}