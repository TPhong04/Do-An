import express from "express";
import { 
  createOutbound, 
  getAllOutbounds, 
  getOutboundById, 
  confirmOutbound,
  exportOutboundDetail,
  exportOutboundList
} from "../controllers/outboundOrder.controller.js";
import { verifyToken, authorizeRole } from "../middlewares/auth.middleware.js";

const router = express.Router();

router.use(verifyToken, authorizeRole("admin", "staff"));

router.post("/", createOutbound);
router.get("/", getAllOutbounds);
router.get("/:id", getOutboundById);
router.post("/:id/confirm", confirmOutbound);
router.get("/:id/export/:format", exportOutboundDetail); // format: pdf|excel
router.get("/export/:format", exportOutboundList);       // format: pdf|excel, supports ?ids= or ?start&end&status

export default router;
