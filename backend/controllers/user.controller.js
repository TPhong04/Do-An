import User from "../models/user.model.js";
import bcrypt from "bcrypt";
import jwt from "jsonwebtoken";
import mongoose from "mongoose";
import { sendResetCode }  from "../services/email.service.js";
import ActivityLog from "../models/activityLog.model.js";
import { Order } from "../models/order.model.js";

export const createStaff = async (req, res) => {
  try {
    const { username, email, password, phone_number, role } = req.body;

    const userExists = await User.findOne({ email });
    if (userExists)
      return res.status(400).json({ message: "Email đã tồn tại" });

    const hashedPassword = await bcrypt.hash(password, 10);
    const user = new User({
      username,
      email,
      password: hashedPassword,
      phone_number,
      role: role || "staff",
    });

    await user.save();

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('user:update', { action: 'create', data: user });
    }

    res.status(201).json({ message: "Tạo tài khoản nhân viên thành công", user });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

export const getAllUsers = async (req, res) => {
  try {
    const users = await User.find().select("-password");
    res.json(users);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

export const registerUser = async (req, res) => {
  try {
    const { username, email, password, phone_number } = req.body;

    const userExists = await User.findOne({ email });
    if (userExists)
      return res.status(400).json({ message: "Email đã tồn tại" });

    const hashedPassword = await bcrypt.hash(password, 10);
    const user = new User({
      username,
      email,
      password: hashedPassword,
      phone_number,
    });

    await user.save();
    res.status(201).json({ message: "Đăng ký thành công", user });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

export const loginUser = async (req, res) => {
  try {
    const { login, password, email, phone_number } = req.body;

    const loginInput = (login ?? email ?? phone_number ?? "").toString().trim();
    if (!loginInput || !password) {
      return res.status(400).json({ message: "Vui lòng nhập Email/SĐT và mật khẩu" });
    }

    const conditions = [{ email: loginInput }, { phone_number: loginInput }];

    const user = await User.findOne({ $or: conditions });

    if (!user)
      return res.status(404).json({ message: "Email hoặc SĐT không tồn tại" });

    if (user.isActive === false) {
      return res.status(403).json({ message: "Tài khoản của bạn đã bị khóa. Vui lòng liên hệ Admin." });
    }

    const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch) return res.status(400).json({ message: "Mật khẩu không đúng" });

    res.json({
      message: "Đăng nhập thành công",
      user: {
        id: user._id,
        username: user.username,
        email: user.email,
        role: user.role,
        phone_number: user.phone_number,
      },
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

export const getUserProfile = async (req, res) => {
  try {
    const user = await User.findById(req.user.id).select("-password");
    if (!user) return res.status(404).json({ message: "User không tồn tại" });
    res.json(user);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

export const updateUser = async (req, res) => {
  try {
    // Chỉ cho phép admin hoặc chính chủ cập nhật
    if (req.user.id !== req.params.id && req.user.role !== 'admin') {
      return res.status(403).json({ message: "Bạn không có quyền sửa thông tin người dùng này" });
    }

    const user = await User.findById(req.params.id);
    if (!user) return res.status(404).json({ message: "User không tồn tại" });

    // Nếu có gửi password mới → hash lại
    if (req.body.password) {
      req.body.password = await bcrypt.hash(req.body.password, 10);
    }

    const updated = await User.findByIdAndUpdate(req.params.id, req.body, {
      new: true,
    }).select("-password");

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('user:update', { action: 'update', id: req.params.id, data: updated });
    }

    res.json({
      message: "Cập nhật người dùng thành công",
      user: updated,
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

export const deleteUser = async (req, res) => {
  try {
    const deleted = await User.findByIdAndDelete(req.params.id);
    if (!deleted)
      return res.status(404).json({ message: "User không tồn tại" });

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('user:update', { action: 'delete', id: req.params.id });
    }

    res.json({ message: "Đã xóa user thành công" });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// [ADMIN] Lấy thống kê và lịch sử hoạt động của nhân viên
export const getStaffStats = async (req, res) => {
  try {
    const { id } = req.params;

    // 1. Kiểm tra user có tồn tại và có phải staff/admin không
    const staff = await User.findById(id).select("-password");
    if (!staff) {
      return res.status(404).json({ success: false, message: "Không tìm thấy nhân viên" });
    }

    // 2. Lấy lịch sử hoạt động gần đây (50 logs)
    const logs = await ActivityLog.find({ staff: id })
      .sort({ createdAt: -1 })
      .limit(50);

    // 3. Thống kê doanh thu từ các đơn hàng nhân viên này đã xử lý (đã giao thành công)
    const revenueStats = await Order.aggregate([
      { 
        $match: { 
          handledBy: new mongoose.Types.ObjectId(id),
          status: 'delivered' 
        } 
      },
      {
        $group: {
          _id: null,
          totalRevenue: { $sum: "$totalAmount" },
          orderCount: { $sum: 1 }
        }
      }
    ]);

    // 4. Thống kê số lượng đơn hàng theo trạng thái mà nhân viên này đã xử lý
    const orderStatusStats = await Order.aggregate([
      { 
        $match: { handledBy: new mongoose.Types.ObjectId(id) } 
      },
      {
        $group: {
          _id: "$status",
          count: { $sum: 1 }
        }
      }
    ]);

    res.json({
      success: true,
      data: {
        staff,
        logs,
        stats: {
          totalRevenue: revenueStats[0]?.totalRevenue || 0,
          processedOrders: revenueStats[0]?.orderCount || 0,
          statusBreakdown: orderStatusStats
        }
      }
    });

  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

export const requestPasswordReset = async (req, res) => {
  try {
    const { email } = req.body;
    const user = await User.findOne({ email });
    if (!user) return res.status(404).json({ message: "Email không tồn tại" });

    const resetCode = Math.floor(100000 + Math.random() * 900000).toString();
    user.resetPasswordCode = resetCode;
    user.resetPasswordExpires = Date.now() + 600000; // 10 phút
    await user.save();

    await sendResetCode(email, resetCode);
    res.json({ message: "Mã reset đã được gửi vào email" });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

export const resetPassword = async (req, res) => {
  try {
    const { email, code, newPassword } = req.body;
    const user = await User.findOne({
      email,
      resetPasswordCode: code,
      resetPasswordExpires: { $gt: Date.now() },
    });

    if (!user) return res.status(400).json({ message: "Mã không đúng hoặc đã hết hạn" });

    user.password = await bcrypt.hash(newPassword, 10);
    user.resetPasswordCode = undefined;
    user.resetPasswordExpires = undefined;
    await user.save();

    res.json({ message: "Đổi mật khẩu thành công" });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

export const getUserById = async (req, res) => {
  try {
    const user = await User.findById(req.params.id).select("-password");
    if (!user) return res.status(404).json({ message: "User không tồn tại" });
    res.json(user);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

export const changePassword = async (req, res) => {
  try {
    const { id } = req.params;
    const { currentPassword, newPassword } = req.body;

    if (!newPassword || !currentPassword) {
      return res.status(400).json({ message: "Thiếu mật khẩu hiện tại hoặc mật khẩu mới" });
    }

    if (req.user.id !== id && req.user.role !== "admin") {
      return res.status(403).json({ message: "Bạn không có quyền đổi mật khẩu người dùng này" });
    }

    const user = await User.findById(id);
    if (!user) return res.status(404).json({ message: "User không tồn tại" });

    const ok = await bcrypt.compare(currentPassword, user.password);
    if (!ok) return res.status(400).json({ message: "Mật khẩu hiện tại không đúng" });

    user.password = await bcrypt.hash(newPassword, 10);
    await user.save();

    if (global.io) {
      global.io.emit("user:update", { action: "password_change", id });
    }

    res.json({ message: "Đổi mật khẩu thành công" });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
