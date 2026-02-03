import mongoose from "mongoose";

const genderSchema = new mongoose.Schema(
  {
    name: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      // Ví dụ: "Nam", "Nữ", "Unisex"
    },
    nameEn: {
      type: String,
      required: true,
      trim: true,
      // Ví dụ: "Men", "Women", "Unisex"
    },
    slug: {
      type: String,
      required: true,
      unique: true,
      lowercase: true,
      // Ví dụ: "nam", "nu", "unisex"
    },
    description: {
      type: String,
    },
    icon: {
      type: String,
      // URL icon nếu cần
    },
    displayOrder: {
      type: Number,
      default: 0,
      // Để sắp xếp thứ tự hiển thị
    },
    isActive: {
      type: Boolean,
      default: true,
    },
  },
  { timestamps: true }
);

// Index để tìm kiếm nhanh
// genderSchema.index({ slug: 1 }); // Đã có unique: true ở trên
genderSchema.index({ isActive: 1 });

export const Gender = mongoose.model("Gender", genderSchema);