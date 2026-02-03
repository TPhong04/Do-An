import mongoose from "mongoose";

// Schema cho item trong giỏ hàng 
const cartItemSchema = new mongoose.Schema({
  // Sản phẩm gốc
  product: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "Product",
    required: true,
  },
  // Biến thể sản phẩm
  variant: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "ProductVariant",
    required: true,
  },
  // Thông tin hiển thị nhanh
  productName: { type: String, required: true },
  productImage: { type: String },
  color: { type: String, required: true },
  size: { type: String },
  sku: { type: String, required: true },
  price: { type: Number, required: true },
  quantity: { type: Number, required: true, min: 1, default: 1 },
  totalPrice: { type: Number, required: true },
}, { _id: false });

// Schema chính cho giỏ hàng
const cartSchema = new mongoose.Schema({
  user: {
    type: String,
    required: true,
    unique: true, // Mỗi user chỉ có 1 giỏ hàng
  },
  sessionKey: {
    type: String,
    unique: true,
    sparse: true
  },
  items: [cartItemSchema],
  totalAmount: { type: Number, default: 0 },
  itemCount: { type: Number, default: 0 },
}, { timestamps: true });

// Middleware tự động tính tổng trước khi lưu
cartSchema.pre("save", function (next) {
  this.totalAmount = this.items.reduce((sum, item) => sum + item.totalPrice, 0);
  this.itemCount = this.items.reduce((sum, item) => sum + item.quantity, 0);
  next();
});

// Index để tìm kiếm nhanh theo user
// cartSchema.index({ user: 1 }); // Đã có unique: true ở trên

export const Cart = mongoose.model("Cart", cartSchema);
