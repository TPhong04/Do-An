import User from "../models/user.model.js";
import bcrypt from "bcrypt";
import jwt from "jsonwebtoken";

const JWT_SECRET = process.env.JWT_SECRET || "dev-hardcoded-secret";
const TOKEN_EXPIRES_IN = process.env.JWT_EXPIRES_IN || "7d";

export const register = async (req, res) => {
  try {
    const { username, email, phone_number, password } = req.body;
    if (!username || !email || !phone_number || !password) {
      return res.status(400).json({ success: false, message: "Thiếu thông tin bắt buộc" });
    }

    const existingEmail = await User.findOne({ email });
    if (existingEmail) {
      return res.status(400).json({ success: false, message: "Email đã tồn tại" });
    }
    const existingPhone = await User.findOne({ phone_number });
    if (existingPhone) {
      return res.status(400).json({ success: false, message: "Số điện thoại đã tồn tại" });
    }

    const hashed = await bcrypt.hash(password, 10);
    const user = await User.create({
      username,
      email,
      phone_number,
      password: hashed,
      role: "customer"
    });

    const payload = { id: user._id.toString(), email: user.email, role: user.role };
    const accessToken = jwt.sign(payload, JWT_SECRET, { expiresIn: TOKEN_EXPIRES_IN });

    return res.status(201).json({
      success: true,
      message: "Đăng ký thành công",
      data: { user: { id: user._id, username, email, phone_number, role: user.role }, accessToken }
    });
  } catch (error) {
    return res.status(500).json({ success: false, message: error.message });
  }
};

export const login = async (req, res) => {
  try {
    const { email, password } = req.body;
    if (!email || !password) {
      return res.status(400).json({ success: false, message: "Thiếu email hoặc mật khẩu" });
    }
    const user = await User.findOne({ email });
    if (!user) {
      return res.status(401).json({ success: false, message: "Email hoặc mật khẩu không đúng" });
    }
    const ok = await bcrypt.compare(password, user.password);
    if (!ok) {
      return res.status(401).json({ success: false, message: "Email hoặc mật khẩu không đúng" });
    }
    const payload = { id: user._id.toString(), email: user.email, role: user.role };
    const accessToken = jwt.sign(payload, JWT_SECRET, { expiresIn: TOKEN_EXPIRES_IN });
    return res.status(200).json({
      success: true,
      message: "Đăng nhập thành công",
      data: { accessToken, user: { id: user._id, username: user.username, email: user.email, role: user.role } }
    });
  } catch (error) {
    return res.status(500).json({ success: false, message: error.message });
  }
};

export const createUser = async (req, res) => {
  try {
    const { username, email, phone_number, password, role } = req.body;
    if (!username || !email || !phone_number || !password || !role) {
      return res.status(400).json({ success: false, message: "Thiếu thông tin bắt buộc" });
    }
    const hashed = await bcrypt.hash(password, 10);
    const user = await User.create({
      username,
      email,
      phone_number,
      password: hashed,
      role
    });
    return res.status(201).json({ success: true, message: "Tạo người dùng thành công", data: { id: user._id } });
  } catch (error) {
    return res.status(500).json({ success: false, message: error.message });
  }
};
