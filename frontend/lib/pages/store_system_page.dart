import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../widgets/top_header.dart';
import '../widgets/store_item.dart';
import '../widgets/footer_widget.dart';

class StoresScreen extends StatefulWidget {
  const StoresScreen({super.key});

  @override
  State<StoresScreen> createState() => _StoresScreenState();
}

class _StoresScreenState extends State<StoresScreen> {
  // --- DỮ LIỆU CỬA HÀNG ĐẦY ĐỦ (4 CÁI) ---
  List<Map<String, dynamic>> stores = [
    {
      "name": "Showroom Cao Đẳng Viễn Đông - TP.HCM",
      "address": "Lô 2, Công viên Phần mềm Quang Trung, phường Trung Mỹ Tây, Q.12, TP. HCM",
      "phone": "028 3838 3838",
      "image": "assets/showroom_cao_dang_vien_dong.jpg", 
      "map": "https://maps.app.goo.gl/nJai9TrLsKbMP4XdA",
      "lat": 10.852440700425662, 
      "lng": 106.62836987730518,
      "distance": null, 
    },
    {
      "name": "Showroom Trung Tâm Thương Mại Gigamall",
      "address": "Đường Phạm Văn Đồng, Hiệp Bình Chánh, Thủ Đức, TP. HCM",
      "phone": "028 3838 3838",
      "image": "assets/Showroom Gigamall.jpg",
      "map": "https://maps.app.goo.gl/1CPnpq8p6bXcX82W6", 
      "lat": 10.82806099348787,
      "lng": 106.72146684736464, 
      "distance": null,
    },
    {
      "name": "Showroom VivoCity Quận 7 - TP.HCM",
      "address": "Tầng 1, TTTM Vivo City, 1058 Nguyễn Văn Linh, Quận 7, TP. HCM",
      "phone": "028 5412 5412",
      "image": "assets/Showroom SC VivoCity.jpg",
      "map": "https://maps.app.goo.gl/hufdfFvBea3sQ5Lh7",
      "lat": 10.730474537812343, 
      "lng": 106.70344041075097,
      "distance": null,
    },
    
    
  ];

  String statusMessage = "Tìm cửa hàng gần nhất";
  bool isCalculating = false;

  // --- LOGIC GPS & TÍNH KHOẢNG CÁCH ---
  Future<void> _findNearestStore() async {
    setState(() {
      isCalculating = true;
      statusMessage = "Đang lấy vị trí của bạn...";
    });

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          setState(() {
            statusMessage = "Bạn đã từ chối cấp quyền vị trí.";
            isCalculating = false;
          });
          return;
        }
      }

      Position userPosition = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);

      setState(() {
        statusMessage = "Đang tính toán khoảng cách...";
      });

      for (var store in stores) {
        if (store['lat'] != null && store['lng'] != null) {
           double distanceInMeters = Geolocator.distanceBetween(
            userPosition.latitude,
            userPosition.longitude,
            store['lat'],
            store['lng'],
          );
          store['distance'] = (distanceInMeters / 1000); 
        }
      }

      // Sắp xếp: Gần nhất lên đầu
      stores.sort((a, b) {
        if (a['distance'] == null) return 1;
        if (b['distance'] == null) return -1;
        return a['distance'].compareTo(b['distance']);
      });

      setState(() {
        statusMessage = "Đã tìm thấy! Cửa hàng gần nhất.";
        isCalculating = false;
      });

    } catch (e) {
      print("Lỗi định vị: $e");
      setState(() {
        statusMessage = "Lỗi: Không thể lấy vị trí (Hãy bật GPS).";
        isCalculating = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Lấy kích thước màn hình
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor, 
      body: Stack(
        children: [
          // Bỏ hiệu ứng hạt

          // --- LỚP 2: NỘI DUNG CHÍNH ---
          SingleChildScrollView(
            child: Column(
              children: [
                const TopHeader(initialIndex: 5,),
                // Banner tiêu đề (Trong suốt)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  decoration: BoxDecoration(color: isDark ? Colors.white.withOpacity(0.05) : Theme.of(context).cardColor, border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor))),
                  child: Column(
                    children: [
                      Text(
                        "HỆ THỐNG CỬA HÀNG",
                        style: TextStyle(
                          fontSize: 28, 
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Theme.of(context).colorScheme.primary, // Chữ trắng
                          letterSpacing: 2,
                      shadows: const [],
                        ),
                      ),
                      const SizedBox(height: 10),
                  Text(statusMessage, style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color)),
                      const SizedBox(height: 15),
                      
                      // NÚT TÌM VỊ TRÍ (Style Neon)
                      ElevatedButton.icon(
                        onPressed: isCalculating ? null : _findNearestStore,
                        icon: isCalculating 
                            ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: isDark ? Colors.black : Colors.white))
                            : Icon(Icons.my_location, color: isDark ? Colors.black : Colors.white),
                        label: Text(
                          isCalculating ? "ĐANG QUÉT..." : "TÌM CỬA HÀNG GẦN TÔI",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.secondary, // Màu nút Neon
                          foregroundColor: isDark ? Colors.black : Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 15),
                      elevation: 2,
                      shadowColor: Colors.black26,
                        ),
                      )
                    ],
                  ),
                ),

                // Danh sách cửa hàng
                Container(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  child: GridView.builder(
                    shrinkWrap: true, 
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 400,
                      mainAxisSpacing: 20,
                      crossAxisSpacing: 20,
                      childAspectRatio: 0.65, // Điều chỉnh tỷ lệ vì ảnh cao hơn
                    ),
                    itemCount: stores.length,
                    itemBuilder: (context, index) {
                      final store = stores[index];
                      return Stack(
                        children: [
                          // Thẻ StoreItem
                          SizedBox(
                            height: double.infinity,
                            child: StoreItem(
                              name: store['name'],
                              address: store['address'],
                              phone: store['phone'],
                              imageUrl: store['image'],
                              mapLink: store['map'],
                            ),
                          ),
                          // Hiển thị khoảng cách (Tem màu xanh công nghệ)
                          if (store['distance'] != null)
                            Positioned(
                              top: 10,
                              right: 10,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.secondary,
                                  borderRadius: BorderRadius.circular(20),
                              boxShadow: const [],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.near_me, size: 14, color: Colors.white),
                                    const SizedBox(width: 5),
                                    Text(
                                      "${store['distance'].toStringAsFixed(1)} km",
                                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    }
                  ),
                ),

                // Footer
                FooterWidget(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
