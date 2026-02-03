import mongoose from "mongoose";

const inventoryHistorySchema = new mongoose.Schema(
  {
    variant: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "ProductVariant",
      required: true,
    },
    type: {
      type: String,
      enum: ["import", "sale", "return", "adjustment"],
      required: true,
    },
    referenceId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
      // Ref có thể là PurchaseOrder hoặc Order tùy vào type
    },
    referenceCode: {
      type: String, // poCode hoặc orderNumber để dễ tra cứu
      required: true,
    },
    changeQty: {
      type: Number,
      required: true,
    },
    oldStock: {
      type: Number,
      required: true,
    },
    newStock: {
      type: Number,
      required: true,
    },
    note: String,
    createdBy: {
      type: String,
    },
  },
  {
    timestamps: true,
  }
);

export default mongoose.model("InventoryHistory", inventoryHistorySchema);
