import mongoose from "mongoose";

const brandSchema = new mongoose.Schema(
  {
    brandname: { type: String, required: true },
  },
  { timestamps: true }
);

export default mongoose.model("Brand", brandSchema);
