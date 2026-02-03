import express from "express";
import {
  createColor,
  getAllColors,
  getColorById,
  updateColor,
  deleteColor,
  permanentDeleteColor,
  initializeDefaultColors,
} from "../controllers/color.controller.js";
import { verifyToken, authorizeRole } from "../middlewares/auth.middleware.js";


const router = express.Router();


//PUBLIC ROUTES (Không cần auth)

router.get("/", getAllColors);           // Lấy tất cả màu
router.get("/:id", getColorById);        // Lấy màu theo ID
router.post("/initialize", initializeDefaultColors); // Khởi tạo dữ liệu mặc định

// ADMIN ROUTES (Cần auth + role admin)

router.post(
  "/", 
  verifyToken, 
  authorizeRole("admin"), 
  createColor
);

router.put(
  "/:id", 
  verifyToken, 
  authorizeRole("admin"), 
  updateColor
);

router.delete(
  "/:id", 
  verifyToken, 
  authorizeRole("admin"), 
  deleteColor
);

router.delete(
  "/:id/permanent", 
  verifyToken, 
  authorizeRole("admin"), 
  permanentDeleteColor
);

export default router;
