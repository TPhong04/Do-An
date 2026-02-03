// ignore_for_file: unused_import

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; 
import '../services/api_service.dart';

import 'cart_screen.dart';
import 'checkout_screen.dart';
import '../services/cart_service.dart';
import '../widgets/app_notification.dart';

// ==========================================
// 1. MODELS (GIỮ NGUYÊN 100%)
// ==========================================
class Product {
  final String id;
  final String productname;
  final String description;
  final double basePrice;
  final List<String> images;
  final Map<String, dynamic> specifications;
  final String category;
  final String brand;
  final String gender;
  final List<ProductVariant> variants;

  Product({
    required this.id,
    required this.productname,
    required this.description,
    required this.basePrice,
    required this.images,
    required this.specifications,
    required this.category,
    required this.brand,
    required this.gender,
    required this.variants,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    String _getNestedName(dynamic field, String defaultName) {
      if (field == null) return defaultName;
      if (field is Map) {
        if (field.containsKey('categoryname')) {
          return field['categoryname'] as String? ?? defaultName;
        }
        if (field.containsKey('brandname')) {
          return field['brandname'] as String? ?? defaultName;
        }
      }
      if (field is String) return field;
      return defaultName;
    }

    Map<String, dynamic> specData;
    final specsRaw = json['specifications'];
    if (specsRaw is Map) {
      specData = Map<String, dynamic>.from(specsRaw);
    } else {
      specData = {};
    }

    List<ProductVariant> variantsList = [];
    if (json['variants'] != null && json['variants'] is List) {
      variantsList = (json['variants'] as List)
          .map((v) => ProductVariant.fromJson(v))
          .toList();
    }

    return Product(
      id: json['_id'] as String? ?? 'NO_ID',
      productname: json['productname'] as String? ?? 'Sản phẩm không tên',
      description: json['description'] as String? ?? 'Không có mô tả',
      basePrice: (json['basePrice'] as num?)?.toDouble() ?? 0.0,
      images: List<String>.from(json['images'] ?? []),
      specifications: specData,
      category: _getNestedName(json['category'], 'N/A'),
      brand: _getNestedName(json['brand'], 'N/A'),
      gender: _getNestedName(json['gender'], 'Unisex'),
      variants: variantsList,
    );
  }
}

class ProductVariant {
  final String id;
  final String color;
  final String? size;
  final double price;
  final int stock;
  final String sku;
  final bool hasSerial;

  ProductVariant({
    required this.id,
    required this.color,
    this.size,
    required this.price,
    required this.stock,
    required this.sku,
    this.hasSerial = false,
  });

  factory ProductVariant.fromJson(Map<String, dynamic> json) {
    return ProductVariant(
      id: json['_id'] as String,
      color: (json['color'] is Map) ? (json['color']['name'] ?? '') : (json['color'] ?? ''),
      size: json['size'] as String?,
      price: (json['price'] is num) ? (json['price'] as num).toDouble() : 0.0,
      stock: json['stock'] as int? ?? 0,
      sku: json['sku'] as String? ?? '',
      hasSerial: json['hasSerial'] ?? false,
    );
  }
}

// ==========================================
// 2. WIDGET CHÍNH
// ==========================================
class ProductDetailWidget extends StatefulWidget {
  final String productId;

  const ProductDetailWidget({super.key, required this.productId});

  @override
  State<ProductDetailWidget> createState() => _ProductDetailWidgetState();
}

class _ProductDetailWidgetState extends State<ProductDetailWidget> {
  // --- STATE VARIABLES (GIỮ NGUYÊN) ---
  Product? _product;
  bool _isLoading = true;
  String? _error;
  ProductVariant? _selectedVariant;
  int _quantity = 1;
  bool _isAddingToCart = false;
List<String> existingImageUrls = [];

  @override
  void initState() {
    super.initState();
    _fetchProductDetail();
  }

  // --- LOGIC FETCH DATA (GIỮ NGUYÊN) ---
  Future<void> _fetchProductDetail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final url = Uri.parse("${ApiService.baseUrl}/products/${widget.productId}");
      final res = await http.get(url);

