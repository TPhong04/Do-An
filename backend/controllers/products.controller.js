import { Product, ProductVariant } from "../models/products.model.js";
import { Color } from "../models/color.model.js";
import Category from "../models/category.model.js";
import Brand from "../models/brand.model.js";
import { Gender } from "../models/gender.model.js";
import Serial from "../models/serial.model.js";
import fs from "fs";
import path from "path";
import { fileURLToPath } from "url";
import { logActivity } from "../utils/logger.js";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// Hàm helper xóa file ảnh
const deleteImageFile = (imagePath) => {
  try {
    if (imagePath && imagePath.startsWith('/uploads/')) {
      const fullPath = path.join(__dirname, '..', imagePath);
      if (fs.existsSync(fullPath)) {
        fs.unlinkSync(fullPath);
        console.log(`✅ Đã xóa file: ${imagePath}`);
      }
    }
  } catch (error) {
    console.error(`❌ Lỗi xóa file ${imagePath}:`, error);
  }
};

// Tạo sản phẩm mới kèm upload ảnh
export const createProduct = async (req, res) => {
  try {
    const { 
      productname, 
      description, 
      category, 
      brand,
      gender, 
      basePrice, 
      specifications, 
      availableColors,
      variants,
      existingImages
    } = req.body;

    console.log("=== CREATE PRODUCT DEBUG ===");
    console.log("Body:", req.body);
    console.log("Files:", req.files);

    let parsedSpecs = {};
    if (typeof specifications === 'string') {
      try {
        parsedSpecs = JSON.parse(specifications);
      } catch (e) {
        parsedSpecs = {};
      }
    } else {
      parsedSpecs = specifications || {};
    }

    let parsedColors = [];
    if (typeof availableColors === 'string') {
      try {
        parsedColors = JSON.parse(availableColors);
      } catch (e) {
        parsedColors = [];
      }
    } else if (Array.isArray(availableColors)) {
      parsedColors = availableColors;
    }

    if (gender) {
      const genderExists = await Gender.findOne({ _id: gender, isActive: true });
      if (!genderExists) {
        return res.status(400).json({
          success: false,
          message: "Giới tính không tồn tại hoặc không hoạt động",
        });
      }
    }

    if (parsedColors.length > 0) {
      const colorExists = await Color.find({
        _id: { $in: parsedColors },
        isActive: true
      });
      
      if (colorExists.length !== parsedColors.length) {
        return res.status(400).json({
          success: false,
          message: "Một số màu không tồn tại hoặc không hoạt động",
        });
      }
    }

    let imageUrls = [];
    
    if (existingImages) {
      try {
        const oldImages = typeof existingImages === 'string' 
          ? JSON.parse(existingImages) 
          : existingImages;
        if (Array.isArray(oldImages)) {
          imageUrls.push(...oldImages);
        }
      } catch (e) {
        console.error("Parse existingImages error:", e);
      }
    }
    
    if (req.files && req.files.length > 0) {
      const newImages = req.files.map(file => `/uploads/products/${file.filename}`);
      imageUrls.push(...newImages);
    }

    const product = await Product.create({
      productname,
      description,
      category,
      brand,
      gender,
      basePrice: Number(basePrice),
      images: imageUrls,
      specifications: parsedSpecs,
      availableColors: parsedColors,
      isActive: true
    });

    if (variants && variants.length > 0) {
      // 🔴 CHECK TRÙNG SKU TRONG REQUEST
      const skus = variants.map(v => v.sku).filter(sku => sku);
      const uniqueSkus = new Set(skus);
      if (skus.length !== uniqueSkus.size) {
        return res.status(400).json({
          success: false,
          message: "Mã SKU không được trùng lặp trong danh sách biến thể",
        });
      }

      // 🔴 CHECK TRÙNG SKU TRONG DB
      const existingVariant = await ProductVariant.findOne({ sku: { $in: skus } });
      if (existingVariant) {
        return res.status(400).json({
          success: false,
          message: `Mã SKU ${existingVariant.sku} đã tồn tại trong hệ thống`,
        });
      }

      const variantsData = variants.map((v) => ({
        ...v,
        product: product._id,
      }));
      await ProductVariant.insertMany(variantsData);
    }

    const populatedProduct = await Product.findById(product._id)
      .populate("category", "categoryname")
      .populate("brand", "brandname")
      .populate("gender", "name nameEn slug")
      .populate("availableColors", "name hexCode");

    // Ghi log hoạt động
    if (req.user) {
      await logActivity(
        req.user.id,
        "CREATE_PRODUCT",
        "Product",
        product._id,
        `Đã tạo sản phẩm mới: ${product.productname}`,
        { productname: product.productname }
      );
    }

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('product:update', { action: 'create', data: populatedProduct });
    }

    res.status(201).json({
      success: true,
      message: "Tạo sản phẩm thành công",
      data: populatedProduct,
    });
  } catch (error) {
    console.error("Create product error:", error);
    res.status(400).json({
      success: false,
      message: error.message,
    });
  }
};

