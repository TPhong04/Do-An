import express from "express";
import { 
  createOrder, 
  getMyOrders, 
  getOrderById, 
  cancelOrder,
  getAllOrders,
  updateOrderStatus,
  updatePaymentStatus,
  deleteOrder,
  getOrderStats,
} from "../controllers/order.controller.js";

import { verifyToken, authorizeRole } from "../middlewares/auth.middleware.js";

const router = express.Router();

// (Cần đăng nhập)

router.post("/create", verifyToken, createOrder);           
router.get("/my-orders", verifyToken, getMyOrders);         
router.get("/:orderId", verifyToken, getOrderById);         
router.put("/:orderId/cancel", verifyToken, cancelOrder);   


//(Cần đăng nhập + role admin hoặc staff)

router.get(
  "/admin/all", 
  verifyToken, 
  authorizeRole("admin", "staff"), 
  getAllOrders
);

router.get(
  "/admin/stats", 
  verifyToken, 
  authorizeRole("admin", "staff"), 
  getOrderStats
);

router.put(
  "/admin/:orderId/status", 
  verifyToken, 
  authorizeRole("admin", "staff"), 
  updateOrderStatus
);

router.put(
  "/admin/:orderId/payment", 
  verifyToken, 
  authorizeRole("admin", "staff"), 
  updatePaymentStatus
);

router.delete(
  "/admin/:orderId", 
  verifyToken, 
  authorizeRole("admin"), 
  deleteOrder
);

export default router;
