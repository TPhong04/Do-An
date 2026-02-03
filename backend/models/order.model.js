import mongoose from "mongoose";

// Schema cho item trong đơn hàng
const orderItemSchema = new mongoose.Schema({
  product: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "Product",
    required: true,
  },
  variant: {
    type: mongoose.Schema.Types.ObjectId,
    ref: "ProductVariant",
    required: false, // Bỏ bắt buộc để linh hoạt hơn
  },
  // Snapshot thông tin tại thời điểm đặt hàng
  productName: { type: String, required: true },
  productImage: { type: String },
  color: { type: String },
  size: { type: String },
  sku: { type: String }, // Bỏ required true
  
  // Danh sách serial cho sản phẩm này (nếu có)
  serials: [
    {
      type: String,
      uppercase: true,
      trim: true,
    },
  ],
  
  // Giá và số lượng
  price: { type: Number, required: true },
  quantity: { type: Number, required: true, min: 1 },
  totalPrice: { type: Number, required: true },
}, { _id: false });

// Schema cho đơn hàng
const orderSchema = new mongoose.Schema({
  // Thông tin người đặt
  user: {
    type: String,
    required: true,
  },
  orderNumber: {
    type: String,
    unique: true,
    sparse: true,
  },

  // --- THÔNG TIN GIAO NHẬN (MỚI THÊM) ---
  shippingMethod: { 
    type: String, 
    enum: ['ship', 'pickup'], 
    default: 'ship' 
  },
  pickupStore: { type: String }, // Lưu tên cửa hàng nếu chọn pickup
  pickupDate: { type: String },  // Lưu ngày giờ hẹn lấy

  // Thông tin khách hàng
  customerName: { 
    type: String, 
    required: true,
    trim: true,
  },
  customerPhone: { 
    type: String, 
    required: true,
    trim: true,
  },
  customerEmail: {
    type: String,
    trim: true,
  },
  
  // Địa chỉ giao hàng (Nếu pickup thì đây là địa chỉ store)
  deliveryAddress: { 
    type: String, 
    required: true,
  },
  
  note: String,

  // Danh sách sản phẩm
  items: [orderItemSchema],

  // Tài chính
  totalAmount: { type: Number, required: true },
  couponCode: { type: String, trim: true },
  discountAmount: { type: Number, default: 0 },
  
  // Phương thức thanh toán: Thêm 'pickup_pay'
  paymentMethod: { 
    type: String, 
    enum: ['cod', 'banking', 'pickup_pay'], 
    default: 'cod' 
  },
  
  // Trạng thái đơn hàng
  status: {
    type: String,
    enum: ['pending', 'confirmed', 'preparing', 'shipping', 'delivered', 'cancelled', 'failed'],
    default: 'pending',
  },

  // Trạng thái thanh toán
  paymentStatus: {
    type: String,
    enum: ['unpaid', 'paid', 'refunded'],
    default: 'unpaid',
  },

  // Thời gian
  orderDate: {
    type: Date,
    default: Date.now,
  },
  confirmedAt: Date,
  deliveredAt: Date,
  cancelledAt: Date,

  // Lý do hủy (nếu có)
  cancellationReason: String,

  // Tracking (nếu có)
  trackingNumber: String,

  // Nhân viên xử lý đơn hàng
  handledBy: {
    type: String,
  },
}, { 
  timestamps: true,
});

// Middleware tạo order number tự động (Giữ nguyên logic cũ của bạn)
orderSchema.pre('save', async function(next) {
  if (this.isNew && !this.orderNumber) {
    const date = new Date();
    const year = date.getFullYear();
    const month = String(date.getMonth() + 1).padStart(2, '0');
    const day = String(date.getDate()).padStart(2, '0');
    
    // Đếm số đơn hàng trong ngày
    const startOfDay = new Date(date.setHours(0, 0, 0, 0));
    const endOfDay = new Date(date.setHours(23, 59, 59, 999));
    
    const count = await mongoose.model('Order').countDocuments({
      createdAt: { // Sửa orderDate thành createdAt để chuẩn mongoose
        $gte: startOfDay,
        $lt: endOfDay,
      },
    });
    
    // Format: ORD-YYYYMMDD-XXXX
    const sequence = String(count + 1).padStart(4, '0');
    this.orderNumber = `ORD-${year}${month}${day}-${sequence}`;
  }
  next();
});

export const Order = mongoose.model("Order", orderSchema);
