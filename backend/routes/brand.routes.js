import express from "express";
import {
  createBrand,
  deleteBrand,
  getAllBrand,
  getBrandById,
  updateBrand,
} from "../controllers/brand.controller.js";
import { verifyToken, authorizeRole } from "../middlewares/auth.middleware.js";

const router = express.Router();

router.get("/", getAllBrand);
router.get("/:id", getBrandById);
router.post("/", verifyToken, authorizeRole("admin"), createBrand);
router.put("/:id", verifyToken, authorizeRole("admin"), updateBrand);
router.delete("/:id", verifyToken, authorizeRole("admin"), deleteBrand);

export default router;
