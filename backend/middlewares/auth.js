import jwt from "jsonwebtoken";
const DEV_USER_ID = process.env.DEV_USER_ID || "64b64b64b64b64b64b64b64b";

// Middleware xác thực token
export const authMiddleware = (req, res, next) => {
  // Vô hiệu hóa xác thực: luôn cho qua và gán user giả lập nếu thiếu
  req.user = req.user || { id: DEV_USER_ID, role: "admin" };
  return next();
};

// Middleware xác thực token (không bắt buộc - dùng cho đăng ký)
export const optionalAuthMiddleware = (req, res, next) => {
  // Vô hiệu hóa: luôn cho qua
  req.user = req.user || { id: DEV_USER_ID, role: "admin" };
  return next();
};

// Middleware phân quyền
export const authorizeRole = (...roles) => {
  return (req, res, next) => {
    // Vô hiệu hóa: luôn cho qua
    req.user = req.user || { id: DEV_USER_ID, role: "admin" };
    return next();
  };
};
