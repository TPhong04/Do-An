import express from "express";
import {
  createGender,
  getAllGenders,
  getGenderById,
  updateGender,
  deleteGender,
  initializeDefaultGenders,
} from "../controllers/gender.controller.js";

const router = express.Router();

// Khởi tạo dữ liệu mặc định (chỉ chạy 1 lần)
router.post("/initialize", initializeDefaultGenders);

// CRUD Gender
router.post("/", createGender);
router.get("/", getAllGenders);
router.get("/:id", getGenderById);
router.put("/:id", updateGender);
router.delete("/:id", deleteGender);

export default router;