import Category from "../models/category.model.js";

// hàm xử lý để lấy tất cả danh mục và xuất ra dữ liệu
export const getAllCategory = async (req, res) => {
  try {
    const category = await Category.find();
    res.json(category);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// hàm xử lý để lấy danh mục theo id của danh mục đó
export const getCategoryById = async (req, res) => {
  try {
    const category = await Category.findById(req.params.id);
    if (!category) {
      return res.status(404).json({ message: "Danh mục không tồn tại" });
    }
    res.json(category);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// hàm xử lý để tạo mới 1 danh mục
export const createCategory = async (req, res) => {
  try {
    const { categoryname } = req.body;

    if (await Category.findOne({ categoryname })) {
      return res.status(400).json({ message: "Danh mục đã tồn tại" });
    }
    const newCategory = new Category({ categoryname });
    await newCategory.save();

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('category:update', { action: 'create', data: newCategory });
    }

    res
      .status(201)
      .json({ message: "Tạo danh mục thành công", category: newCategory });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// hàm xử lý để cập nhật danh mục theo id danh mục
export const updateCategory = async (req, res) => {
  try {
    const category = await Category.findById(req.params.id);
    if (!category)
      return res.status(404).json({ message: "Danh mục không tồn tại" });
    const updated = await Category.findByIdAndUpdate(req.params.id, req.body, {
      new: true,
    });

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('category:update', { action: 'update', data: updated });
    }

    res.json({
      message: "Cập nhật danh mục thành công",
      category: updated,
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

// hàm xử lý xóa danh mục theo id của danh mục
export const deleteCategory = async (req, res) => {
  try {
    const deleted = await Category.findByIdAndDelete(req.params.id);
    if (!deleted) {
      return res.status(404).json({ message: "Danh mục không tồn tại" });
    }

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('category:update', { action: 'delete', id: req.params.id });
    }

    res.json({ message: "Đã xóa danh mục thành công" });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
