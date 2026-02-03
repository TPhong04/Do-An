import express from "express";
import {
  createdVoucher,
  deletedVoucher,
  getAllVoucher,
  getVoucherById,
  updatedVoucher,
} from "../controllers/voucher.controller.js";

const router = express.Router();

router.get("/", getAllVoucher);
router.get("/:id", getVoucherById);
router.post("/", createdVoucher);
router.put("/:id", updatedVoucher);
router.delete("/:id", deletedVoucher);

export default router;
