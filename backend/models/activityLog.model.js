import mongoose from "mongoose";

const activityLogSchema = new mongoose.Schema(
  {
    staff: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "User",
      required: true,
      index: true,
    },
    action: {
      type: String,
      required: true,
      // Ví dụ: "CREATE_PRODUCT", "CONFIRM_ORDER", "UPDATE_INVENTORY", "DELETE_PRODUCT"
    },
    targetType: {
      type: String,
      required: true,
      // Ví dụ: "Order", "Product", "PurchaseOrder", "OutboundOrder"
    },
    targetId: {
      type: mongoose.Schema.Types.ObjectId,
      required: true,
    },
    description: {
      type: String,
      required: true,
    },
    metadata: {
      type: mongoose.Schema.Types.Mixed,
      default: {},
    },
  },
  {
    timestamps: true,
  }
);

export default mongoose.model("ActivityLog", activityLogSchema);
