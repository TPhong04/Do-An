import mongoose from "mongoose";

// Schema cho Product Variant
const productVariantSchema = new mongoose.Schema(
  {
    product: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Product",
      required: true,
    },
    color: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Color",
      required: true,
    },
    size: {
      type: String,
    },
    sku: {
      type: String,
      unique: true,
      required: false,
      sparse: true,
    },
    price: {
      type: Number,
      required: true,
      min: 0,
    },
    costPrice: { // Giá vốn trung bình (MAC)
      type: Number,
      default: 0,
      min: 0,
    },
    stock: {
      type: Number,
      required: true,
      default: 0,
      min: 0,
    },
    hasSerial: { // Có quản lý theo Serial hay không (Mặc định: Không - Giống Sapo logic)
      type: Boolean,
      default: false,
    },
    images: [
      {
        type: String,
      },
    ],
    isActive: {
      type: Boolean,
      default: true,
    },
  },
  { timestamps: true }
);

// Schema cho Product (ĐÃ THÊM GENDER)
const productSchema = new mongoose.Schema(
  {
    productname: {
      type: String,
      required: true,
      trim: true,
    },
    description: {
      type: String,
      required: true,
    },
    category: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Category",
      required: true,
    },
    brand: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Brand",
      required: true,
    },
    gender: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "Gender",
      required: true, // Bắt buộc phải chọn giới tính
    },
    basePrice: {
      type: Number,
      required: true,
      min: 0,
    },
    images: [
      {
        type: String,
      },
    ],
    specifications: {
      type: Map,
      of: String,
    },
    availableColors: [{
      type: mongoose.Schema.Types.ObjectId,
      ref: "Color",
    }],
    isActive: {
      type: Boolean,
      default: true,
    },
    isFeatured: {
      type: Boolean,
      default: false,
    },
  },
  { timestamps: true }
);

// Index để tìm kiếm nhanh
productSchema.index({ productname: "text", description: "text" });
productSchema.index({ category: 1, brand: 1, gender: 1 });
productVariantSchema.index({ product: 1, color: 1, size: 1 });

export const Product = mongoose.model("Product", productSchema);
export const ProductVariant = mongoose.model("ProductVariant", productVariantSchema);