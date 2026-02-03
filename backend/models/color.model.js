import mongoose from "mongoose";

// Schema cho Color
const colorSchema = new mongoose.Schema(
  {
    name: {
      type: String,
      required: true,
      unique: true,
      trim: true,
    },
    nameEn: {
      type: String, // Tên tiếng Anh (optional)
      trim: true,
    },
    hexCode: {
      type: String,
      required: true,
      validate: {
        validator: function(v) {
          return /^#[0-9A-F]{6}$/i.test(v);
        },
        message: 'Mã màu hex không hợp lệ (ví dụ: #FF0000)'
      }
    },
    isActive: {
      type: Boolean,
      default: true,
    },
  },
  { timestamps: true }
);

// Index để tìm kiếm nhanh
// colorSchema.index({ name: 1 }); // Đã có unique: true ở trên
colorSchema.index({ isActive: 1 });

export const Color = mongoose.model("Color", colorSchema);