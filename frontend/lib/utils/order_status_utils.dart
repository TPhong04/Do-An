import 'package:flutter/material.dart';

class OrderStatusUtils {
  static String getStatusText(String status) {
    switch (status.toLowerCase()) {
      case "pending":
        return "Chờ xác nhận";
      case "preparing":
        return "Đang chuẩn bị";
      case "shipping":
        return "Đang giao hàng";
      case "delivered":
        return "Đã giao hàng";
      case "completed":
        return "Hoàn thành";
      case "cancelled":
        return "Đã hủy";
      case "failed":
        return "Thất bại";
      case "returned":
        return "Đã trả hàng";
      default:
        return status;
    }
  }

  static Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case "pending":
        return Colors.orange;
      case "preparing":
        return Colors.blue;
      case "shipping":
        return Colors.purple;
      case "delivered":
        return Colors.green;
      case "completed":
        return Colors.teal;
      case "cancelled":
        return Colors.grey;
      case "failed":
        return Colors.red;
      case "returned":
        return Colors.brown;
      default:
        return Colors.blueGrey;
    }
  }

  static IconData getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case "pending":
        return Icons.schedule;
      case "preparing":
        return Icons.inventory_2;
      case "shipping":
        return Icons.local_shipping;
      case "delivered":
        return Icons.check_circle;
      case "completed":
        return Icons.verified;
      case "cancelled":
        return Icons.cancel;
      case "failed":
        return Icons.error;
      case "returned":
        return Icons.keyboard_return;
      default:
        return Icons.help_outline;
    }
  }

  static String getNotificationTitle(String status) {
    switch (status.toLowerCase()) {
      case "pending":
        return "Đơn hàng đã đặt";
      case "preparing":
        return "Đơn hàng đang chuẩn bị";
      case "shipping":
        return "Đơn hàng đang giao";
      case "delivered":
        return "Giao hàng thành công";
      case "completed":
        return "Đơn hàng hoàn tất";
      case "cancelled":
        return "Đơn hàng đã hủy";
      case "failed":
        return "Giao hàng thất bại";
      default:
        return "Cập nhật đơn hàng";
    }
  }

  static String getNotificationMessage(String orderId, String status) {
    final shortId = orderId.length > 6 ? orderId.substring(orderId.length - 6).toUpperCase() : orderId;
    switch (status.toLowerCase()) {
      case "pending":
        return "Đơn hàng #$shortId đã được tiếp nhận và đang chờ xác nhận.";
      case "preparing":
        return "Đơn hàng #$shortId đang được cửa hàng đóng gói.";
      case "shipping":
        return "Đơn hàng #$shortId đã được giao cho đơn vị vận chuyển.";
      case "delivered":
        return "Đơn hàng #$shortId đã được giao tới bạn thành công.";
      case "completed":
        return "Đơn hàng #$shortId đã hoàn tất. Cảm ơn bạn đã mua sắm!";
      case "cancelled":
        return "Đơn hàng #$shortId đã được hủy.";
      case "failed":
        return "Rất tiếc, đơn hàng #$shortId đã giao không thành công.";
      default:
        return "Đơn hàng #$shortId có cập nhật mới: ${getStatusText(status)}";
    }
  }
}
