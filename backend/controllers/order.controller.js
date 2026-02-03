import { Order } from "../models/order.model.js";
import { Cart } from "../models/cart.model.js";
import { ProductVariant } from "../models/products.model.js";
import Coupon from "../models/coupon.model.js";
import Serial from "../models/serial.model.js";
import InventoryHistory from "../models/inventoryHistory.model.js";
import OutboundOrder from "../models/outboundOrder.model.js";
import mongoose from "mongoose";
import { logActivity } from "../utils/logger.js";

// Tạo đơn hàng mới
export const createOrder = async (req, res) => {
  try {
    const userId = req.user.id;
    const { 
      customerName, 
      customerPhone,
      customerEmail,
      deliveryAddress, 
      note, 
      paymentMethod,
      // Các trường mới thêm để hỗ trợ Mua ngay & Pickup
      items, 
      shippingMethod, 
      pickupStore, 
      pickupDate,
      couponCode,
      discountAmount 
    } = req.body;

    // 1. Validate thông tin người nhận
    // Lưu ý: Nếu chọn 'pickup' thì deliveryAddress có thể là địa chỉ cửa hàng
    if (!customerName || !customerPhone || !deliveryAddress) {
      return res.status(400).json({
        success: false,
        message: "Thiếu thông tin bắt buộc (tên, số điện thoại, địa chỉ)",
      });
    }

    let orderItems = [];
    let isFromCart = false; // Cờ để biết có cần xóa giỏ hàng sau khi đặt không

    // =========================================================
    // TRƯỜNG HỢP A: MUA NGAY (Frontend gửi danh sách items lên)
    // =========================================================
    if (items && items.length > 0) {
      // Validate từng item và lấy thông tin mới nhất từ DB
      for (const item of items) {
        const variantId = item.variantId || item.variant;
        if (!variantId || !item.quantity || item.quantity <= 0) {
             return res.status(400).json({
               success: false,
               message: "Sản phẩm không hợp lệ hoặc số lượng sai",
             });
        }

        // ⭐ Kiểm tra tồn kho thực tế
        const variant = await ProductVariant.findById(variantId)
          .populate("product")
          .populate("color", "name");
        
        if (!variant || !variant.isActive) {
          return res.status(400).json({
            success: false,
            message: `Sản phẩm ${item.productName || 'đã chọn'} không còn tồn tại`,
          });
        }

        if (variant.stock < item.quantity) {
          return res.status(400).json({
            success: false,
            message: `Sản phẩm ${variant.product?.productname || item.productName} không đủ tồn kho (Còn ${variant.stock})`,
          });
        }

        orderItems.push({
          product: variant.product._id,
          variant: variant._id,
          productName: variant.product.productname,
          productImage: (variant.images && variant.images.length > 0) ? variant.images[0] : (variant.product.images?.[0] || ""),
          color: variant.color?.name || "Mặc định",
          size: variant.size,
          sku: variant.sku || "N/A",
          price: variant.price,
          quantity: Number(item.quantity),
          totalPrice: variant.price * Number(item.quantity)
        });
      }
    } 
    // =========================================================
    // TRƯỜNG HỢP B: MUA TỪ GIỎ HÀNG (Logic cũ của bạn)
    // =========================================================
    else {
      isFromCart = true;
      const cartKey = req.body.cartKey || req.query.cartKey;
      let cart = await Cart.findOne({ user: userId });
      if (!cart && cartKey) {
        cart = await Cart.findOne({ sessionKey: cartKey });
      }
      
      if (!cart || cart.items.length === 0) {
        return res.status(400).json({
          success: false,
          message: "Giỏ hàng trống, không thể tạo đơn hàng",
        });
      }

      // Validate tồn kho (Logic cũ giữ nguyên để đảm bảo an toàn)
      const errors = [];
      for (const item of cart.items) {
        const variant = await ProductVariant.findById(item.variant);
        if (!variant || !variant.isActive) {
          errors.push({ sku: item.sku, message: "Sản phẩm không còn tồn tại" });
          continue;
        }
        if (variant.stock < item.quantity) {
          errors.push({ sku: item.sku, message: `Hết hàng (còn ${variant.stock})` });
        }
      }

      if (errors.length > 0) {
        return res.status(400).json({
          success: false,
          message: "Một số sản phẩm không khả dụng",
          errors,
        });
      }

      // Map từ CartItem sang OrderItem
      orderItems = cart.items.map(item => ({
        product: item.product,
        variant: item.variant,
        productName: item.productName,
        productImage: item.productImage,
        color: item.color,
        size: item.size,
        sku: item.sku,
        price: item.price,
        quantity: item.quantity,
        totalPrice: item.price * item.quantity // Lưu cứng giá tại thời điểm đặt
      }));
    }

    // 2. Tính toán tổng tiền
    const merchandiseTotal = orderItems.reduce((sum, item) => sum + item.totalPrice, 0);
    
    // Tính phí vận chuyển: Nếu là 'pickup' thì 0đ, ngược lại là 30k (hoặc logic khác tùy bạn)
    const shippingFee = (shippingMethod === 'pickup') ? 0 : 30000;
    
    // Áp dụng giảm giá nếu có
    const discount = Number(discountAmount) || 0;
    const finalAmount = merchandiseTotal + shippingFee - discount;

    // 3. Tạo đơn hàng mới
    const newOrder = new Order({
      user: userId,
      customerName,
      customerPhone,
      customerEmail,
      deliveryAddress, // Nếu pickup, đây sẽ là địa chỉ cửa hàng
      note,
      
      // Các trường mới
      shippingMethod: shippingMethod || 'ship',
      pickupStore,
      pickupDate,
      
      couponCode,
      discountAmount: discount,
      
      paymentMethod: paymentMethod || 'cod',
      items: orderItems,
      totalAmount: finalAmount < 0 ? 0 : finalAmount, // Đảm bảo không âm
      status: 'pending',
      paymentStatus: 'unpaid'
    });

    const savedOrder = await newOrder.save();

    // 3.5. Cập nhật lượt dùng Coupon nếu có dùng
    if (couponCode) {
      await Coupon.findOneAndUpdate(
        { code: couponCode.toUpperCase() },
        { 
          $inc: { used_count: 1 },
          $push: { users_used: userId }
        }
      );
    }

    // 4. Nếu mua từ giỏ hàng -> Xóa giỏ hàng
    if (isFromCart) {
      const cartKey = req.body.cartKey || req.query.cartKey;
      if (userId) {
        await Cart.findOneAndUpdate(
          { user: userId },
          { $set: { items: [], totalAmount: 0 } }
        );
      } else if (cartKey) {
        await Cart.findOneAndUpdate(
          { sessionKey: cartKey },
          { $set: { items: [], totalAmount: 0 } }
        );
      }
    }

    // ⭐ PHÁT TÍN HIỆU REAL-TIME: CÓ ĐƠN HÀNG MỚI
    if (global.io) {
      global.io.emit('order:new', {
        success: true,
        message: `Có đơn hàng mới từ khách hàng ${customerName}`,
        orderId: savedOrder._id,
        orderNumber: savedOrder.orderNumber,
        totalAmount: savedOrder.totalAmount
      });
    }

    res.status(201).json({
      success: true,
      message: "Đặt hàng thành công",
      data: savedOrder,
    });

  } catch (err) {
    console.error("Lỗi tạo đơn hàng:", err);
    res.status(500).json({
      success: false,
      message: "Lỗi server khi tạo đơn hàng",
      error: err.message,
    });
  }
};

