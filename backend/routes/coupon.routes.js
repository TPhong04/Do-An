import express from "express";
import {
  applyCoupon,
  createCoupon,
  getCoupons,
  updateCoupon,
  deleteCoupon,
} from "../controllers/coupon.controller.js";
import { verifyToken, authorizeRole } from "../middlewares/auth.middleware.js";

const router = express.Router();

// User routes
router.post("/apply-coupon", verifyToken, applyCoupon);

// Admin routes
router.post("/", verifyToken, authorizeRole("admin"), createCoupon);
router.get("/", verifyToken, authorizeRole("admin"), getCoupons);
router.put("/:id", verifyToken, authorizeRole("admin"), updateCoupon);
router.delete("/:id", verifyToken, authorizeRole("admin"), deleteCoupon);

export default router;
