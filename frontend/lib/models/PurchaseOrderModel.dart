import 'ProductModel.dart';

class PurchaseOrderItemModel {
  final ProductVariantModel? variant;
  final int quantity;
  final double importPrice;
  final List<String> serials;

  PurchaseOrderItemModel({
    this.variant,
    required this.quantity,
    required this.importPrice,
    required this.serials,
  });

  factory PurchaseOrderItemModel.fromJson(Map<String, dynamic> json) {
    return PurchaseOrderItemModel(
      variant: json['variant'] != null && json['variant'] is Map
          ? ProductVariantModel.fromJson(json['variant'])
          : null,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      importPrice: (json['importPrice'] as num?)?.toDouble() ?? 0.0,
      serials: json['serials'] != null ? List<String>.from(json['serials']) : [],
    );
  }
}

class PurchaseOrderModel {
  final String id;
  final String poCode;
  final String supplier;
  final String status;
  final List<PurchaseOrderItemModel> items;
  final double totalAmount;
  final String? note;
  final Map<String, dynamic>? createdBy;
  final DateTime? createdAt;
  final DateTime? confirmedAt;

  PurchaseOrderModel({
    required this.id,
    required this.poCode,
    required this.supplier,
    required this.status,
    required this.items,
    required this.totalAmount,
    this.note,
    this.createdBy,
    this.createdAt,
    this.confirmedAt,
  });

  factory PurchaseOrderModel.fromJson(Map<String, dynamic> json) {
    return PurchaseOrderModel(
      id: json['_id']?.toString() ?? '',
      poCode: json['poCode']?.toString() ?? 'N/A',
      supplier: json['supplier']?.toString() ?? 'N/A',
      status: json['status']?.toString() ?? 'draft',
      items: json['items'] != null && json['items'] is List
          ? (json['items'] as List).map((e) => PurchaseOrderItemModel.fromJson(e)).toList()
          : [],
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      note: json['note']?.toString(),
      createdBy: json['createdBy'] is Map ? json['createdBy'] : null,
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt']) : null,
      confirmedAt: json['confirmedAt'] != null ? DateTime.tryParse(json['confirmedAt']) : null,
    );
  }
}
