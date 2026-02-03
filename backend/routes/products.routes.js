import express from "express";
import multer from "multer";
import path from "path";
import * as productController from "../controllers/products.controller.js";
import { verifyToken, authorizeRole } from "../middlewares/auth.middleware.js";

const router = express.Router();

// 🔥 CẤU HÌNH MULTER ĐỂ LƯU ẢNH
const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, "uploads/products/");
  },
  filename: (req, file, cb) => {
    const uniqueName = `${Date.now()}-${Math.round(Math.random() * 1e9)}${path.extname(file.originalname)}`;
    cb(null, uniqueName);
  },
});

const upload = multer({
  storage: storage,
  limits: { fileSize: 5 * 1024 * 1024 }, // 5MB
  fileFilter: (req, file, cb) => {
    console.log("📎 Checking file:", file.originalname, "| mimetype:", file.mimetype);
    
    const allowedTypes = /jpeg|jpg|png|gif|webp/;
    const extname = allowedTypes.test(path.extname(file.originalname).toLowerCase());
    const mimetype = allowedTypes.test(file.mimetype);

    if (mimetype && extname) {
      console.log("✅ File accepted:", file.originalname);
      return cb(null, true);
    } else {
      console.log("❌ File rejected:", file.originalname);
      cb(null, false);
    }
  },
});

// 🔥 MIDDLEWARE XỬ LÝ LỖI MULTER
const handleMulterError = (err, req, res, next) => {
  if (err instanceof multer.MulterError) {
    if (err.code === 'LIMIT_FILE_SIZE') {
      return res.status(400).json({
        success: false,
        message: 'File quá lớn. Kích thước tối đa là 5MB'
      });
    }
    return res.status(400).json({
      success: false,
      message: err.message
    });
  }
  next(err);
};

// ========================================
// 🔥 ROUTES CÔNG KHAI (không cần auth)
// ========================================

// ⚠️ ĐẶT CÁC ROUTE CỤ THỂ TRƯỚC, ROUTE ĐỘNG (/:id) SAU CÙNG

// Search sản phẩm
router.post("/search", productController.searchProducts);

// Lấy sản phẩm theo Gender
router.get("/gender/:genderId", productController.getProductsByGender);

// Lấy danh sách sản phẩm
router.get("/", productController.getAllProducts);

// Lấy danh sách serial khả dụng cho variant
router.get("/variants/:variantId/available-serials", verifyToken, productController.getAvailableSerials);

// ========================================
// 🔥 ROUTES CHO ADMIN (cần auth + role admin)
// ========================================

// Tạo sản phẩm với upload ảnh
router.post(
  "/",
  verifyToken,
  authorizeRole("admin"),
  upload.array("images", 10), // Tăng lên 10 ảnh
  handleMulterError,
  productController.createProduct
);

// Thêm variant với upload ảnh
router.post(
  "/:productId/variants",
  verifyToken,
  authorizeRole("admin"),
  upload.array("images", 5),
  handleMulterError,
  productController.addVariant
);

// Update variant với upload ảnh
router.put(
  "/variants/:variantId",
  verifyToken,
  authorizeRole("admin"),
  upload.array("images", 5),
  handleMulterError,
  productController.updateVariant
);

// Xóa variant
router.delete(
  "/variants/:variantId",
  verifyToken,
  authorizeRole("admin"),
  productController.deleteVariant
);

// Cập nhật sản phẩm với upload ảnh
router.put(
  "/:id",
  verifyToken,
  authorizeRole("admin"),
  upload.array("images", 10),
  handleMulterError,
  productController.updateProduct
);

// Xóa sản phẩm
router.delete(
  "/:id",
  verifyToken,
  authorizeRole("admin"),
  productController.deleteProduct
);

// ========================================
// 🔥 ROUTES ĐỘNG - ĐẶT CUỐI CÙNG
// ========================================

// Lấy variants theo productId
router.get("/:productId/variants", productController.getVariantsByProduct);

// Lấy chi tiết sản phẩm (đặt cuối cùng)
router.get("/:id", productController.getProductById);

export default router;
