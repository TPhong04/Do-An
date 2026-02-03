import mongoose from "mongoose";

const couponSchema = new mongoose.Schema(
  {
    code: {
      type: String,
      required: true,
      unique: true,
      index: true,
      uppercase: true,
      trim: true,
    },
    type: {
      type: String,
      enum: ["percent", "fixed"],
      required: true,
    },
    value: {
      type: Number,
      required: true,
    },
    min_order_value: {
      type: Number,
      default: 0,
    },
    max_discount_amount: {
      type: Number,
      default: 0,
    },
    usage_limit: {
      type: Number,
      default: 0,
    },
    used_count: {
      type: Number,
      default: 0,
    },
    expiration_date: {
      type: Date,
    },
    is_active: {
      type: Boolean,
      default: true,
    },
    users_used: [
      {
        type: String,
      },
    ],
  },
  {
    timestamps: true,
  }
);

// Middleware to ensure uppercase code
couponSchema.pre("save", function (next) {
  if (this.code) {
    this.code = this.code.toUpperCase();
  }
  next();
});

export default mongoose.model("Coupon", couponSchema);
