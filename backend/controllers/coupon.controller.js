import Coupon from "../models/coupon.model.js";

// --- BƯỚC 2: APPLY COUPON LOGIC ---
export const applyCoupon = async (req, res) => {
  try {
    const { code, totalCart } = req.body;
    const userId = req.user.id;

    if (!code || !totalCart) {
      return res.status(400).json({
        isValid: false,
        message: "Thiếu thông tin mã giảm giá hoặc tổng tiền",
      });
    }

    if (!userId) {
      return res.status(401).json({
        isValid: false,
        message: "Vui lòng đăng nhập để sử dụng mã giảm giá",
      });
    }

    // 1. Kiểm tra mã có tồn tại và is_active?
    const coupon = await Coupon.findOne({ code: code.toUpperCase() });

    if (!coupon) {
      return res.status(404).json({
        isValid: false,
        message: "Mã giảm giá không tồn tại",
      });
    }

    if (!coupon.is_active) {
      return res.status(400).json({
        isValid: false,
        message: "Mã giảm giá hiện không hoạt động",
      });
    }

    // 2. Kiểm tra ngày hết hạn
    const now = new Date();
    if (coupon.expiration_date < now) {
      return res.status(400).json({
        isValid: false,
        message: "Mã giảm giá đã hết hạn",
      });
    }

    // 3. Kiểm tra số lượng sử dụng tổng thể
    if (coupon.used_count >= coupon.usage_limit) {
      return res.status(400).json({
        isValid: false,
        message: "Mã giảm giá đã hết lượt sử dụng",
      });
    }

    // 4. Kiểm tra user đã dùng mã này chưa
    if (coupon.users_used.map(id => id.toString()).includes(userId.toString())) {
      return res.status(400).json({
        isValid: false,
        message: "Bạn đã sử dụng mã này rồi",
      });
    }

    // 5. Kiểm tra giá trị đơn hàng tối thiểu
    if (totalCart < coupon.min_order_value) {
      return res.status(400).json({
        isValid: false,
        message: `Đơn hàng tối thiểu để áp dụng mã này là ${coupon.min_order_value.toLocaleString("vi-VN")}đ`,
      });
    }

    // 6. Tính toán số tiền giảm
    let discountAmount = 0;
    if (coupon.type === "percent") {
      discountAmount = (totalCart * coupon.value) / 100;
      // Áp dụng mức giảm tối đa nếu có
      if (coupon.max_discount_amount > 0 && discountAmount > coupon.max_discount_amount) {
        discountAmount = coupon.max_discount_amount;
      }
    } else {
      discountAmount = coupon.value;
    }

    // Đảm bảo số tiền giảm không vượt quá tổng giá trị đơn hàng
    if (discountAmount > totalCart) {
      discountAmount = totalCart;
    }

    const finalPrice = totalCart - discountAmount;

    return res.status(200).json({
      isValid: true,
      discountAmount,
      finalPrice,
      message: "Áp dụng mã giảm giá thành công",
    });
  } catch (error) {
    console.error("Apply Coupon Error:", error);
    return res.status(500).json({
      isValid: false,
      message: "Lỗi hệ thống khi áp dụng mã giảm giá",
    });
  }
};

// --- BƯỚC 3: ADMIN CRUD ---

// Tạo mã mới
export const createCoupon = async (req, res) => {
  try {
    const { value, usage_limit, expiration_date, code } = req.body;

    // Validation bổ sung
    if (!code || value <= 0 || usage_limit <= 0) {
      return res.status(400).json({
        success: false,
        message: "Mã, giá trị giảm và số lượng phải lớn hơn 0",
      });
    }

    if (new Date(expiration_date) <= new Date()) {
      return res.status(400).json({
        success: false,
        message: "Ngày hết hạn phải ở tương lai",
      });
    }

    const newCoupon = new Coupon({
      ...req.body,
      createdBy: req.user.id,
    });
    await newCoupon.save();

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('coupon:update', { action: 'create', data: newCoupon });
    }

    res.status(201).json({
      success: true,
      message: "Tạo mã giảm giá thành công",
      data: newCoupon,
    });
  } catch (error) {
    res.status(400).json({
      success: false,
      message: error.message || "Lỗi khi tạo mã giảm giá",
    });
  }
};

// Lấy danh sách mã
export const getCoupons = async (req, res) => {
  try {
    const coupons = await Coupon.find()
      .populate("createdBy", "username email")
      .sort({ createdAt: -1 });
    res.status(200).json({
      success: true,
      data: coupons,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: "Lỗi khi lấy danh sách mã giảm giá",
    });
  }
};

// Cập nhật mã
export const updateCoupon = async (req, res) => {
  try {
    const { id } = req.params;
    const updatedCoupon = await Coupon.findByIdAndUpdate(id, req.body, {
      new: true,
      runValidators: true,
    });
    if (!updatedCoupon) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy mã giảm giá",
      });
    }

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('coupon:update', { action: 'update', data: updatedCoupon });
    }

    res.status(200).json({
      success: true,
      message: "Cập nhật mã giảm giá thành công",
      data: updatedCoupon,
    });
  } catch (error) {
    res.status(400).json({
      success: false,
      message: error.message || "Lỗi khi cập nhật mã giảm giá",
    });
  }
};

// Xóa mã
export const deleteCoupon = async (req, res) => {
  try {
    const { id } = req.params;
    const deletedCoupon = await Coupon.findByIdAndDelete(id);

    if (!deletedCoupon) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy mã giảm giá",
      });
    }

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('coupon:update', { action: 'delete', id });
    }

    res.status(200).json({
      success: true,
      message: "Xóa mã giảm giá thành công",
    });
  } catch (error) {
    res.status(400).json({
      success: false,
      message: "Lỗi khi xóa mã giảm giá",
    });
  }
};
