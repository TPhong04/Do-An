// ignore_for_file: unused_import, unused_element

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:intl/intl.dart';

import '../services/auth_service.dart';
import '../services/api_service.dart';
import 'login_screen.dart';
import '../widgets/product_card.dart';
import '../widgets/top_header.dart';
import '../widgets/footer_widget.dart';
import 'product_detail.dart';

class HomeScreen extends StatefulWidget {
  final String? initialGenderName;
  const HomeScreen({super.key, this.initialGenderName});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool isAdmin = false;
  List _allProducts = []; 
  List _displayProducts = []; 
  bool _isLoading = true;
  String _searchKeyword = "";
  List products = [];
  String? selectedBrandId;
  String? selectedCategoryId;
  String? selectedGenderId; // Thêm biến này
  String? selectedFilterName;
  final GlobalKey<TopHeaderState> _navBarKey = GlobalKey();

  @override
  void initState() {
      super.initState();
      _loadUser();
      fetchProducts(); // lấy tất cả sản phẩm khi mở trang
    }

  void _updateSearchResults(List<dynamic>? results) {
    setState(() {
      _isLoading = false;

      if (results == null) {
        // nếu kết quả null → lấy lại toàn bộ
        fetchProducts();
      } else {
        // nếu API trả mảng rỗng → cập nhật luôn (không crash)
        products = results;
      }
    });
  }

  void _loadUser() async {
    final user = await AuthService.getUser();
    setState(() {
      isAdmin = user?['role'] == 'admin';
    });
  }

  Future<void> fetchProducts({String? brandId, String? categoryId, String? genderId}) async {
    setState(() => _isLoading = true);
    try {
      String url = "${ApiService.baseUrl}/products";
      List<String> params = [];

      if (genderId != null) {
        // Sử dụng endpoint riêng cho gender để đảm bảo chính xác
        url = "${ApiService.baseUrl}/products/gender/$genderId";
      } else {
        if (brandId != null) params.add("brand=$brandId");
        if (categoryId != null) params.add("category=$categoryId");
        // if (genderId != null) params.add("gender=$genderId");

        if (params.isNotEmpty) {
          url += "?${params.join("&")}";
        }
      }

      final res = await http.get(Uri.parse(url));
      
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        setState(() {
          var data = body['data'] ?? body; 
          if (data is List) {
            _allProducts = data;
            _displayProducts = _allProducts;
          }
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      debugPrint("Lỗi tải sản phẩm: $e");
      setState(() => _isLoading = false);
    }
  }

  void _handleSearch(String query) {
    setState(() {
      _searchKeyword = query;
      if (query.isEmpty) {
        _displayProducts = _allProducts;
      } else {
        _displayProducts = _allProducts.where((product) {
          final name = (product["productname"] ?? "").toString().toLowerCase();
          return name.contains(query.toLowerCase());
        }).toList();
      }
    });
  }

  void _handleFilterChanged(String? brandId, String? categoryId, String? genderId) {
    setState(() {
      selectedBrandId = brandId;
      selectedCategoryId = categoryId;
      selectedGenderId = genderId;
      
      if (categoryId != null) {
        final navState = _navBarKey.currentState;
        if (navState != null) {
          final category = navState.categories.firstWhere(
            (cat) => cat["_id"] == categoryId,
            orElse: () => null,
          );
          selectedFilterName = category?["categoryname"] ?? "Danh mục";
        }
      } else if (brandId != null) {
        final navState = _navBarKey.currentState;
        if (navState != null) {
          final brand = navState.brands.firstWhere(
            (br) => br["_id"] == brandId,
            orElse: () => null,
          );
          selectedFilterName = brand?["brandname"] ?? "Thương hiệu";
        }
      } else if (genderId != null) {
        final navState = _navBarKey.currentState;
        if (navState != null) {
          final gender = navState.genders.firstWhere(
            (g) => g["_id"] == genderId,
            orElse: () => null,
          );
          selectedFilterName = gender?["name"] ?? "Giới tính";
        }
      } else {
        selectedFilterName = null;
      }
    });
    fetchProducts(brandId: brandId, categoryId: categoryId, genderId: genderId);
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

          // NỘI DUNG CHÍNH
          SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 140), 

                Padding(
                  padding: const EdgeInsets.all(20.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Tiêu đề
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _searchKeyword.isNotEmpty 
                                ? "KẾT QUẢ TÌM: \"$_searchKeyword\""
                                : selectedFilterName != null
                                    ? (selectedBrandId != null 
                                        ? "THƯƠNG HIỆU ${selectedFilterName!.toUpperCase()}" 
                                        : selectedCategoryId != null 
                                            ? "DANH MỤC ${selectedFilterName!.toUpperCase()}"
                                            : "ĐỒNG HỒ ${selectedFilterName!.toUpperCase()}")
                                    : "SẢN PHẨM MỚI",
                            style: TextStyle(
                              fontSize: 24, 
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.secondary,
                              letterSpacing: 1.5
                            ),
                          ),
                          if (_searchKeyword.isNotEmpty || selectedFilterName != null)
                            TextButton.icon(
                              onPressed: () {
                                _handleSearch("");
                                _handleFilterChanged(null, null, null);
                              },
                              icon: Icon(Icons.close, size: 16, color: Theme.of(context).iconTheme.color),
                              label: Text("Xóa lọc", style: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color)),
                            )
                        ],
                      ),
                      const SizedBox(height: 20),
                      
