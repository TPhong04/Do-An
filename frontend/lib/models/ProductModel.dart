class ProductModel {
  final String id;
  final String productname;
  final String description;
  final double basePrice;
  final List<String> images;
  final Map<String, dynamic> specifications;
  final String category;
  final String brand;
  final String gender;

  ProductModel({
    required this.id,
    required this.productname,
    required this.description,
    required this.basePrice,
    required this.images,
    required this.specifications,
    required this.category,
    required this.brand,
    required this.gender,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    String getNestedName(dynamic field, String defaultName) {
      if (field == null) return defaultName;
      if (field is Map) {
        return field['categoryname'] ?? field['brandname'] ?? field['name'] ?? field['productname'] ?? defaultName;
      }
      return field.toString();
    }

    return ProductModel(
      id: json['_id']?.toString() ?? '',
      productname: json['productname']?.toString() ?? json['productName']?.toString() ?? json['name']?.toString() ?? 'Sản phẩm không tên',
      description: json['description']?.toString() ?? '',
      basePrice: (json['basePrice'] as num?)?.toDouble() ?? 0.0,
      images: json['images'] != null ? List<String>.from(json['images']) : [],
      specifications: json['specifications'] is Map ? Map<String, dynamic>.from(json['specifications']) : {},
      category: getNestedName(json['category'], 'N/A'),
      brand: getNestedName(json['brand'], 'N/A'),
      gender: getNestedName(json['gender'], 'Unisex'),
    );
  }
}

class ProductVariantModel {
  final String id;
  final String? color;
  final String? size;
  final double price;
  final double costPrice;
  final int stock;
  final String sku;
  final ProductModel? product;
  final bool hasSerial;

  ProductVariantModel({
    required this.id,
    this.color,
    this.size,
    required this.price,
    required this.costPrice,
    required this.stock,
    required this.sku,
    this.product,
    this.hasSerial = false,
  });

  factory ProductVariantModel.fromJson(Map<String, dynamic> json) {
    return ProductVariantModel(
      id: json['_id']?.toString() ?? '',
      color: json['color'] is Map ? (json['color']['name'] ?? json['color']['colorName']) : json['color']?.toString(),
      size: json['size']?.toString(),
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      costPrice: (json['costPrice'] as num?)?.toDouble() ?? 0.0,
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      sku: json['sku']?.toString() ?? '',
      product: json['product'] != null && json['product'] is Map 
          ? ProductModel.fromJson(json['product']) 
          : null,
      hasSerial: json['hasSerial'] ?? false,
    );
  }
}
