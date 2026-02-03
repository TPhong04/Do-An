import { Order } from "../models/order.model.js";

// 1. LẤY THỐNG KÊ TỔNG QUAN (DASHBOARD)
// Mục đích: Hiển thị 4 ô số liệu trên cùng (Doanh thu, Đơn hàng, Chờ xử lý...)
export const getDashboardStats = async (req, res) => {
  try {
    // A. Đếm số lượng đơn theo trạng thái
    const totalOrders = await Order.countDocuments();
    const pendingOrders = await Order.countDocuments({ status: "pending" });
    const processingOrders = await Order.countDocuments({ status: { $in: ["preparing", "shipping"] } });
    const cancelledOrders = await Order.countDocuments({ status: "cancelled" });
    const completedOrders = await Order.countDocuments({ status: { $in: ["delivered", "completed"] } });

    // B. Tính tổng doanh thu (Chỉ tính đơn đã giao thành công/hoàn thành)
    // Dùng Aggregate để tính tổng trường totalAmount
    const revenueAgg = await Order.aggregate([
      { 
        $match: { 
          status: { $in: ["delivered", "completed"] } // Chỉ tính đơn thành công
        } 
      },
      { 
        $group: { 
          _id: null, 
          total: { $sum: "$totalAmount" } // Cộng dồn tiền
        } 
      }
    ]);

    const totalRevenue = revenueAgg.length > 0 ? revenueAgg[0].total : 0;

    res.status(200).json({
      success: true,
      data: {
        totalRevenue,
        totalOrders,
        pendingOrders,
        processingOrders,
        cancelledOrders,
        completedOrders
      }
    });

  } catch (error) {
    console.error("Lỗi Dashboard Stats:", error);
    res.status(500).json({ success: false, message: error.message });
  }
};

// 2. BIỂU ĐỒ DOANH THU (CHART)
// Mục đích: Trả về dữ liệu để vẽ biểu đồ theo Ngày/Tháng
// Query params: ?period=day hoặc ?period=month
export const getRevenueReport = async (req, res) => {
  try {
    const { period } = req.query; // 'day', 'month', 'year'
    
    // Định dạng ngày tháng trả về theo period
    let dateFormat = "%Y-%m-%d"; // Mặc định theo ngày (Ví dụ: 2024-12-25)
    if (period === 'month') dateFormat = "%Y-%m"; // Theo tháng (Ví dụ: 2024-12)
    if (period === 'year') dateFormat = "%Y";     // Theo năm (Ví dụ: 2024)

    const revenueData = await Order.aggregate([
      {
        $match: {
          // Chỉ lấy đơn hàng không bị hủy (Hoặc chỉ lấy delivered tùy bạn chọn)
          // Ở đây tôi lấy tất cả đơn trừ đơn hủy để xem xu hướng bán hàng
          status: { $ne: "cancelled" } 
        }
      },
      {
        $group: {
          _id: { 
            $dateToString: { format: dateFormat, date: "$createdAt" } 
          },
          totalRevenue: { $sum: "$totalAmount" }, // Tổng tiền
          count: { $sum: 1 } // Số lượng đơn
        }
      },
      { $sort: { _id: 1 } } // Sắp xếp ngày tăng dần
    ]);

    res.status(200).json({
      success: true,
      data: revenueData
    });

  } catch (error) {
    console.error("Lỗi Revenue Report:", error);
    res.status(500).json({ success: false, message: error.message });
  }
};

// 3. TOP SẢN PHẨM BÁN CHẠY
// Mục đích: Tìm xem sản phẩm nào xuất hiện nhiều nhất trong các đơn hàng
export const getTopSellingProducts = async (req, res) => {
  try {
    const limit = parseInt(req.query.limit) || 5; // Mặc định lấy top 5

    const topProducts = await Order.aggregate([
      // Bước 1: Chỉ lấy đơn thành công (để tính thực tế bán được)
      { 
        $match: { status: { $in: ["delivered", "completed"] } } 
      },
      // Bước 2: "Tháo rời" mảng items. 
      // VD: 1 đơn có 3 món -> tách thành 3 document riêng để tính toán
      { $unwind: "$items" },
      // Bước 3: Gom nhóm theo Product ID (hoặc tên)
      {
        $group: {
          _id: "$items.product", // Gom theo ID sản phẩm
          productName: { $first: "$items.productName" },
          productImage: { $first: "$items.productImage" },
          sku: { $first: "$items.sku" },
          color: { $first: "$items.color" },
          size: { $first: "$items.size" },
          totalQuantity: { $sum: "$items.quantity" }, // Tổng số lượng bán
          totalRevenue: { $sum: "$items.totalPrice" } // Tổng tiền thu về từ sp này
        }
      },
      // Bước 4: Sắp xếp giảm dần theo số lượng bán
      { $sort: { totalQuantity: -1 } },
      // Bước 5: Lấy Top N
      { $limit: limit }
    ]);

    res.status(200).json({
      success: true,
      data: topProducts
    });

  } catch (error) {
    console.error("Lỗi Top Products:", error);
    res.status(500).json({ success: false, message: error.message });
  }
};