                      // Lưới sản phẩm
                      _isLoading
                          ? Center(child: CircularProgressIndicator(color: Theme.of(context).colorScheme.secondary))
                          : _displayProducts.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(40.0),
                                    child: Text("Không tìm thấy sản phẩm nào.", style: TextStyle(color: isDark ? Colors.white54 : Colors.black54)),
                                  ),
                                )
                              : GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 4, 
                                    childAspectRatio: 0.7,
                                    crossAxisSpacing: 20,
                                    mainAxisSpacing: 20,
                                  ),
                                  itemCount: _displayProducts.length,
                                  // itemBuilder: (context, index) {
                                  //   final product = _displayProducts[index];
                                  //   String imageUrl = (product["images"] != null && (product["images"] as List).isNotEmpty)
                                  //       ? (product["images"][0].startsWith("http")
                                  //           ? product["images"][0]
                                  //           : "http://localhost:5000/${product["images"][0]}")
                                  //       : "https://via.placeholder.com/150";
                                        
                                  //   return ProductCard(
                                  //     imageUrl: imageUrl,
                                  //     name: product["productname"] ?? "Không có tên",
                                  //     // FORMAT GIÁ TIỀN TẠI ĐÂY
                                  //     price: NumberFormat.currency(locale: 'vi_VN', symbol: 'VNĐ').format(product["basePrice"] ?? 0),
                                  //     onTap: () {
                                  //       Navigator.push(
                                  //         context, 
                                  //         MaterialPageRoute(
                                  //           builder: (_) => ProductDetailWidget(productId: product["_id"])
                                  //         )
                                  //       );
                                  //     },
                                  //   );
                                  // },
                                  itemBuilder: (context, index) {
  final product = _displayProducts[index];

  // XỬ LÝ DANH SÁCH ẢNH CHUẨN
  List<String> existingImageUrls = [];

  if (product["images"] is List) {
    existingImageUrls = List<String>.from(
      (product["images"] as List).map((img) {
        img = img.toString();

        // Nếu là link http/https thì trả luôn
        if (img.startsWith("http")) return img;

        // Nếu thiếu dấu / thì thêm
        if (!img.startsWith("/")) {
          img = "/$img";
        }

        return "http://localhost:5000$img";
      }),
    );
  }

  // Lấy ảnh đầu tiên hoặc dùng placeholder
  String imageUrl = existingImageUrls.isNotEmpty
      ? existingImageUrls[0]
      : "https://via.placeholder.com/150";

  return ProductCard(
    imageUrl: imageUrl,
    name: product["productname"] ?? "Sản phẩm",
    price: NumberFormat.currency(locale: 'vi_VN', symbol: 'đ')
        .format(product["basePrice"] ?? 0),
    totalStock: product["totalStock"] ?? 0,
    variantSummary: product["variantSummary"] ?? "",
    onTap: () {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProductDetailWidget(
            productId: product["_id"],
          ),
        ),
      );
    },
  );
},

                                ),
                    ],
                  ),
                ),
                const SizedBox(height: 100),
                FooterWidget(),
              ],
            ),
          ),

          // HEADER & MENU
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: TopHeader(
              key: _navBarKey,
              onSearchResults: _handleSearch,
              onFilterChanged: _handleFilterChanged,
              initialGenderName: widget.initialGenderName, // Truyền xuống TopHeader
            ),
          ),
        ],
      ),
    );
  }
}
