import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import 'order_history_screen.dart';
import '../services/realtime_service.dart';
import '../utils/order_status_utils.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  bool _isLoading = true;
  final List<NotificationItem> notifications = [];
  int _markedReadCount = 0;
  Set<String> _readIds = {};

  @override
  void initState() {
    super.initState();
    _loadReadIds().then((_) => _fetchOrderNotifications());
    RealtimeService.userOrderUpdatesStream.listen(_handleRealtimeUpdate);
  }

  Future<void> _loadReadIds() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList('notifications_read_ids') ?? [];
    setState(() {
      _readIds = list.toSet();
    });
  }

  Future<void> _persistReadIds() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('notifications_read_ids', _readIds.toList());
  }

  Future<void> _fetchOrderNotifications() async {
    try {
      final response = await ApiService.get('/order/my-orders');
      if (response != null && response['success'] == true) {
        final List<dynamic> orders = response['data'] ?? [];
        final List<NotificationItem> items = [];
        for (final o in orders) {
          final item = _mapOrderToNotification(o);
          // Hiển thị tất cả thông báo (đã đọc và chưa đọc)
          if (item != null) items.add(item);
        }
        items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        if (mounted) {
          setState(() {
            notifications
              ..clear()
              ..addAll(items);
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  NotificationItem? _mapOrderToNotification(dynamic order) {
    final id = order['_id']?.toString() ?? '';
    final status = (order['status'] ?? '').toString().toLowerCase();
    DateTime dt;
    try {
      dt = DateTime.parse(order['updatedAt'] ?? order['createdAt'] ?? DateTime.now().toIso8601String()).toLocal();
    } catch (_) {
      dt = DateTime.now();
    }

    final title = OrderStatusUtils.getNotificationTitle(status);
    final message = OrderStatusUtils.getNotificationMessage(id, status);
    final icon = OrderStatusUtils.getStatusIcon(status);
    final iconColor = OrderStatusUtils.getStatusColor(status);
    bool isRead = false;

    if (_readIds.contains(id)) {
      isRead = true;
    }

    return NotificationItem(
      id: id,
      title: title,
      message: message,
      time: _relativeTime(dt),
      isRead: isRead,
      icon: icon,
      iconColor: iconColor,
      createdAt: dt,
    );
  }

  void _handleRealtimeUpdate(Map<String, dynamic> update) {
    final id = (update['id'] ?? '').toString();
    final status = (update['status'] ?? '').toString().toLowerCase();
    if (id.isEmpty) return;
    final idx = notifications.indexWhere((n) => n.id == id);
    bool shouldUnread = status == 'pending' || status == 'preparing' || status == 'shipping';
    if (idx >= 0) {
      setState(() {
        if (shouldUnread) {
          notifications[idx].isRead = false;
        } else {
          notifications[idx].isRead = true;
          _readIds.add(id);
          _persistReadIds();
        }
      });
    } else {
      if (shouldUnread) {
        setState(() {
          notifications.insert(
            0,
            NotificationItem(
              id: id,
              title: OrderStatusUtils.getNotificationTitle(status),
              message: OrderStatusUtils.getNotificationMessage(id, status),
              time: 'Vừa xong',
              isRead: false,
              icon: OrderStatusUtils.getStatusIcon(status),
              iconColor: OrderStatusUtils.getStatusColor(status),
              createdAt: DateTime.now(),
            ),
          );
        });
      }
    }
  }

  String _relativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Vừa xong';
    if (diff.inHours < 1) return '${diff.inMinutes} phút trước';
    if (diff.inDays < 1) return '${diff.inHours} giờ trước';
    return '${diff.inDays} ngày trước';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    double screenHeight = MediaQuery.of(context).size.height;
    double screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new, color: theme.appBarTheme.iconTheme?.color ?? theme.iconTheme.color),
          onPressed: () => Navigator.pop(context, _markedReadCount),
        ),
        title: Text('THÔNG BÁO', style: theme.appBarTheme.titleTextStyle),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                final unread = notifications.where((n) => !n.isRead).length;
                for (var n in notifications) {
                  n.isRead = true;
                  _readIds.add(n.id);
                }
                _markedReadCount += unread;
                _persistReadIds();
              });
            },
            child: Text('Đánh dấu tất cả đã đọc', style: TextStyle(color: theme.colorScheme.secondary)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          // Bỏ hiệu ứng hạt

          if (_isLoading)
            Center(child: CircularProgressIndicator(color: theme.colorScheme.secondary))
          else if (notifications.isEmpty)
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.notifications_none, size: 80, color: theme.iconTheme.color?.withOpacity(0.3)),
                  const SizedBox(height: 16),
                  Text('Chưa có thông báo nào', style: theme.textTheme.bodyMedium),
                ],
              ),
            )
          else
            RefreshIndicator(
              onRefresh: _fetchOrderNotifications,
              color: theme.colorScheme.secondary,
              backgroundColor: theme.cardColor,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: notifications.length,
                itemBuilder: (context, index) {
                  final notification = notifications[index];
                  return _buildNotificationItem(notification, index, isDark);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNotificationItem(NotificationItem notification, int index, bool isDark) {
    final theme = Theme.of(context);
    final Color unreadHighlight = theme.colorScheme.secondary;
    final bool isUnread = !notification.isRead;
    return Card(
      color: isDark ? Colors.black.withOpacity(0.4) : theme.cardColor,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: (isUnread ? unreadHighlight : theme.dividerColor).withOpacity(0.5)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          setState(() {
            if (!notification.isRead) {
              notification.isRead = true;
              _markedReadCount += 1;
              _readIds.add(notification.id);
              _persistReadIds();
            }
          });
          Navigator.push(context, MaterialPageRoute(builder: (_) => const OrderHistoryScreen()));
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: notification.iconColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(notification.icon, color: notification.iconColor, size: 24),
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
                            notification.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: isUnread ? FontWeight.bold : FontWeight.w500,
                              color: theme.textTheme.bodyMedium?.color,
                            ),
                          ),
                        ),
                        if (isUnread)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondary,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      notification.message,
                      style: TextStyle(fontSize: 14, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.7), height: 1.4),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      notification.time,
                      style: TextStyle(fontSize: 12, color: theme.textTheme.bodyMedium?.color?.withOpacity(0.6)),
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

// Model cho thông báo
class NotificationItem {
  final String id;
  final String title;
  final String message;
  final String time;
  bool isRead;
  final IconData icon;
  final Color iconColor;
  final DateTime createdAt;

  NotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    this.isRead = false,
    required this.icon,
    required this.iconColor,
    required this.createdAt,
  });
}
