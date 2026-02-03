import express from "express";
import {
  createPO,
  getAllPOs,
  getPOById,
  updatePO,
  confirmPO,
  deletePO,
} from "../controllers/purchaseOrder.controller.js";
import { verifyToken, authorizeRole } from "../middlewares/auth.middleware.js";

const router = express.Router();

// Chỉ Admin mới có quyền quản lý nhập hàng
router.use(verifyToken, authorizeRole("admin"));

router.post("/", createPO);
router.get("/", getAllPOs);
router.get("/:id", getPOById);
router.put("/:id", updatePO);
router.post("/:id/confirm", confirmPO);
router.delete("/:id", deletePO);

export default router;
