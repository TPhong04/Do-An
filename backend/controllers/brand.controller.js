import Brand from "../models/brand.model.js";

export const getAllBrand = async (req, res) => {
  try {
    const brand = await Brand.find();
    res.json(brand);
  } catch (error) {
    res.status(500).json({ messsage: error.message });
  }
};

export const getBrandById = async (req, res) => {
  try {
    const brand = await Brand.findById(req.params.id);
    if (!brand) {
      return res.status(404).json({ message: "Thương hiệu không tồn tại" });
    }
    res.json(brand);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

export const createBrand = async (req, res) => {
  try {
    const { brandname } = req.body;

    if (await Brand.findOne({ brandname })) {
      return res.status(400).json({ message: "Thương hiệu đã tồn tại" });
    }
    const newBrand = new Brand({ brandname });
    await newBrand.save();

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('brand:update', { action: 'create', data: newBrand });
    }

    res
      .status(201)
      .json({ message: "Tạo thương hiệu thành công", brand: newBrand });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

export const updateBrand = async (req, res) => {
  try {
    const brand = await Brand.findById(req.params.id);
    if (!brand)
      return res.status(404).json({ message: "Thương hiệu không tồn tại" });
    const updated = await Brand.findByIdAndUpdate(req.params.id, req.body, {
      new: true,
    });

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('brand:update', { action: 'update', data: updated });
    }

    res.json({
      message: "Cập nhật thương hiệu thành công",
      brand: updated,
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

export const deleteBrand = async (req, res) => {
  try {
    const deleted = await Brand.findByIdAndDelete(req.params.id);
    if (!deleted) {
      return res.status(404).json({ message: "Thương hiệu không tồn tại" });
    }

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('brand:update', { action: 'delete', id: req.params.id });
    }

    res.json({ message: "Xóa thương hiệu thành công" });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
