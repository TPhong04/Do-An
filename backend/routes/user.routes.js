import express from "express";
import {
  getAllUsers,
  getUserById,
  updateUser,
  deleteUser,
  createStaff,
  getStaffStats,
  requestPasswordReset, 
  resetPassword,
  changePassword,   
} from "../controllers/user.controller.js";
import { register, login, createUser } from "../controllers/auth.controller.js";
import { verifyToken, authorizeRole } from "../middlewares/auth.middleware.js";

const router = express.Router();

router.post("/register", register);
router.post("/login", login);
router.post("/create-user", verifyToken, authorizeRole("admin"), createUser);
router.post("/create-staff", verifyToken, authorizeRole("admin"), createStaff);
router.get("/staff-stats/:id", verifyToken, authorizeRole("admin"), getStaffStats);
router.get("/", verifyToken, authorizeRole("admin"), getAllUsers);
router.get("/:id", verifyToken, getUserById);
router.put("/:id", verifyToken, updateUser);
router.delete("/:id", verifyToken, authorizeRole("admin"), deleteUser);
router.post("/forgot-password", requestPasswordReset); 
router.post("/reset-password", resetPassword);
router.post("/change-password/:id", verifyToken, changePassword);  

export default router;
