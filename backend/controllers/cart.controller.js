import { Cart } from "../models/cart.model.js";
import { Product, ProductVariant } from "../models/products.model.js";

const getIds = (req) => {
  const userId = req.user?.id;
  const cartKey = req.query.cartKey || req.body?.cartKey;
  return { userId, cartKey };
};

const ensureCart = async ({ userId, cartKey }) => {
  let cart = null;
  if (userId) {
    cart = await Cart.findOne({ user: userId });
    if (!cart) {
      cart = await Cart.create({ user: userId, items: [], totalAmount: 0, itemCount: 0 });
    }
  } else if (cartKey) {
    cart = await Cart.findOne({ sessionKey: cartKey });
    if (!cart) {
      cart = await Cart.create({ sessionKey: cartKey, items: [], totalAmount: 0, itemCount: 0 });
    }
  } else {
    const newKey = `guest-${Date.now()}-${Math.round(Math.random() * 1e9)}`;
    cart = await Cart.create({ sessionKey: newKey, items: [], totalAmount: 0, itemCount: 0 });
  }
  return cart;
};

// Lấy giỏ hàng của user
export const getCart = async (req, res) => {
  try {
    const ids = getIds(req);
    const cart = await ensureCart(ids);

    res.status(200).json({
      success: true,
      data: cart,
      cartKey: cart.sessionKey || undefined
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Thêm sản phẩm vào giỏ hàng
export const addToCart = async (req, res) => {
  try {
    const ids = getIds(req);
    const { productId, variantId, quantity = 1 } = req.body;

    // Validate input
    if (!productId || !variantId) {
      return res.status(400).json({
        success: false,
        message: "Thiếu thông tin sản phẩm hoặc biến thể",
      });
    }

    if (quantity < 1) {
      return res.status(400).json({
        success: false,
        message: "Số lượng phải lớn hơn 0",
      });
    }

    // Kiểm tra sản phẩm tồn tại
    const product = await Product.findById(productId);
    if (!product || !product.isActive) {
      return res.status(404).json({
        success: false,
        message: "Sản phẩm không tồn tại hoặc không còn bán",
      });
    }

    // ⭐ XỬ LÝ CẢ TRƯỜNG HỢP CÓ VÀ KHÔNG CÓ VARIANT
    let variant = null;
    let variantData = {
      color: "Mặc định",
      size: null,
      sku: product.sku || `SKU-${productId}`,
      price: product.basePrice,
      stock: product.stock || 999,
      images: product.images || []
    };

    // Kiểm tra xem variantId có phải là ProductVariant riêng không
    if (variantId !== productId) {
      variant = await ProductVariant.findById(variantId);
      
      if (!variant || !variant.isActive) {
        return res.status(404).json({
          success: false,
          message: "Phiên bản sản phẩm không tồn tại",
        });
      }

      // Cập nhật thông tin từ variant
      variantData = {
        color: variant.color,
        size: variant.size,
        sku: variant.sku,
        price: variant.price,
        stock: variant.stock,
        images: variant.images || product.images
      };
    }

    // Kiểm tra tồn kho
    if (variantData.stock < quantity) {
      return res.status(400).json({
        success: false,
        message: `Chỉ còn ${variantData.stock} sản phẩm trong kho`,
      });
    }

    // Tìm hoặc tạo giỏ hàng
    let cart = null;
    if (ids.userId) {
      cart = await Cart.findOne({ user: ids.userId }) || new Cart({ user: ids.userId, items: [] });
    } else if (ids.cartKey) {
      cart = await Cart.findOne({ sessionKey: ids.cartKey }) || new Cart({ sessionKey: ids.cartKey, items: [] });
    } else {
      const newKey = `guest-${Date.now()}-${Math.round(Math.random() * 1e9)}`;
      cart = new Cart({ sessionKey: newKey, items: [] });
    }

    // Kiểm tra sản phẩm đã có trong giỏ chưa (dựa vào variantId)
    const existingItemIndex = cart.items.findIndex(
(item) => item.variant.toString() === variantId
    );

    if (existingItemIndex > -1) {
      // Nếu đã có, cộng dồn số lượng
      const newQuantity = cart.items[existingItemIndex].quantity + quantity;
      
      if (newQuantity > variantData.stock) {
        return res.status(400).json({
          success: false,
          message: `Chỉ còn ${variantData.stock} sản phẩm trong kho`,
        });
      }
      
      cart.items[existingItemIndex].quantity = newQuantity;
      cart.items[existingItemIndex].totalPrice = 
        cart.items[existingItemIndex].price * newQuantity;
    } else {
      // Nếu chưa có, thêm mới
      cart.items.push({
        product: productId,
        variant: variantId, // Có thể bằng productId nếu không có variant riêng
        productName: product.productname,
        productImage: variantData.images[0] || product.images[0] || "",
        color: variantData.color,
        size: variantData.size || "",
        sku: variantData.sku,
        price: variantData.price,
        quantity,
        totalPrice: variantData.price * quantity,
      });
    }

    await cart.save();

    res.status(200).json({
      success: true,
      message: "Đã thêm vào giỏ hàng",
      data: cart,
      cartKey: cart.sessionKey || undefined
    });
  } catch (error) {
    console.error("Lỗi khi thêm vào giỏ hàng:", error);
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Cập nhật số lượng sản phẩm trong giỏ
export const updateCartItem = async (req, res) => {
  try {
    const ids = getIds(req);
    const { variantId, quantity } = req.body;

    if (quantity < 1) {
      return res.status(400).json({
        success: false,
        message: "Số lượng phải lớn hơn 0",
      });
    }

    const cart = ids.userId 
      ? await Cart.findOne({ user: ids.userId })
      : await Cart.findOne({ sessionKey: ids.cartKey });
    if (!cart) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy giỏ hàng",
      });
    }

    const itemIndex = cart.items.findIndex(
      (item) => item.variant.toString() === variantId
    );

    if (itemIndex === -1) {
      return res.status(404).json({
        success: false,
        message: "Sản phẩm không có trong giỏ hàng",
      });
    }

    // ⭐ Kiểm tra tồn kho - Xử lý cả 2 trường hợp
    let availableStock;
    
    // Kiểm tra xem variantId có phải là ProductVariant riêng không
    const variant = await ProductVariant.findById(variantId);
    if (variant) {
      availableStock = variant.stock;
    } else {
      // Nếu không phải variant riêng, lấy từ Product
      const product = await Product.findById(cart.items[itemIndex].product);
      availableStock = product?.stock || 999;
    }

    if (quantity > availableStock) {
      return res.status(400).json({
        success: false,
        message: `Chỉ còn ${availableStock} sản phẩm trong kho`,
      });
    }

    cart.items[itemIndex].quantity = quantity;
cart.items[itemIndex].totalPrice = 
      cart.items[itemIndex].price * quantity;

    await cart.save();

    res.status(200).json({
      success: true,
      message: "Đã cập nhật giỏ hàng",
      data: cart,
      cartKey: cart.sessionKey || undefined
    });
  } catch (error) {
    console.error("Lỗi khi cập nhật giỏ hàng:", error);
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Xóa sản phẩm khỏi giỏ hàng
export const removeFromCart = async (req, res) => {
  try {
    const ids = getIds(req);
    const { variantId } = req.params;

    // Sử dụng findOneAndUpdate để tránh lỗi VersionError (Race condition)
    const filter = ids.userId ? { user: ids.userId } : { sessionKey: ids.cartKey };
    const cart = await Cart.findOneAndUpdate(
      filter,
      { $pull: { items: { variant: variantId } } },
      { new: true } // Trả về document sau khi update
    );

    if (!cart) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy giỏ hàng",
      });
    }

    res.status(200).json({
      success: true,
      message: "Đã xóa sản phẩm khỏi giỏ hàng",
      data: cart,
      cartKey: cart.sessionKey || undefined
    });
  } catch (error) {
    console.error("Lỗi khi xóa khỏi giỏ hàng:", error);
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Xóa toàn bộ giỏ hàng
export const clearCart = async (req, res) => {
  try {
    const ids = getIds(req);

    // Sử dụng findOneAndUpdate để tránh lỗi VersionError
    const filter = ids.userId ? { user: ids.userId } : { sessionKey: ids.cartKey };
    const cart = await Cart.findOneAndUpdate(
      filter,
      { $set: { items: [], totalAmount: 0 } },
      { new: true }
    );

    if (!cart) {
      return res.status(404).json({
        success: false,
        message: "Không tìm thấy giỏ hàng",
      });
    }

    res.status(200).json({
      success: true,
      message: "Đã xóa toàn bộ giỏ hàng",
      data: cart,
      cartKey: cart.sessionKey || undefined
    });
  } catch (error) {
    console.error("Lỗi khi xóa giỏ hàng:", error);
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};

// Validate giỏ hàng trước khi checkout
export const validateCart = async (req, res) => {
  try {
    const ids = getIds(req);
    const cart = ids.userId 
      ? await Cart.findOne({ user: ids.userId }) 
      : await Cart.findOne({ sessionKey: ids.cartKey });
    if (!cart || cart.items.length === 0) {
      return res.status(400).json({
        success: false,
        message: "Giỏ hàng trống",
      });
    }

    const errors = [];
    const validItems = [];

    // Kiểm tra từng item
    for (const item of cart.items) {
      // ⭐ Kiểm tra xem có phải variant riêng không
      const variant = await ProductVariant.findById(item.variant);
      
      if (variant) {
        // Nếu là variant riêng
        if (!variant.isActive) {
          errors.push({
            variantId: item.variant,
            sku: item.sku,
            message: "Sản phẩm không còn tồn tại",
          });
          continue;
        }
        
        // Thêm thông tin stock và hasSerial vào item để frontend dùng
        const itemObj = item.toObject();
        itemObj.stock = variant.stock;
        itemObj.hasSerial = variant.hasSerial;

        if (variant.stock < item.quantity) {
          errors.push({
            variantId: item.variant,
            sku: item.sku,
            message: `Chỉ còn ${variant.stock} sản phẩm trong kho`,
            availableStock: variant.stock,
          });
        }

        if (variant.price !== item.price) {
          errors.push({
            variantId: item.variant,
            sku: item.sku,
            message: "Giá sản phẩm đã thay đổi",
            oldPrice: item.price,
            newPrice: variant.price,
          });
          itemObj.price = variant.price; // Cập nhật giá mới nhất
          itemObj.totalPrice = variant.price * item.quantity;
        }
        
        validItems.push(itemObj);
      } else {
        // Nếu không phải variant riêng, kiểm tra Product
        const product = await Product.findById(item.product);
        
        if (!product || !product.isActive) {
          errors.push({
            variantId: item.variant,
            sku: item.sku,
            message: "Sản phẩm không còn tồn tại",
          });
          continue;
        }

        const itemObj = item.toObject();
        const productStock = product.stock || 0;
        itemObj.stock = productStock;
        itemObj.hasSerial = false; // Mặc định nếu không có variant thì không có serial phức tạp

        if (productStock < item.quantity) {
          errors.push({
            variantId: item.variant,
            sku: item.sku,
            message: `Chỉ còn ${productStock} sản phẩm trong kho`,
            availableStock: productStock,
          });
        }

        if (product.basePrice !== item.price) {
          errors.push({
            variantId: item.variant,
            sku: item.sku,
            message: "Giá sản phẩm đã thay đổi",
            oldPrice: item.price,
            newPrice: product.basePrice,
          });
          itemObj.price = product.basePrice;
          itemObj.totalPrice = product.basePrice * item.quantity;
        }
        
        validItems.push(itemObj);
      }
    }

    res.status(200).json({
      success: true,
      isValid: errors.length === 0,
      errors,
      data: {
        items: validItems,
        totalAmount: validItems.reduce((sum, i) => sum + i.totalPrice, 0),
        itemCount: validItems.reduce((sum, i) => sum + i.quantity, 0),
      },
      cartKey: cart.sessionKey || undefined
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      message: error.message,
    });
  }
};
