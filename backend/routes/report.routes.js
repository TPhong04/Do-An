import express from "express";
import { 
  getDashboardStats, 
  getRevenueReport, 
  getTopSellingProducts 
} from "../controllers/report.controller.js";
import { verifyToken, authorizeRole } from "../middlewares/auth.middleware.js";

const router = express.Router();

// Tất cả các API này đều yêu cầu đăng nhập và quyền ADMIN

// 1. Thống kê tổng quan (4 thẻ bài)
// GET /api/reports/dashboard
router.get(
  "/dashboard", 
  verifyToken, 
  authorizeRole("admin"), 
  getDashboardStats
);

// 2. Biểu đồ doanh thu
// GET /api/reports/revenue?period=day
router.get(
  "/revenue", 
  verifyToken, 
  authorizeRole("admin"), 
  getRevenueReport
);

// 3. Top sản phẩm bán chạy
// GET /api/reports/top-products?limit=5
router.get(
  "/top-products", 
  verifyToken, 
  authorizeRole("admin"), 
  getTopSellingProducts
);

export default router;
