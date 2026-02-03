import dotenv from "dotenv";
dotenv.config();
import express from "express";
import mongoose from "mongoose";
import cors from "cors";
import path from "path";
import fs from "fs"; // ← THÊM DÒNG NÀY
import { fileURLToPath } from "url";
import { createServer } from "http";
import { Server } from "socket.io";
import userRoutes from "./routes/user.routes.js";
import categoryRoutes from "./routes/category.routes.js";
import brandRoutes from "./routes/brand.routes.js";
import productsRoutes from "./routes/products.routes.js";
import cartRoutes from "./routes/cart.routes.js";
import orderRoutes from "./routes/order.routes.js";
import colorRoutes from "./routes/color.routes.js";
import voucherRoutes from "./routes/voucher.routes.js";
import genderRoutes from "./routes/gender.routes.js";
import reportRoutes from "./routes/report.routes.js";
import couponRoutes from "./routes/coupon.routes.js";
import purchaseOrderRoutes from "./routes/purchaseOrder.routes.js";
import outboundOrderRoutes from "./routes/outboundOrder.routes.js";

dotenv.config();

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// TẠO THƯ MỤC UPLOADS NẾU CHƯA CÓ (THÊM ĐOẠN NÀY)
const uploadDir = path.join(__dirname, 'uploads', 'products');
if (!fs.existsSync(uploadDir)) {
  fs.mkdirSync(uploadDir, { recursive: true });
  console.log(' Đã tạo thư mục uploads/products');
} else {
  console.log(' Thư mục uploads/products đã tồn tại');
}

const app = express();
const httpServer = createServer(app);
const io = new Server(httpServer, {
  cors: {
    origin: "*",
    methods: ["GET", "POST", "PUT", "DELETE"]
  }
});

// ⭐ Lưu io vào global để các controller có thể sử dụng
global.io = io;

io.on("connection", (socket) => {
  console.log("Client connected:", socket.id);
  
  socket.on("disconnect", () => {
    console.log("Client disconnected:", socket.id);
  });
});

app.use(cors());
app.use(express.json());

// Serve static files cho ảnh
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));

// Kết nối MongoDB
const MONGO_URI =
  process.env.MONGO_URI || "mongodb://127.0.0.1:27017/appflutter";
mongoose
  .connect(MONGO_URI)
  .then(() => console.log(" Kết nối MongoDB thành công"))
  .catch((err) => {
    console.error(" Lỗi kết nối MongoDB:", err.message);
    process.exit(1);
  });

// Các đường dẫn từ router
app.use("/api/users", userRoutes);
app.use("/api/categories", categoryRoutes);
app.use("/api/brands", brandRoutes);
app.use("/api/products", productsRoutes);
app.use("/api/cart", cartRoutes);
app.use("/api/order", orderRoutes);
app.use("/api/colors", colorRoutes);
app.use("/api/vouchers", voucherRoutes);
app.use("/api/genders", genderRoutes);
app.use("/api/reports", reportRoutes);
app.use("/api/coupons", couponRoutes);
app.use("/api/pos", purchaseOrderRoutes);
app.use("/api/outbounds", outboundOrderRoutes);

// Test route
app.get("/", (req, res) => {
  res.send("🚀 API đang chạy ngon lành!");
});

// Chạy server
const PORT = process.env.PORT || 5000;
httpServer.listen(PORT, () => console.log(` Server đang chạy tại cổng ${PORT}`));
