import mongoose from "mongoose";

const purchaseOrderItemSchema = new mongoose.Schema({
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
  importPrice: {
    type: Number,
    required: true,
    min: 0,
  },
  serials: [
    {
      type: String,
      uppercase: true,
      trim: true,
    },
  ],
}, { _id: false });

const purchaseOrderSchema = new mongoose.Schema(
  {
    poCode: {
      type: String,
      unique: true,
      required: true,
      index: true,
    },
    supplier: {
      type: String, // Có thể mở rộng thành Ref Supplier model sau
      required: true,
    },
    status: {
      type: String,
      enum: ["draft", "completed", "cancelled"],
      default: "draft",
    },
    items: [purchaseOrderItemSchema],
    totalAmount: {
      type: Number,
      default: 0,
    },
    note: String,
    createdBy: {
      type: String,
      required: true,
    },
    confirmedAt: Date,
  },
  {
    timestamps: true,
  }
);

// Tự động tính totalAmount trước khi save
purchaseOrderSchema.pre("save", function (next) {
  this.totalAmount = this.items.reduce((sum, item) => {
    return sum + item.quantity * item.importPrice;
  }, 0);
  next();
});

export default mongoose.model("PurchaseOrder", purchaseOrderSchema);