// Lấy danh sách đơn hàng của tôi
export const getMyOrders = async (req, res) => {
  try {
    const orders = await Order.find({ user: req.user.id })
      .sort({ createdAt: -1 }); // Mới nhất lên đầu

    res.status(200).json({
      success: true,
      data: orders,
    });
  } catch (err) {
    res.status(500).json({
      success: false,
      message: "Lỗi lấy danh sách đơn hàng",
      error: err.message,
    });
  }
};

// Lấy chi tiết đơn hàng
export const getOrderById = async (req, res) => {
  try {
    const order = await Order.findById(req.params.orderId)
      ;

    if (!order) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy đơn hàng",
      });
    }

    // Kiểm tra quyền: chủ đơn hàng hoặc admin/staff được xem
    if (order.user !== req.user.id && !(req.user.role === "admin" || req.user.role === "staff")) {
      return res.status(403).json({
        success: false,
        message: "Bạn không có quyền xem đơn hàng này",
      });
    }

    res.status(200).json({
      success: true,
      data: order,
    });
  } catch (err) {
    res.status(500).json({
      success: false,
      message: "Lỗi lấy chi tiết đơn hàng",
      error: err.message,
    });
  }
};

// Hủy đơn hàng
export const cancelOrder = async (req, res) => {
  try {
    const order = await Order.findById(req.params.orderId);

    if (!order) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy đơn hàng",
      });
    }

    // Kiểm tra quyền (chỉ chủ đơn hàng hoặc admin mới được hủy)
    if (order.user.toString() !== req.user.id && req.user.role !== "admin") {
      return res.status(403).json({
        success: false,
        message: "Bạn không có quyền hủy đơn hàng này",
      });
    }

    // Chỉ cho phép hủy nếu đơn hàng đang ở trạng thái 'pending'
    if (order.status !== 'pending') {
      return res.status(400).json({
        success: false,
        message: "Không thể hủy đơn hàng đã được xác nhận hoặc đang giao",
      });
    }

    // Sử dụng findByIdAndUpdate để tránh lỗi VersionError khi lưu đồng thời
    const updatedOrder = await Order.findByIdAndUpdate(
      req.params.orderId,
      {
        $set: {
          status: 'cancelled',
          cancellationReason: req.body.reason || "Khách hàng hủy",
          cancelledAt: Date.now()
        }
      },
      { new: true } // Trả về document mới nhất
    );

    res.status(200).json({
      success: true,
      message: "Hủy đơn hàng thành công",
      data: updatedOrder,
    });
  } catch (err) {
    console.error("Lỗi hủy đơn hàng:", err);
    res.status(500).json({
      success: false,
      message: "Lỗi hủy đơn hàng",
      error: err.message,
    });
  }
};

