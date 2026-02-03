import { Color } from "../models/color.model.js";

// ✅ Tạo màu mới
export const createColor = async (req, res) => {
  try {
    const { name, nameEn, hexCode } = req.body;

    // Validate
    if (!name || !hexCode) {
      return res.status(400).json({
        success: false,
        message: "Thiếu tên màu hoặc mã màu hex",
      });
    }

    // Kiểm tra trùng tên
    const existingColor = await Color.findOne({ name });
    if (existingColor) {
      return res.status(400).json({
        success: false,
        message: "Màu này đã tồn tại",
      });
    }

    const color = await Color.create({
      name: name.trim(),
      nameEn: nameEn ? nameEn.trim() : undefined,
      hexCode: hexCode.toUpperCase(),
    });

    res.status(201).json({
      success: true,
      message: "Tạo màu thành công",
      data: color,
    });
  } catch (error) {
    res.status(400).json({
      success: false,
      message: error.message,
    });
  }
};

// ✅ Lấy tất cả màu
export const getAllColors = async (req, res) => {
  try {
    const { isActive, page = 1, limit = 50 } = req.query;

    const filter = {};
    if (isActive !== undefined) {
      filter.isActive = isActive === "true";
    }

    const skip = (page - 1) * limit;

    const colors = await Color.find(filter)
      .sort({ name: 1 })
      .skip(skip)
      .limit(parseInt(limit));

    const total = await Color.countDocuments(filter);

    res.status(200).json({
      success: true,
      data: colors,
      pagination: {
        total,
        page: parseInt(page),
        limit: parseInt(limit),
        totalPages: Math.ceil(total / limit),
      },
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// ✅ Lấy màu theo ID
export const getColorById = async (req, res) => {
  try {
    const { id } = req.params;

    const color = await Color.findById(id);

    if (!color) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy màu",
      });
    }

    res.status(200).json({
      success: true,
      data: color,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// ✅ Cập nhật màu
export const updateColor = async (req, res) => {
  try {
    const { id } = req.params;
    const updateData = req.body;

    // Chuẩn hóa hexCode nếu có
    if (updateData.hexCode) {
      updateData.hexCode = updateData.hexCode.toUpperCase();
    }

    const color = await Color.findByIdAndUpdate(id, updateData, {
      new: true,
      runValidators: true,
    });

    if (!color) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy màu",
      });
    }

    res.status(200).json({
      success: true,
      message: "Cập nhật màu thành công",
      data: color,
    });
  } catch (error) {
    res.status(400).json({
      success: false,
      message: error.message,
    });
  }
};

// ✅ Xóa màu (soft delete)
export const deleteColor = async (req, res) => {
  try {
    const { id } = req.params;

    const color = await Color.findByIdAndUpdate(
      id,
      { isActive: false },
      { new: true }
    );

    if (!color) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy màu",
      });
    }

    res.status(200).json({
      success: true,
      message: "Xóa màu thành công",
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// ✅ Xóa vĩnh viễn (hard delete) - chỉ admin
export const permanentDeleteColor = async (req, res) => {
  try {
    const { id } = req.params;

    const color = await Color.findByIdAndDelete(id);

    if (!color) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy màu",
      });
    }

    res.status(200).json({
      success: true,
      message: "Xóa vĩnh viễn màu thành công",
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// ✅ Khởi tạo màu mặc định
export const initializeDefaultColors = async (req, res) => {
  try {
    const defaultColors = [
      { name: "Bạc", nameEn: "Silver", hexCode: "#C0C0C0" },
      { name: "Vàng", nameEn: "Gold", hexCode: "#FFD700" },
      { name: "Đen", nameEn: "Black", hexCode: "#000000" },
      { name: "Trắng", nameEn: "White", hexCode: "#FFFFFF" },
      { name: "Xanh Navy", nameEn: "Navy Blue", hexCode: "#000080" },
      { name: "Vàng Hồng", nameEn: "Rose Gold", hexCode: "#B76E79" }
    ];

    let createdCount = 0;
    
    for (const color of defaultColors) {
      const existing = await Color.findOne({ 
        $or: [{ name: color.name }, { hexCode: color.hexCode }] 
      });
      
      if (!existing) {
        await Color.create(color);
        createdCount++;
      }
    }

    res.status(200).json({
      success: true,
      message: `Đã khởi tạo ${createdCount} màu mới.`,
      createdCount
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};