class OutboundOrderModel {
  final String id;
  final String outCode;
  final String type;
  final String? referenceId;
  final String? referenceCode;
  final String status;
  final List<OutboundItem> items;
  final String? reason;
  final String? note;
  final String? createdBy;
  final DateTime? createdAt;
  final DateTime? confirmedAt;

  OutboundOrderModel({
    required this.id,
    required this.outCode,
    required this.type,
    this.referenceId,
    this.referenceCode,
    required this.status,
    required this.items,
    this.reason,
    this.note,
    this.createdBy,
    this.createdAt,
    this.confirmedAt,
  });

  factory OutboundOrderModel.fromJson(Map<String, dynamic> json) {
    return OutboundOrderModel(
      id: json['_id'] ?? '',
      outCode: json['outCode'] ?? '',
      type: json['type'] ?? 'sale',
      referenceId: json['referenceId'],
      referenceCode: json['referenceCode'],
      status: json['status'] ?? 'draft',
      items: (json['items'] as List? ?? [])
          .map((i) => OutboundItem.fromJson(i))
          .toList(),
      reason: json['reason'],
      note: json['note'],
      createdBy: json['createdBy'] is Map ? json['createdBy']['username'] : json['createdBy'],
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      confirmedAt: json['confirmedAt'] != null ? DateTime.parse(json['confirmedAt']) : null,
    );
  }
}

class OutboundItem {
  final String variantId;
  final String? productName;
  final String? sku;
  final int quantity;
  final List<String> serials;

  OutboundItem({
    required this.variantId,
    this.productName,
    this.sku,
    required this.quantity,
    required this.serials,
  });

  factory OutboundItem.fromJson(Map<String, dynamic> json) {
    final variant = json['variant'];
    return OutboundItem(
      variantId: variant is Map ? variant['_id'] : variant.toString(),
      productName: variant is Map && variant['product'] is Map ? variant['product']['productname'] : null,
      sku: variant is Map ? variant['sku'] : null,
      quantity: json['quantity'] ?? 0,
      serials: List<String>.from(json['serials'] ?? []),
    );
  }
}