// [ADMIN] Lấy tất cả đơn hàng
export const getAllOrders = async (req, res) => {
  try {
    const orders = await Order.find()
      .sort({ createdAt: -1 });

    res.status(200).json({
      success: true,
      data: orders,
    });
  } catch (err) {
    res.status(500).json({
      success: false,
      message: "Lỗi lấy danh sách đơn hàng (Admin)",
      error: err.message,
    });
  }
};

// [ADMIN] Cập nhật trạng thái đơn hàng
export const updateOrderStatus = async (req, res) => {
  const useTransaction = process.env.ENABLE_TRANSACTIONS === "true" || process.env.NODE_ENV === "production";
  
  let session = null;
  if (useTransaction) {
    session = await mongoose.startSession();
    session.startTransaction();
  }

  try {
    const { orderId } = req.params;
    const { status } = req.body;

    const order = useTransaction 
      ? await Order.findById(orderId).session(session)
      : await Order.findById(orderId);

    if (!order) {
      if (useTransaction) {
        await session.abortTransaction();
        session.endSession();
      }
      return res.status(404).json({ success: false, message: "Không tìm thấy đơn hàng" });
    }

    const oldStatus = order.status;
    
    if (status === 'confirmed' || status === 'preparing') {
      // ⭐ KIỂM TRA XEM ĐƠN HÀNG ĐÃ TỪNG ĐƯỢC XÁC NHẬN/XUẤT KHO CHƯA
      const existingOutbound = useTransaction
        ? await OutboundOrder.findOne({ referenceId: order._id }).session(session)
        : await OutboundOrder.findOne({ referenceId: order._id });
      
      if (!existingOutbound) {
        // 1. Tạo phiếu xuất kho nháp
        const outCode = `PX${Date.now()}`;
        const outbound = new OutboundOrder({
          outCode,
          type: "sale",
          referenceId: order._id,
          referenceCode: order.orderNumber,
          items: order.items.map(item => ({
            variant: item.variant,
            quantity: item.quantity,
            serials: item.serials
          })),
          createdBy: (req.user?.id?.toString?.() || req.body.createdBy || "dev-user"),
          status: "draft",
          note: `Xuất kho tự động cho đơn hàng ${order.orderNumber}`
        });

        await outbound.save({ session });

        // 2. Thực hiện trừ kho và ghi lịch sử (Logic tương tự confirmOutbound)
        for (const item of outbound.items) {
        const variant = useTransaction
          ? await ProductVariant.findById(item.variant).session(session)
          : await ProductVariant.findById(item.variant);

        if (!variant) {
          throw new Error(`Không tìm thấy sản phẩm biến thể cho item`);
        }

        // Kiểm tra tồn kho
        if (variant.stock < item.quantity) {
          throw new Error(`Sản phẩm ${variant.sku || variant._id} không đủ tồn kho`);
        }

        // Xử lý Serial
        if (variant.hasSerial) {
          if (!item.serials || item.serials.length === 0) {
            const availableSerials = useTransaction
              ? await Serial.find({ variant: variant._id, status: 'available' }).sort({ createdAt: 1 }).limit(item.quantity).session(session)
              : await Serial.find({ variant: variant._id, status: 'available' }).sort({ createdAt: 1 }).limit(item.quantity);

            if (availableSerials.length < item.quantity) {
              throw new Error(`Sản phẩm ${variant.sku} không đủ mã Serial khả dụng`);
            }

            const pickedSerials = availableSerials.map(s => s.serialNumber);
            item.serials = pickedSerials; 
            
            // Cập nhật lại Serial vào item của Order để hiển thị ở Frontend
            const orderItem = order.items.find(oi => oi.variant.toString() === item.variant.toString());
            if (orderItem) orderItem.serials = pickedSerials;

            await Serial.updateMany(
              { _id: { $in: availableSerials.map(s => s._id) } },
              { $set: { status: 'sold', order: order._id } },
              { session: useTransaction ? session : undefined }
            );
          } else {
            const serialDocs = useTransaction
              ? await Serial.find({ serialNumber: { $in: item.serials }, variant: variant._id }).session(session)
              : await Serial.find({ serialNumber: { $in: item.serials }, variant: variant._id });

            if (serialDocs.length !== item.quantity) {
              throw new Error(`Danh sách Serial của ${variant.sku} không hợp lệ`);
            }

            for (const s of serialDocs) {
              if (s.status !== 'available') throw new Error(`Serial ${s.serialNumber} không khả dụng`);
              s.status = 'sold';
              s.order = order._id;
              await s.save({ session: useTransaction ? session : undefined });
            }
          }
        }

        // Trừ kho
        const oldStock = variant.stock;
        variant.stock -= item.quantity;
        await variant.save({ session: useTransaction ? session : undefined });

        // Ghi lịch sử kho
        const history = new InventoryHistory({
          variant: variant._id,
          type: "sale",
          referenceId: outbound._id,
          referenceCode: outbound.outCode,
          changeQty: -item.quantity,
          oldStock: oldStock,
          newStock: variant.stock,
          note: `Xuất kho cho đơn hàng ${order.orderNumber}`,
        createdBy: req.user.id
        });
        await history.save({ session: useTransaction ? session : undefined });
      }

      outbound.status = "completed";
      outbound.confirmedAt = Date.now();
      await outbound.save({ session });

      order.confirmedAt = Date.now();
      
      if (global.io) {
        global.io.emit('inventory:update', { type: 'outbound', data: outbound });
      }
    }
  }

    order.status = status;
    order.handledBy = req.user.id; // Ghi nhận nhân viên xử lý
    if (status === 'delivered') order.deliveredAt = Date.now();

    if (useTransaction) {
      await order.save({ session });
      await session.commitTransaction();
    } else {
      await order.save();
    }

    // Ghi log hoạt động
    await logActivity(
      req.user.id,
      "UPDATE_ORDER_STATUS",
      "Order",
      order._id,
      `Đã cập nhật trạng thái đơn hàng #${order.orderNumber} từ ${oldStatus} sang ${status}`,
      { orderNumber: order.orderNumber, oldStatus, newStatus: status }
    );

    // ⭐ Emit realtime update cho khách hàng
    if (global.io) {
      global.io.emit('order:update', {
        id: order._id,
        userId: order.user,
        status: order.status,
        message: `Đơn hàng #${order.orderNumber} của bạn đã chuyển sang trạng thái: ${status}`
      });
    }

    res.status(200).json({
      success: true,
      message: "Cập nhật trạng thái thành công và đã xử lý kho",
      data: order,
    });
  } catch (err) {
    if (useTransaction && session) {
      await session.abortTransaction();
    }
    console.error("Lỗi cập nhật trạng thái đơn hàng:", err);
    res.status(500).json({
      success: false,
      message: err.message || "Lỗi cập nhật trạng thái",
    });
  } finally {
    if (useTransaction && session) {
      session.endSession();
    }
  }
};

