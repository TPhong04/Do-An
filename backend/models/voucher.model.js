import mongoose from "mongoose";

const voucherSchema = new mongoose.Schema(
  {
    code_voucher: { type: String, required: true, unique: true },
    special_day: { type: String, required: true },
    discount: { type: Number, required: true },
    status: {
      type: String,
      enum: ["active", "inactive", "expired"],
      default: "active",
    },
    start_date: { type: Date, required: true },
    end_date: { type: Date, required: true },
  },
  {
    timestamps: true,
  }
);

export default mongoose.model("Voucher", voucherSchema);