      if (res.statusCode == 200) {
        final Map<String, dynamic> responseData = jsonDecode(res.body);
        final Map<String, dynamic>? productData = responseData['data'];

        if (productData != null) {
          final product = Product.fromJson(productData);
          
          setState(() {
            _product = product;
            if (product.variants.isNotEmpty) {
              _selectedVariant = product.variants.first;
            }
          });
        } else {
          _error = "Dữ liệu sản phẩm bị thiếu hoặc không đúng định dạng.";
        }
      } else {
        final errorData = jsonDecode(res.body);
        _error = "Không tìm thấy sản phẩm: ${errorData['message'] ?? 'Lỗi không xác định'}";
      }
    } catch (e) {
      _error = "Lỗi kết nối: ${e.toString()}";
      debugPrint("Lỗi tải chi tiết sản phẩm: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (_product != null && _product!.images.isNotEmpty) {
            existingImageUrls = List<String>.from(
              _product!.images.map((img) {
                String imgStr = img.toString();
                return imgStr.startsWith("http")
                    ? imgStr
                    : "${ApiService.imageUrl}$imgStr";
              })
            );
          }
        });
      }
    }
  }

  // --- LOGIC ADD TO CART (GIỮ NGUYÊN) ---
  Future<void> _addToCart() async {
    String variantId;
    if (_selectedVariant != null) {
      variantId = _selectedVariant!.id;
    } else if (_product != null && _product!.variants.isEmpty) {
      variantId = _product!.id;
    } else {
      AppNotificationService.show('Vui lòng chọn phiên bản sản phẩm', type: AppNotificationType.warning);
      return;
    }

    setState(() {
      _isAddingToCart = true;
    });

    bool success = false;
    try {
      success = await CartService.addToCart(
        productId: _product!.id,
        variantId: variantId,
        quantity: _quantity,
      );
    } catch (e) {
      print("❌ Exception khi gọi CartService: $e");
    }

    if (mounted) {
      setState(() {
        _isAddingToCart = false;
      });
    }

    if (mounted) {
      if (success) {
        AppNotificationService.show('Đã thêm vào giỏ hàng!', type: AppNotificationType.success, duration: const Duration(milliseconds: 1500));

        await Future.delayed(const Duration(milliseconds: 1500));

        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CartScreen()),
          );
        }
      } else {
        AppNotificationService.show('Thêm thất bại, vui lòng thử lại', type: AppNotificationType.error, duration: const Duration(seconds: 2));
      }
    }
  }

  // --- LOGIC MUA NGAY (GIỮ NGUYÊN) ---
  void _buyNow() async {
    String variantId;
    double currentPrice;

    if (_selectedVariant != null) {
      variantId = _selectedVariant!.id;
      currentPrice = _selectedVariant!.price;
    } else if (_product != null && _product!.variants.isEmpty) {
      variantId = _product!.id;
      currentPrice = _product!.basePrice;
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn phiên bản sản phẩm')),
      );
      return;
    }

    final Map<String, dynamic> itemToCheckout = {
      'productId': _product!.id,
      'variantId': variantId,
      'productName': _product!.productname,
      'quantity': _quantity,
      'price': currentPrice,
      'image': _product!.images.isNotEmpty ? _product!.images.first : null,
    };

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => CheckoutScreen(
            itemsToCheckout: [itemToCheckout] 
          ),
        ),
      );
    }
  }

  // ==========================================
  // 3. UI BUILDERS
  // ==========================================

  Widget _buildSpecifications(Map<String, dynamic> specs, bool isDark) {
    final theme = Theme.of(context);
    final cleanedSpecs = <String, String>{};
    specs.forEach((key, value) {
      String displayValue;
      if (value == null) {
        displayValue = 'N/A';
      } else if (value is Map || value is List) {
        displayValue = jsonEncode(value);
      } else {
        displayValue = value.toString();
      }

      if (displayValue.trim().isNotEmpty && displayValue != 'N/A') {
        cleanedSpecs[key] = displayValue;
      }
    });

    if (cleanedSpecs.isEmpty) {
      return Text("Không có thông số kỹ thuật.", style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "THÔNG SỐ KỸ THUẬT",
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.secondary, letterSpacing: 1.2),
        ),
        Divider(color: Theme.of(context).dividerColor),
        ...cleanedSpecs.entries.map((e) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 6.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 130,
                    child: Text(
                      "${e.key}:",
                      style: TextStyle(fontWeight: FontWeight.w600, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7)),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      e.value,
                      style: TextStyle(color: theme.textTheme.bodyMedium?.color),
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }

  Widget _buildVariantSelector(bool isDark) {
    final theme = Theme.of(context);
    if (_product == null || _product!.variants.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "CHỌN PHIÊN BẢN:",
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: theme.textTheme.bodyMedium?.color),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: _product!.variants.map((variant) {
            bool isSelected = _selectedVariant?.id == variant.id;
            bool outOfStock = variant.stock <= 0;
            
            return InkWell(
              onTap: outOfStock ? null : () {
                setState(() {
                  _selectedVariant = variant;
                  _quantity = 1;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: outOfStock 
                      ? theme.disabledColor.withOpacity(0.1)
                      : isSelected 
                          ? theme.colorScheme.secondary.withOpacity(0.1) 
                          : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: outOfStock
                        ? theme.disabledColor.withOpacity(0.3)
                        : isSelected 
                            ? theme.colorScheme.secondary 
                            : Theme.of(context).dividerColor,
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: isSelected ? [
                     BoxShadow(color: theme.colorScheme.secondary.withOpacity(0.3), blurRadius: 8, spreadRadius: 1)
                  ] : [],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      variant.color.toUpperCase(),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: outOfStock 
                            ? theme.textTheme.bodyMedium?.color?.withOpacity(0.3)
                            : isSelected 
                                ? theme.colorScheme.secondary 
                                : theme.textTheme.bodyMedium?.color,
                        decoration: outOfStock ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    if (variant.size != null)
                      Text(
                        "Size: ${variant.size}",
                        style: TextStyle(
                          fontSize: 12,
                          color: outOfStock
                              ? theme.textTheme.bodyMedium?.color?.withOpacity(0.4)
                              : theme.textTheme.bodyMedium?.color?.withOpacity(0.7),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "${NumberFormat.currency(locale: 'vi_VN', symbol: '').format(variant.price)}đ",
                          style: TextStyle(
                            color: outOfStock
                                ? theme.textTheme.bodyMedium?.color?.withOpacity(0.4)
                                : theme.colorScheme.secondary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (variant.hasSerial)
                          const Icon(Icons.qr_code_scanner, size: 12, color: Colors.blue),
                      ],
                    ),
                    if (outOfStock)
                      const Padding(
                        padding: EdgeInsets.only(top: 4),
                        child: Text(
                          "HẾT HÀNG",
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.redAccent,
                            fontWeight: FontWeight.bold
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildQuantitySelector(bool isDark) {
    final theme = Theme.of(context);
    if (_selectedVariant == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              "Số lượng:",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: theme.textTheme.bodyMedium?.color),
            ),
            const SizedBox(width: 15),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: theme.dividerColor),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove),
                    onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                  ),
                  Text(
                    "$_quantity",
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: _quantity < (_selectedVariant?.stock ?? 0) 
                        ? () => setState(() => _quantity++) 
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 15),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: (_selectedVariant?.stock ?? 0) > 0 
                    ? Colors.greenAccent.withOpacity(0.1) 
                    : Colors.redAccent.withOpacity(0.1),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: (_selectedVariant?.stock ?? 0) > 0 
                      ? Colors.greenAccent.withOpacity(0.3) 
                      : Colors.redAccent.withOpacity(0.3)
                ),
              ),
              child: Text(
                "Kho: ${_selectedVariant?.stock ?? 0}",
                style: TextStyle(
                  color: (_selectedVariant?.stock ?? 0) > 0 ? Colors.greenAccent : Colors.redAccent, 
                  fontSize: 13, 
                  fontWeight: FontWeight.bold
                ),
              ),
            ),
          ],
        ),
        if (_selectedVariant?.hasSerial == true)
          Padding(
            padding: const EdgeInsets.only(top: 8.0),
            child: Row(
              children: const [
                Icon(Icons.info_outline, size: 14, color: Colors.blue),
                SizedBox(width: 4),
                Text(
                  "Sản phẩm quản lý theo Serial (Chính hãng)",
                  style: const TextStyle(color: Colors.blue, fontSize: 11, fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor, 
      body: Stack(
        children: [
          // Bỏ hiệu ứng hạt

          // NỘI DUNG CHÍNH
          Column(
            children: [
              AppBar(
                title: Text("CHI TIẾT SẢN PHẨM", style: TextStyle(color: theme.colorScheme.primary, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                backgroundColor: Colors.transparent, 
                elevation: 0,
                centerTitle: true,
                leading: IconButton(
                  icon: Icon(Icons.arrow_back_ios_new, color: theme.iconTheme.color),
                  onPressed: () => Navigator.pop(context),
                ),
              ),

              Expanded(
                child: _isLoading
                  ? Center(child: CircularProgressIndicator(color: theme.colorScheme.primary))
                  : _error != null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.error_outline, size: 64, color: theme.colorScheme.error),
                              const SizedBox(height: 20),
                              Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: theme.textTheme.bodyMedium?.color)),
                              const SizedBox(height: 10),
                              ElevatedButton(
                                onPressed: _fetchProductDetail,
                                style: ElevatedButton.styleFrom(backgroundColor: theme.colorScheme.primary, foregroundColor: theme.colorScheme.onPrimary),
                                child: const Text("Thử lại"),
                              )
                            ],
                          ),
                        )
                      : _product == null
                          ? Center(child: Text("Không tìm thấy dữ liệu.", style: TextStyle(color: theme.textTheme.bodyMedium?.color)))
                          : SingleChildScrollView(
                              padding: const EdgeInsets.all(20.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  
                                  // HÌNH ẢNH
                                  if (_product!.images.isNotEmpty)
                                    Container(
                                      height: 300, 
                                      width: double.infinity, 
                                      decoration: BoxDecoration(
                                        color: isDark ? Colors.black.withOpacity(0.4) : theme.cardColor,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(color: theme.dividerColor),
                                      ),
                                      clipBehavior: Clip.antiAlias, 
                                      child: Center( 
                                       child: Image.network(
  existingImageUrls.isNotEmpty 
      ? existingImageUrls.first 
      : "https://via.placeholder.com/150",
  fit: BoxFit.contain,
  errorBuilder: (context, error, stackTrace) =>
      SizedBox(
        height: 200,
        child: Center(
          child: Icon(Icons.broken_image, size: 100, color: theme.iconTheme.color),
        ),
      ),
),

                                      ),
                                    ),
                                  const SizedBox(height: 25),
                                  
                                  // TÊN SẢN PHẨM
                                  Text(
                                    _product!.productname.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w900,
                                      color: theme.textTheme.bodyMedium?.color,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                  const SizedBox(height: 15),
                                  
                                  // THƯƠNG HIỆU & DANH MỤC
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: isDark ? Colors.black.withOpacity(0.4) : theme.cardColor,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border(
                                        left: BorderSide(color: theme.colorScheme.primary, width: 4),
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        // Dòng Thương hiệu
                                        RichText(
                                          text: TextSpan(
                                            children: [
                                              TextSpan(
                                                text: "Thương hiệu:  ",
                                                style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), fontSize: 15),
                                              ),
                                              TextSpan(
                                                text: _product!.brand,
                                                style: TextStyle(color: theme.textTheme.bodyMedium?.color, fontSize: 16, fontWeight: FontWeight.bold),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 8), 
                                        // Dòng Danh mục
                                        RichText(
                                          text: TextSpan(
                                            children: [
                                              TextSpan(
                                                text: "Danh mục:       ", 
                                                style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), fontSize: 15),
                                              ),
                                              TextSpan(
                                                text: _product!.category,
                                                style: TextStyle(color: theme.colorScheme.primary, fontSize: 16, fontWeight: FontWeight.bold),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  
                                  // GIÁ GỐC
                                  Text(
                                    "${NumberFormat.currency(locale: 'vi_VN', symbol: 'VNĐ').format(_product!.basePrice)}",
                                    style: TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: theme.colorScheme.secondary,
                                    ),
                                  ),
                                  
                                  Divider(color: theme.dividerColor, height: 40),
                                  
                                  // CHỌN VARIANT & SỐ LƯỢNG
                                  _buildVariantSelector(isDark),
                                  const SizedBox(height: 20),
                                  _buildQuantitySelector(isDark),
                                  
                                  const SizedBox(height: 40),

                                  // ===========================================
                                  // 🔥 ĐÃ CHUYỂN LÊN: MÔ TẢ & SPECIFICATIONS
                                  // ===========================================
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: isDark ? Colors.black.withOpacity(0.4) : theme.cardColor,
                                      borderRadius: BorderRadius.circular(15),
                                      border: Border.all(color: theme.dividerColor),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "MÔ TẢ SẢN PHẨM",
                                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          _product?.description ?? "",
                                          style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), height: 1.5, fontSize: 15),
                                        ),
                                        Divider(color: theme.dividerColor, height: 40),
                                        _buildSpecifications(_product!.specifications, isDark),
                                      ],
                                    ),
                                  ),
                                  
                                  const SizedBox(height: 40),
                                  
                                  // ===========================================
                                  // 🔥 ĐÃ CHUYỂN XUỐNG: 2 NÚT BẤM
                                  // ===========================================
                                  SizedBox(
                                    height: 55,
                                    child: Builder(
                                      builder: (context) {
                                        // Điều kiện để các nút hoạt động (có sản phẩm, có variant, còn hàng)
                                        final bool canAct = _product != null &&
                                                           ((_selectedVariant != null && _selectedVariant!.stock > 0) ||
                                                            _product!.variants.isEmpty);
                                        
                                        // Điều kiện riêng cho nút thêm giỏ (không đang loading)
                                        final bool canAdd = canAct && !_isAddingToCart;
                                        
                                        return Row(
                                          children: [
                                            // NÚT 1: THÊM VÀO GIỎ (MÀU VÀNG)
                                            Expanded(
                                              child: ElevatedButton.icon(
                                                onPressed: canAdd ? _addToCart : null,
                                                icon: _isAddingToCart
                                                    ? const SizedBox(
                                                      width: 24,
                                                      height: 24,
                                                      child: CircularProgressIndicator(strokeWidth: 2),
                                                    )
                                                    : Icon(Icons.shopping_cart_checkout, color: theme.colorScheme.onSecondary, size: 22),
                                                label: Text(
                                                  _isAddingToCart ? "XỬ LÝ..." : "THÊM GIỎ",
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.bold,
                                                    color: theme.colorScheme.onSecondary,
                                                  ),
                                                ),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: theme.colorScheme.secondary,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  disabledBackgroundColor: Colors.grey.withOpacity(0.3),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 15), // Khoảng cách giữa 2 nút

                                            // NÚT 2: MUA NGAY (MÀU CYAN)
                                            Expanded(
                                              child: ElevatedButton.icon(
                                                onPressed: canAct ? _buyNow : null,
                                                icon: Icon(Icons.flash_on, color: theme.colorScheme.onPrimary, size: 22),
                                                label: Text(
                                                  "MUA NGAY",
                                                  style: TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.bold,
                                                    color: theme.colorScheme.onPrimary,
                                                  ),
                                                ),
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: theme.colorScheme.primary, 
                                                  elevation: 10,
                                                  shadowColor: theme.colorScheme.primary.withOpacity(0.5),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(12),
                                                  ),
                                                  disabledBackgroundColor: Colors.grey.withOpacity(0.3),
                                                ),
                                              ),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                  ),
                                  
                                  const SizedBox(height: 50),
                                ],
                              ),
                            ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