// Lấy tất cả sản phẩm
export const getAllProducts = async (req, res) => {
  try {
    const { 
      page = 1, 
      limit = 10, 
      category, 
      brand,
      gender,
      color,
      minPrice,
      maxPrice,
      search, 
      isActive,
      includeEmpty = "false" // 🟢 Thêm tham số để lấy cả SP tồn kho = 0
    } = req.query;

    const filter = {};
    if (category) filter.category = category;
    if (brand) filter.brand = brand;
    if (gender) filter.gender = gender;
    if (color) filter.availableColors = color;
    if (isActive !== undefined) filter.isActive = isActive === "true";
    
    if (minPrice || maxPrice) {
      filter.basePrice = {};
      if (minPrice) filter.basePrice.$gte = Number(minPrice);
      if (maxPrice) filter.basePrice.$lte = Number(maxPrice);
    }
    
    if (search) {
      // 🟢 Tìm kiếm linh hoạt hơn: Theo text index hoặc regex nếu SKU/Tên ngắn
      filter.$or = [
        { productname: { $regex: search, $options: "i" } },
        { description: { $regex: search, $options: "i" } }
      ];
    }

    // 🟢 Nếu tìm kiếm cho màn hình nhập hàng, ta cần trả về danh sách variants chi tiết
    if (req.query.mode === "search_variants") {
      const variantFilter = {};
      if (search) {
        variantFilter.$or = [
          { sku: { $regex: search, $options: "i" } },
        ];
      }

      // Tìm các sản phẩm khớp tên
      const matchedProducts = await Product.find({
        productname: { $regex: search || "", $options: "i" }
      }).select("_id");
      
      const productIds = matchedProducts.map(p => p._id);
      if (productIds.length > 0) {
        variantFilter.$or = [
          ...(variantFilter.$or || []),
          { product: { $in: productIds } }
        ];
      }

      const variants = await ProductVariant.find(variantFilter)
        .populate({
          path: "product",
          populate: [
            { path: "category", select: "categoryname" },
            { path: "brand", select: "brandname" }
          ]
        })
        .populate("color", "name hexCode")
        .limit(limit * 1)
        .sort({ createdAt: -1 });

      return res.status(200).json({
        success: true,
        data: variants,
        total: variants.length
      });
    }

    const products = await Product.find(filter)
      .populate("category", "categoryname")
      .populate("brand", "brandname")
      .populate("gender", "name nameEn slug")
      .populate("availableColors", "name hexCode")
      .limit(limit * 1)
      .skip((page - 1) * limit)
      .sort({ createdAt: -1 });

    const count = await Product.countDocuments(filter);

    // 🟢 Gom nhóm thông tin variant cho mỗi sản phẩm (Product List UI)
    const productsWithStock = await Promise.all(products.map(async (p) => {
      const variants = await ProductVariant.find({ product: p._id }).populate("color", "name");
      const totalStock = variants.reduce((sum, v) => sum + (v.stock || 0), 0);
      const variantInfo = variants.map(v => v.color?.name).filter(Boolean).join(", ");
      
      return {
        ...p.toObject(),
        totalStock,
        variantSummary: variants.length > 0 ? `Có ${variants.length} phiên bản: ${variantInfo}` : "Chưa có phiên bản",
        variantDetails: variants
      };
    }));

    res.status(200).json({
      success: true,
      data: productsWithStock,
      totalPages: Math.ceil(count / limit),
      currentPage: parseInt(page),
      total: count,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Lấy danh sách Serial khả dụng cho một variant
export const getAvailableSerials = async (req, res) => {
  try {
    const { variantId } = req.params;
    const serials = await Serial.find({
      variant: variantId,
      status: "available"
    }).select("serialNumber createdAt");

    res.status(200).json({
      success: true,
      data: serials
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message
    });
  }
};

// Lấy chi tiết sản phẩm kèm variants
export const getProductById = async (req, res) => {
  try {
    const { id } = req.params;

    const product = await Product.findById(id)
      .populate("category", "categoryname")
      .populate("brand", "brandname")
      .populate("gender", "name nameEn slug")
      .populate("availableColors", "name hexCode");

    if (!product) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy sản phẩm",
      });
    }

    const variants = await ProductVariant.find({ 
      product: id
    }).populate("color", "name nameEn hexCode");

    res.status(200).json({
      success: true,
      data: {
        ...product.toObject(),
        variants,
      },
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Cập nhật sản phẩm
export const updateProduct = async (req, res) => {
  try {
    const { id } = req.params;
    const updateData = { ...req.body };

    if (typeof updateData.specifications === 'string') {
      try {
        updateData.specifications = JSON.parse(updateData.specifications);
      } catch (e) {
        delete updateData.specifications;
      }
    }

    if (typeof updateData.availableColors === 'string') {
      try {
        updateData.availableColors = JSON.parse(updateData.availableColors);
      } catch (e) {
        delete updateData.availableColors;
      }
    }

    if (updateData.gender) {
      const genderExists = await Gender.findOne({ 
        _id: updateData.gender, 
        isActive: true 
      });
      if (!genderExists) {
        return res.status(400).json({
          success: false,
          message: "Giới tính không tồn tại hoặc không hoạt động",
        });
      }
    }

    if (updateData.availableColors && updateData.availableColors.length > 0) {
      const colorExists = await Color.find({
        _id: { $in: updateData.availableColors },
        isActive: true
      });
      
      if (colorExists.length !== updateData.availableColors.length) {
        return res.status(400).json({
          success: false,
          message: "Một số màu không tồn tại hoặc không hoạt động",
        });
      }
    }

    let imageUrls = [];
    
    if (updateData.existingImages) {
      try {
        const oldImages = typeof updateData.existingImages === 'string'
          ? JSON.parse(updateData.existingImages)
          : updateData.existingImages;
        if (Array.isArray(oldImages)) {
          imageUrls.push(...oldImages);
        }
      } catch (e) {
        console.error("Parse existingImages error:", e);
      }
    }
    
    if (req.files && req.files.length > 0) {
      const newImages = req.files.map(file => `/uploads/products/${file.filename}`);
      imageUrls.push(...newImages);
    }

    if (imageUrls.length > 0) {
      updateData.images = imageUrls;
    }

    delete updateData.existingImages;

    if (updateData.basePrice) {
      updateData.basePrice = Number(updateData.basePrice);
    }

    const product = await Product.findByIdAndUpdate(id, updateData, {
      new: true,
      runValidators: true,
    })
      .populate("category", "categoryname")
      .populate("brand", "brandname")
      .populate("gender", "name nameEn slug")
      .populate("availableColors", "name hexCode");

    if (!product) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy sản phẩm",
      });
    }

    // Ghi log hoạt động
    if (req.user) {
      await logActivity(
        req.user.id,
        "UPDATE_PRODUCT",
        "Product",
        product._id,
        `Đã cập nhật sản phẩm: ${product.productname}`,
        { productname: product.productname }
      );
    }

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('product:update', { action: 'update', data: product });
    }

    // ⭐ CẬP NHẬT BIẾN THỂ (VARIANTS)
    if (updateData.variants) {
      let parsedVariants = [];
      try {
        parsedVariants = typeof updateData.variants === 'string' 
          ? JSON.parse(updateData.variants) 
          : updateData.variants;
      } catch (e) {
        console.error("Parse variants error:", e);
      }

      if (parsedVariants.length > 0) {
        // Cách đơn giản nhất: Xóa hết variants cũ và tạo lại (hoặc bạn có thể update theo ID)
        // Lưu ý: Trong thực tế nên update theo ID để giữ history, nhưng ở đây ta làm đơn giản
        await ProductVariant.deleteMany({ product: id });
        
        const variantsData = parsedVariants.map((v) => ({
          ...v,
          product: id,
        }));
        await ProductVariant.insertMany(variantsData);
      }
    }

    res.status(200).json({
      success: true,
      message: "Cập nhật sản phẩm thành công",
      data: product,
    });
  } catch (error) {
    console.error("Update product error:", error);
    res.status(400).json({
      success: false,
      message: error.message,
    });
  }
};

// 🔥 XÓA SẢN PHẨM THẬT (HARD DELETE)
export const deleteProduct = async (req, res) => {
  try {
    const { id } = req.params;

    const product = await Product.findById(id);
    if (!product) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy sản phẩm",
      });
    }

    const variants = await ProductVariant.find({ product: id });

    // Xóa ảnh sản phẩm
    if (product.images && product.images.length > 0) {
      product.images.forEach(imagePath => {
        deleteImageFile(imagePath);
      });
    }

    // Xóa ảnh variants
    variants.forEach(variant => {
      if (variant.images && variant.images.length > 0) {
        variant.images.forEach(imagePath => {
          deleteImageFile(imagePath);
        });
      }
    });

    // Xóa variants khỏi DB
    await ProductVariant.deleteMany({ product: id });

    // Xóa sản phẩm khỏi DB
    await Product.findByIdAndDelete(id);

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('product:update', { action: 'delete', id: id });
    }

    res.status(200).json({
      success: true,
      message: "Xóa sản phẩm thành công",
    });
  } catch (error) {
    console.error("Delete product error:", error);
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Thêm variant
export const addVariant = async (req, res) => {
  try {
    const { productId } = req.params;
    const variantData = req.body;

    const product = await Product.findById(productId);
    if (!product) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy sản phẩm",
      });
    }

    const color = await Color.findById(variantData.color);
    if (!color || !color.isActive) {
      return res.status(400).json({
        success: false,
        message: "Màu không tồn tại hoặc không hoạt động",
      });
    }

    let variantImages = [];
    if (req.files && req.files.length > 0) {
      variantImages = req.files.map(file => `/uploads/products/${file.filename}`);
    }

    const variant = await ProductVariant.create({
      ...variantData,
      product: productId,
      images: variantImages.length > 0 ? variantImages : variantData.images || []
    });

    const populatedVariant = await ProductVariant.findById(variant._id)
      .populate("color", "name nameEn hexCode");

    res.status(201).json({
      success: true,
      message: "Thêm variant thành công",
      data: populatedVariant,
    });
  } catch (error) {
    res.status(400).json({
      success: false,
      message: error.message,
    });
  }
};