// [ADMIN] Cập nhật trạng thái thanh toán
export const updatePaymentStatus = async (req, res) => {
  try {
    const { orderId } = req.params;
    const { paymentStatus } = req.body;

    const order = await Order.findByIdAndUpdate(
      orderId,
      { 
        paymentStatus,
        handledBy: req.user.id 
      },
      { new: true }
    );

    if (order) {
      await logActivity(
        req.user.id,
        "UPDATE_PAYMENT_STATUS",
        "Order",
        order._id,
        `Đã cập nhật trạng thái thanh toán đơn hàng #${order.orderNumber} sang ${paymentStatus}`,
        { orderNumber: order.orderNumber, paymentStatus }
      );
    }

    // Emit realtime update if socket.io is available
    if (global.io) {
      global.io.emit('order:update', {
        id: order._id,
        status: order.status,
        message: `Đơn hàng #${order.orderNumber} đã cập nhật trạng thái thanh toán: ${paymentStatus}`
      });
    }

    res.status(200).json({
      success: true,
      message: "Cập nhật thanh toán thành công",
      data: order,
    });
  } catch (err) {
    res.status(500).json({
      success: false,
      message: "Lỗi cập nhật thanh toán",
      error: err.message,
    });
  }
};

// [ADMIN] Xóa đơn hàng
export const deleteOrder = async (req, res) => {
  try {
    const { orderId } = req.params;
    const order = await Order.findByIdAndDelete(orderId);

    if (!order) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy đơn hàng",
      });
    }

    res.status(200).json({
      success: true,
      message: "Đã xóa đơn hàng thành công",
    });

  } catch (err) {
    res.status(500).json({
      success: false,
      message: "Lỗi khi xóa đơn hàng",
      error: err.message,
    });
  }
};

// [ADMIN] Thống kê đơn hàng
export const getOrderStats = async (req, res) => {
  try {
    const totalOrders = await Order.countDocuments();
    const pendingOrders = await Order.countDocuments({ status: 'pending' });
    const confirmedOrders = await Order.countDocuments({ status: 'confirmed' });
    const deliveredOrders = await Order.countDocuments({ status: 'delivered' }); // Hoặc 'completed' tùy DB
    const cancelledOrders = await Order.countDocuments({ status: 'cancelled' });
    
    const totalRevenue = await Order.aggregate([
      { $match: { status: 'delivered' } }, // Chỉ tính tiền đơn đã giao
      { $group: { _id: null, total: { $sum: '$totalAmount' } } },
    ]);

    res.status(200).json({
      success: true,
      data: {
        totalOrders,
        pendingOrders,
        confirmedOrders,
        deliveredOrders,
        cancelledOrders,
        totalRevenue: totalRevenue[0]?.total || 0,
      },
    });

  } catch (err) {
    res.status(500).json({
      success: false,
      message: "Lỗi thống kê",
      error: err.message,
    });
  }
};
