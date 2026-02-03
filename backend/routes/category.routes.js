import express from "express";
import {
  createCategory,
  deleteCategory,
  getAllCategory,
  getCategoryById,
  updateCategory,
} from "../controllers/category.controller.js";
import { verifyToken, authorizeRole } from "../middlewares/auth.middleware.js";

const router = express.Router();

router.get("/", getAllCategory);
router.get("/:id", getCategoryById);
router.post("/", verifyToken, authorizeRole("admin"), createCategory);
router.put("/:id", verifyToken, authorizeRole("admin"), updateCategory);
router.delete("/:id", verifyToken, authorizeRole("admin"), deleteCategory);

export default router;