// Cập nhật variant
export const updateVariant = async (req, res) => {
  try {
    const { variantId } = req.params;
    const updateData = { ...req.body };

    if (updateData.color) {
      const color = await Color.findById(updateData.color);
      if (!color || !color.isActive) {
        return res.status(400).json({
          success: false,
          message: "Màu không tồn tại hoặc không hoạt động",
        });
      }
    }

    if (req.files && req.files.length > 0) {
      const variantImages = req.files.map(file => `/uploads/products/${file.filename}`);
      updateData.images = variantImages;
    }

    const variant = await ProductVariant.findByIdAndUpdate(
      variantId, 
      updateData, 
      { new: true, runValidators: true }
    ).populate("color", "name nameEn hexCode");

    if (!variant) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy variant",
      });
    }

    res.status(200).json({
      success: true,
      message: "Cập nhật variant thành công",
      data: variant,
    });
  } catch (error) {
    res.status(400).json({
      success: false,
      message: error.message,
    });
  }
};

// 🔥 XÓA VARIANT THẬT (HARD DELETE)
export const deleteVariant = async (req, res) => {
  try {
    const { variantId } = req.params;

    const variant = await ProductVariant.findById(variantId);
    if (!variant) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy variant",
      });
    }

    // Xóa ảnh variant
    if (variant.images && variant.images.length > 0) {
      variant.images.forEach(imagePath => {
        deleteImageFile(imagePath);
      });
    }

    // Xóa variant khỏi DB
    await ProductVariant.findByIdAndDelete(variantId);

    res.status(200).json({
      success: true,
      message: "Xóa variant thành công",
    });
  } catch (error) {
    console.error("Delete variant error:", error);
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Lấy variants theo productId
export const getVariantsByProduct = async (req, res) => {
  try {
    const { productId } = req.params;

    const variants = await ProductVariant.find({
      product: productId
    }).populate("color", "name nameEn hexCode");

    res.status(200).json({
      success: true,
      data: variants,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Tìm kiếm nâng cao
export const searchProducts = async (req, res) => {
  try {
    const { 
      colors,
      categories,
      brands,
      genders,
      minPrice,
      maxPrice,
      search,
      page = 1,
      limit = 10 
    } = req.body;

    const filter = { isActive: true };

    if (colors && colors.length > 0) {
      filter.availableColors = { $in: colors };
    }

    if (categories && categories.length > 0) {
      filter.category = { $in: categories };
    }

    if (brands && brands.length > 0) {
      filter.brand = { $in: brands };
    }

    if (genders && genders.length > 0) {
      filter.gender = { $in: genders };
    }

    if (minPrice || maxPrice) {
      filter.basePrice = {};
      if (minPrice) filter.basePrice.$gte = minPrice;
      if (maxPrice) filter.basePrice.$lte = maxPrice;
    }

    if (search) {
      filter.$text = { $search: search };
    }

    const products = await Product.find(filter)
      .populate("category", "categoryname")
      .populate("brand", "brandname")
      .populate("gender", "name nameEn slug")
      .populate("availableColors", "name nameEn hexCode")
      .limit(limit * 1)
      .skip((page - 1) * limit)
      .sort({ createdAt: -1 });

    const count = await Product.countDocuments(filter);

    res.status(200).json({
      success: true,
      data: products,
      pagination: {
        total: count,
        totalPages: Math.ceil(count / limit),
        currentPage: parseInt(page),
        limit: parseInt(limit),
      },
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Lấy sản phẩm theo Gender
export const getProductsByGender = async (req, res) => {
  try {
    const { genderId } = req.params;
    const { page = 1, limit = 10 } = req.query;

    const products = await Product.find({
      gender: genderId,
      isActive: true,
    })
      .populate("category", "categoryname")
      .populate("brand", "brandname")
      .populate("gender", "name nameEn slug")
      .populate("availableColors", "name nameEn hexCode")
      .limit(limit * 1)
      .skip((page - 1) * limit)
      .sort({ createdAt: -1 });

    const count = await Product.countDocuments({
      gender: genderId,
      isActive: true,
    });

    res.status(200).json({
      success: true,
      data: products,
      pagination: {
        total: count,
        totalPages: Math.ceil(count / limit),
        currentPage: parseInt(page),
        limit: parseInt(limit),
      },
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};