import { Gender } from "../models/gender.model.js";

// Tạo Gender mới
export const createGender = async (req, res) => {
  try {
    const { name, nameEn, slug, description, icon, displayOrder } = req.body;

    const gender = await Gender.create({
      name,
      nameEn,
      slug,
      description,
      icon,
      displayOrder,
    });

    res.status(201).json({
      success: true,
      message: "Tạo phân loại giới tính thành công",
      data: gender,
    });
  } catch (error) {
    res.status(400).json({
      success: false,
      message: error.message,
    });
  }
};

// Lấy tất cả Gender
export const getAllGenders = async (req, res) => {
  try {
    const { isActive } = req.query;
    
    const filter = {};
    if (isActive !== undefined) {
      filter.isActive = isActive === "true";
    }

    const genders = await Gender.find(filter).sort({ displayOrder: 1, name: 1 });

    res.status(200).json({
      success: true,
      data: genders,
      total: genders.length,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Lấy Gender theo ID
export const getGenderById = async (req, res) => {
  try {
    const { id } = req.params;

    const gender = await Gender.findById(id);

    if (!gender) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy phân loại giới tính",
      });
    }

    res.status(200).json({
      success: true,
      data: gender,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Cập nhật Gender
export const updateGender = async (req, res) => {
  try {
    const { id } = req.params;
    const updateData = req.body;

    const gender = await Gender.findByIdAndUpdate(id, updateData, {
      new: true,
      runValidators: true,
    });

    if (!gender) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy phân loại giới tính",
      });
    }

    res.status(200).json({
      success: true,
      message: "Cập nhật phân loại giới tính thành công",
      data: gender,
    });
  } catch (error) {
    res.status(400).json({
      success: false,
      message: error.message,
    });
  }
};

// Xóa Gender (soft delete)
export const deleteGender = async (req, res) => {
  try {
    const { id } = req.params;

    const gender = await Gender.findByIdAndUpdate(
      id,
      { isActive: false },
      { new: true }
    );

    if (!gender) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy phân loại giới tính",
      });
    }

    res.status(200).json({
      success: true,
      message: "Xóa phân loại giới tính thành công",
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Khởi tạo dữ liệu mặc định (Nam, Nữ, Unisex)
export const initializeDefaultGenders = async (req, res) => {
  try {
    const defaultGenders = [
      {
        name: "Nam",
        nameEn: "Men",
        slug: "nam",
        description: "Sản phẩm dành cho nam giới",
        displayOrder: 1,
      },
      {
        name: "Nữ",
        nameEn: "Women",
        slug: "nu",
        description: "Sản phẩm dành cho nữ giới",
        displayOrder: 2,
      },
      {
        name: "Unisex",
        nameEn: "Unisex",
        slug: "unisex",
        description: "Sản phẩm dành cho cả nam và nữ",
        displayOrder: 3,
      },
    ];

    // Kiểm tra xem đã có dữ liệu chưa
    const existingCount = await Gender.countDocuments();
    if (existingCount > 0) {
      return res.status(400).json({
        success: false,
        message: "Dữ liệu giới tính đã được khởi tạo trước đó",
      });
    }

    await Gender.insertMany(defaultGenders);

    const genders = await Gender.find();

    res.status(201).json({
      success: true,
      message: "Khởi tạo dữ liệu giới tính mặc định thành công",
      data: genders,
    });
  } catch (error) {
    res.status(400).json({
      success: false,
      message: error.message,
    });
  }
};