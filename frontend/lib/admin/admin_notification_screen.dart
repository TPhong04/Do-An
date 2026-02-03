import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import 'package:intl/intl.dart';
import '../services/realtime_service.dart';
import 'admin_dashboard.dart';

class AdminNotificationScreen extends StatefulWidget {
  const AdminNotificationScreen({super.key});

  @override
  State<AdminNotificationScreen> createState() => _AdminNotificationScreenState();
}

class _AdminNotificationScreenState extends State<AdminNotificationScreen> {
  bool _loading = true;
  final List<_AdminNotiItem> _items = [];
  Set<String> _readIds = {};
  int _markedRead = 0;

  @override
  void initState() {
    super.initState();
    _loadReadIds().then((_) => _fetch());
    RealtimeService.adminNewOrderStream.listen(_handleAdminNewOrder);
  }

  Future<void> _loadReadIds() async {
    final prefs = await SharedPreferences.getInstance();
    _readIds = (prefs.getStringList('admin_notifications_read_ids') ?? []).toSet();
  }

  void _handleAdminNewOrder(Map<String, dynamic> data) {
    final id = (data['id'] ?? '').toString();
    if (id.isEmpty) return;
    final exists = _items.any((e) => e.id == id);
    if (!exists) {
      final createdStr = (data['createdAt'] ?? DateTime.now().toIso8601String()).toString();
      DateTime dt;
      try {
        dt = DateTime.parse(createdStr).toLocal();
      } catch (_) {
        dt = DateTime.now();
      }
      final item = _AdminNotiItem(
        id: id,
        title: 'Đơn hàng mới',
        message: 'Khách ${data['customerName'] ?? 'N/A'} • ${data['customerPhone'] ?? ''}',
        time: DateFormat('dd/MM/yyyy HH:mm').format(dt),
        isRead: _readIds.contains(id),
        icon: Icons.new_releases,
        iconColor: Colors.orange,
      );
      setState(() {
        _items.insert(0, item);
      });
    }
  }

  Future<void> _persistReadIds() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('admin_notifications_read_ids', _readIds.toList());
  }

  Future<void> _fetch() async {
    try {
      final res = await ApiService.get('/order/admin/all');
      final List<_AdminNotiItem> items = [];
      if (res != null && res['success'] == true) {
        final List<dynamic> orders = res['data'] ?? [];
        for (final o in orders) {
          final status = (o['status'] ?? '').toString().toLowerCase();
          if (status == 'pending' || status == 'cancelled') {
            final id = o['_id']?.toString() ?? '';
            DateTime dt;
            try {
              dt = DateTime.parse((status == 'cancelled' ? (o['cancelledAt'] ?? o['updatedAt'] ?? o['createdAt']) : o['createdAt']).toString()).toLocal();
            } catch (_) {
              dt = DateTime.now();
            }
            final isCancelled = status == 'cancelled';
            final title = isCancelled ? 'Đơn hàng bị hủy' : 'Đơn hàng mới';
            final reason = (o['cancellationReason'] ?? '').toString();
            final shortId = id.isNotEmpty ? id.substring(0, 6).toUpperCase() : '';
            final msg = isCancelled
                ? 'Đơn #$shortId đã bị hủy${reason.isNotEmpty ? ' • $reason' : ''}'
                : 'Khách ${o['customerName'] ?? 'N/A'} • ${o['customerPhone'] ?? ''}';
            final item = _AdminNotiItem(
              id: id,
              title: title,
              message: msg,
              time: DateFormat('dd/MM/yyyy HH:mm').format(dt),
              isRead: _readIds.contains(id),
              icon: isCancelled ? Icons.cancel : Icons.new_releases,
              iconColor: isCancelled ? Colors.grey : Colors.orange,
            );
            items.add(item);
          }
        }
        items.sort((a, b) => b.time.compareTo(a.time));
      }
      if (mounted) {
        setState(() {
          _items
            ..clear()
            ..addAll(items);
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: Colors.blue.shade900, size: 20),
          onPressed: () => Navigator.pop(context, _markedRead),
        ),
        title: Text(
          'THÔNG BÁO ADMIN', 
          style: TextStyle(color: Colors.blue.shade900, fontWeight: FontWeight.bold, fontSize: 18, letterSpacing: 1.2)
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(color: Colors.blue.shade50, height: 1),
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                final unread = _items.where((i) => !i.isRead).map((i) => i.id).toList();
                for (final id in unread) {
                  _readIds.add(id);
                }
                for (final i in _items) {
                  i.isRead = true;
                }
                _markedRead += unread.length;
              });
              _persistReadIds();
            },
            child: Text('Đã đọc tất cả', style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: Colors.blue.shade700))
          : _items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.notifications_none, size: 64, color: Colors.blueGrey.shade200),
                      const SizedBox(height: 16),
                      Text('Không có thông báo mới', style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 16)),
                    ],
                  )
                )
              : RefreshIndicator(
                  onRefresh: _fetch,
                  color: Colors.blue.shade700,
                  backgroundColor: Colors.white,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: _items.length,
                    itemBuilder: (context, index) => _buildItem(_items[index]),
                  ),
                ),
    );
  }

  Widget _buildItem(_AdminNotiItem item) {
    final bool isUnread = !item.isRead;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isUnread ? Colors.blue.shade100 : Colors.transparent),
        boxShadow: [
          BoxShadow(
            color: isUnread ? Colors.blue.withOpacity(0.05) : Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          setState(() {
            if (!item.isRead) {
              item.isRead = true;
              _markedRead += 1;
              _readIds.add(item.id);
              _persistReadIds();
            }
          });
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const AdminDashboard(initialIndex: 6)), // 6 là index của Order Tab
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: item.iconColor.withOpacity(0.1), 
                  borderRadius: BorderRadius.circular(14)
                ),
                child: Icon(item.icon, color: item.iconColor, size: 26),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title, 
                            style: TextStyle(
                              color: isUnread ? Colors.blue.shade900 : Colors.blueGrey.shade700, 
                              fontWeight: isUnread ? FontWeight.bold : FontWeight.w600, 
                              fontSize: 16
                            )
                          ),
                        ),
                        if (isUnread)
                          Container(width: 8, height: 8, decoration: BoxDecoration(color: Colors.blue.shade700, shape: BoxShape.circle)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.message, 
                      style: TextStyle(color: Colors.blueGrey.shade600, fontSize: 14), 
                      maxLines: 2, 
                      overflow: TextOverflow.ellipsis
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.access_time, size: 12, color: Colors.blueGrey.shade300),
                        const SizedBox(width: 4),
                        Text(item.time, style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminNotiItem {
  final String id;
  final String title;
  final String message;
  final String time;
  bool isRead;
  final IconData icon;
  final Color iconColor;

  _AdminNotiItem({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    this.isRead = false,
    this.icon = Icons.new_releases,
    this.iconColor = Colors.orange,
  });
}
