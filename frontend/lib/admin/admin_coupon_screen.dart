import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/coupon_service.dart';
import '../services/realtime_service.dart';
import '../widgets/app_notification.dart';

class AdminCouponScreen extends StatefulWidget {
  const AdminCouponScreen({super.key});

  @override
  State<AdminCouponScreen> createState() => _AdminCouponScreenState();
}

class _AdminCouponScreenState extends State<AdminCouponScreen> {
  List<dynamic> _coupons = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchCoupons();
    
    // ⭐ LẮNG NGHE CẬP NHẬT REALTIME
    RealtimeService.couponUpdateStream.listen((_) {
      if (mounted && !_isLoading) {
        _fetchCoupons();
      }
    });
  }

  Future<void> _fetchCoupons() async {
    setState(() => _isLoading = true);
    final data = await CouponService.getAllCoupons();
    if (mounted) {
      setState(() {
        _coupons = data ?? [];
        _isLoading = false;
      });
    }
  }

  void _showCouponForm([Map<String, dynamic>? coupon]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CouponFormDialog(
        coupon: coupon,
        onSaved: () {
          _fetchCoupons();
          Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> _deleteCoupon(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700, size: 28),
            const SizedBox(width: 12),
            const Text("Xác nhận xóa", style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.bold)),
          ],
        ),
        content: const Text("Bạn có chắc chắn muốn xóa mã giảm giá này?", style: TextStyle(color: Color(0xFF64748B))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false), 
            child: Text("Hủy", style: TextStyle(color: Colors.grey.shade600))
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true), 
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade600),
            child: const Text("Xóa", style: TextStyle(color: Colors.white))
          ),
        ],
      ),
    );

    if (confirm == true) {
      final res = await CouponService.deleteCoupon(id);
      if (res['success'] == true) {
        AppNotificationService.show("Xóa thành công", type: AppNotificationType.success);
        _fetchCoupons();
      } else {
        AppNotificationService.show(res['message'] ?? "Lỗi khi xóa", type: AppNotificationType.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(
          "QUẢN LÝ MÃ GIẢM GIÁ", 
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade800, letterSpacing: 1.2)
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blue.shade700,
        onPressed: () => _showCouponForm(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: RefreshIndicator(
        color: Colors.blue.shade700,
        onRefresh: _fetchCoupons,
        child: _isLoading
            ? Center(child: CircularProgressIndicator(color: Colors.blue.shade700))
            : _coupons.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.confirmation_number_outlined, size: 80, color: Colors.blue.shade100),
                        const SizedBox(height: 16),
                        const Text("Chưa có mã giảm giá nào", style: TextStyle(color: Color(0xFF64748B))),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(24),
                    itemCount: _coupons.length,
                    itemBuilder: (context, index) {
                      final coupon = _coupons[index];
                      DateTime? expiryDate;
                      try {
                        expiryDate = DateTime.parse(coupon['expiration_date'] ?? "");
                      } catch (_) {}
                      
                      final isExpired = expiryDate != null && expiryDate.isBefore(DateTime.now());
                      final isActive = coupon['is_active'] ?? true;
                      final isPercent = coupon['type'] == 'percent';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                          border: Border.all(
                            color: (isExpired || !isActive) ? Colors.red.shade100 : Colors.blue.shade50,
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.all(20),
                          title: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  coupon['code'],
                                  style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold, fontSize: 18),
                                ),
                              ),
                              const SizedBox(width: 12),
                              if (isExpired || !isActive)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(6)),
                                  child: Text(
                                    !isActive ? "ĐÃ ẨN" : "HẾT HẠN",
                                    style: TextStyle(color: Colors.red.shade700, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 12),
                              Text(
                                "Giảm: ${coupon['value']}${isPercent ? '%' : 'đ'} (Tối đa: ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(coupon['max_discount_amount'] ?? 0)})",
                                style: const TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.w500),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Đơn tối thiểu: ${NumberFormat.currency(locale: 'vi_VN', symbol: 'đ').format(coupon['min_order_value'] ?? 0)}",
                                style: const TextStyle(color: Color(0xFF64748B), fontSize: 12),
                              ),
                              Text(
                                "Sử dụng: ${coupon['used_count']}/${coupon['usage_limit']}",
                                style: TextStyle(color: coupon['used_count'] >= coupon['usage_limit'] ? Colors.orange.shade800 : Color(0xFF64748B), fontSize: 12),
                              ),
                              Text(
                                "Hạn dùng: ${expiryDate != null ? DateFormat('dd/MM/yyyy').format(expiryDate) : 'N/A'}",
                                style: TextStyle(color: isExpired ? Colors.red.shade600 : const Color(0xFF94A3B8), fontSize: 12),
                              ),
                              const SizedBox(height: 4),
                              if (coupon['createdBy'] != null)
                                Text(
                                  "Tạo bởi: ${coupon['createdBy']['username'] ?? 'N/A'}",
                                  style: const TextStyle(color: Colors.blueGrey, fontSize: 11, fontStyle: FontStyle.italic),
                                ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: Icon(Icons.edit_outlined, color: Colors.blue.shade600),
                                onPressed: () => _showCouponForm(coupon),
                              ),
                              IconButton(
                                icon: Icon(Icons.delete_outline, color: Colors.red.shade400),
                                onPressed: () => _deleteCoupon(coupon['_id']),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}

class CouponFormDialog extends StatefulWidget {
  final Map<String, dynamic>? coupon;
  final VoidCallback onSaved;

  const CouponFormDialog({super.key, this.coupon, required this.onSaved});

  @override
  State<CouponFormDialog> createState() => _CouponFormDialogState();
}

class _CouponFormDialogState extends State<CouponFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _codeCtrl;
  late TextEditingController _valueCtrl;
  late TextEditingController _minOrderCtrl;
  late TextEditingController _maxDiscountCtrl;
  late TextEditingController _limitCtrl;
  String _type = 'percent';
  DateTime _expiry = DateTime.now().add(const Duration(days: 7));
  bool _isActive = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final c = widget.coupon;
    _codeCtrl = TextEditingController(text: c?['code'] ?? "");
    _valueCtrl = TextEditingController(text: c?['value']?.toString() ?? "");
    _minOrderCtrl = TextEditingController(text: c?['min_order_value']?.toString() ?? "0");
    _maxDiscountCtrl = TextEditingController(text: c?['max_discount_amount']?.toString() ?? "0");
    _limitCtrl = TextEditingController(text: c?['usage_limit']?.toString() ?? "");
    _type = c?['type'] ?? 'percent';
    _isActive = c?['is_active'] ?? true;
    if (c?['expiration_date'] != null) {
      _expiry = DateTime.parse(c!['expiration_date']);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final value = double.tryParse(_valueCtrl.text) ?? 0;
    final minOrder = double.tryParse(_minOrderCtrl.text) ?? 0;
    final maxDiscount = double.tryParse(_maxDiscountCtrl.text) ?? 0;
    final limit = int.tryParse(_limitCtrl.text) ?? 0;

    if (value <= 0 || limit <= 0) {
      AppNotificationService.show("Giá trị giảm và số lượng phải lớn hơn 0", type: AppNotificationType.warning);
      return;
    }

    setState(() => _isSaving = true);
    final data = {
      "code": _codeCtrl.text.toUpperCase().trim(),
      "type": _type,
      "value": value,
      "min_order_value": minOrder,
      "max_discount_amount": maxDiscount,
      "usage_limit": limit,
      "expiration_date": _expiry.toIso8601String(),
      "is_active": _isActive,
    };

    final res = widget.coupon == null
        ? await CouponService.createCoupon(data)
        : await CouponService.updateCoupon(widget.coupon!['_id'], data);

    setState(() => _isSaving = false);

    if (res['success'] == true || res['isValid'] != null) {
      AppNotificationService.show("Lưu thành công", type: AppNotificationType.success);
      widget.onSaved();
    } else {
      AppNotificationService.show(res['message'] ?? "Lỗi khi lưu", type: AppNotificationType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 24, right: 24, top: 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
              ),
              Text(
                widget.coupon == null ? "THÊM MÃ GIẢM GIÁ" : "SỬA MÃ GIẢM GIÁ",
                style: TextStyle(color: Colors.blue.shade800, fontWeight: FontWeight.bold, fontSize: 20),
              ),
              const SizedBox(height: 24),
              _buildField(_codeCtrl, "Mã Code (VD: SALE50)", Icons.confirmation_number_outlined),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _type,
                dropdownColor: Colors.white,
                style: const TextStyle(color: Color(0xFF1E293B)),
                decoration: _inputDecoration("Loại giảm giá", Icons.merge_type_outlined),
                items: const [
                  DropdownMenuItem(value: 'percent', child: Text("Phần trăm (%)")),
                  DropdownMenuItem(value: 'fixed', child: Text("Tiền mặt (VNĐ)")),
                ],
                onChanged: (val) => setState(() => _type = val!),
              ),
              const SizedBox(height: 16),
              _buildField(_valueCtrl, "Giá trị giảm", Icons.add_chart_outlined, isNumber: true),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: _buildField(_minOrderCtrl, "Đơn tối thiểu", Icons.shopping_bag_outlined, isNumber: true)),
                  const SizedBox(width: 12),
                  Expanded(child: _buildField(_maxDiscountCtrl, "Giảm tối đa", Icons.money_off_outlined, isNumber: true)),
                ],
              ),
              const SizedBox(height: 16),
              _buildField(_limitCtrl, "Số lượng phát hành", Icons.production_quantity_limits_outlined, isNumber: true),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                tileColor: const Color(0xFFF8FAFC),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: Colors.black12)),
                leading: Icon(Icons.calendar_today_outlined, color: Colors.blue.shade700),
                title: Text("Hạn sử dụng: ${DateFormat('dd/MM/yyyy').format(_expiry)}", style: const TextStyle(color: Color(0xFF1E293B))),
                trailing: Icon(Icons.edit_calendar_outlined, color: Colors.blue.shade700, size: 20),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _expiry,
                    firstDate: DateTime.now(),
                    lastDate: DateTime(2100),
                  );
                  if (picked != null) setState(() => _expiry = picked);
                },
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text("Kích hoạt mã", style: TextStyle(color: Color(0xFF1E293B), fontWeight: FontWeight.w500)),
                value: _isActive,
                activeColor: Colors.blue.shade700,
                onChanged: (val) => setState(() => _isActive = val),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade700, 
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: _isSaving 
                    ? const CircularProgressIndicator(color: Colors.white) 
                    : const Text("LƯU THÔNG TIN", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, {bool isNumber = false}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      style: const TextStyle(color: Color(0xFF1E293B)),
      decoration: _inputDecoration(label, icon),
      validator: (v) => v!.isEmpty ? "Không được để trống" : null,
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xFF64748B)),
      prefixIcon: Icon(icon, color: Colors.blue.shade700),
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.black12)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: Colors.black12)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: Colors.blue.shade300, width: 2)),
    );
  }
}
