import mongoose from "mongoose";

const outboundOrderItemSchema = new mongoose.Schema({
  variant: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "ProductVariant",
    required: true,
  },
  quantity: {
    type: Number,
    required: true,
    min: 1,
  },
  serials: [
    {
      type: String,
      uppercase: true,
      trim: true,
    },
  ],
}, { _id: false });

const outboundOrderSchema = new mongoose.Schema(
  {
    outCode: {
      type: String,
      unique: true,
      required: true,
      index: true,
    },
    type: {
      type: String,
      enum: ["sale", "return", "adjustment", "other"],
      required: true,
      default: "sale",
    },
    referenceId: {
      type: mongoose.Schema.Types.ObjectId,
      // Ref có thể là Order hoặc PurchaseOrder tùy vào type
    },
    referenceCode: {
      type: String, // orderNumber hoặc poCode để dễ tra cứu
    },
    status: {
      type: String,
      enum: ["draft", "completed", "cancelled"],
      default: "draft",
    },
    items: [outboundOrderItemSchema],
    reason: String,
    note: String,
    createdBy: {
      type: String, // Lưu trực tiếp tên/người tạo (ví dụ: "Admin" hoặc "dev-user")
      required: true,
      trim: true,
    },
    confirmedAt: Date,
  },
  {
    timestamps: true,
  }
);

export default mongoose.model("OutboundOrder", outboundOrderSchema);
