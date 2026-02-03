import mongoose from "mongoose";
import dotenv from "dotenv";
import { Color } from "./models/color.model.js";

dotenv.config();

const MONGO_URI = process.env.MONGO_URI || "mongodb://127.0.0.1:27017/appflutter";

const defaultColors = [
  { name: "Bạc", nameEn: "Silver", hexCode: "#C0C0C0" },
  { name: "Vàng", nameEn: "Gold", hexCode: "#FFD700" },
  { name: "Đen", nameEn: "Black", hexCode: "#000000" },
  { name: "Trắng", nameEn: "White", hexCode: "#FFFFFF" },
  { name: "Xanh Navy", nameEn: "Navy Blue", hexCode: "#000080" },
  { name: "Vàng Hồng", nameEn: "Rose Gold", hexCode: "#B76E79" }
];

const seedColors = async () => {
  try {
    await mongoose.connect(MONGO_URI);
    console.log("✅ Kết nối MongoDB thành công");

    let createdCount = 0;
    
    for (const color of defaultColors) {
      const existing = await Color.findOne({ 
        $or: [{ name: color.name }, { hexCode: color.hexCode }] 
      });
      
      if (!existing) {
        await Color.create(color);
        console.log(`+ Đã tạo màu: ${color.name} (${color.hexCode})`);
        createdCount++;
      } else {
        console.log(`- Màu đã tồn tại: ${color.name}`);
      }
    }

    console.log(`\n🎉 Hoàn tất! Đã thêm ${createdCount} màu mới.`);
    process.exit(0);
  } catch (error) {
    console.error("❌ Lỗi:", error.message);
    process.exit(1);
  }
};

seedColors();
