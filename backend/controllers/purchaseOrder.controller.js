import PurchaseOrder from "../models/purchaseOrder.model.js";
import { ProductVariant } from "../models/products.model.js";
import Serial from "../models/serial.model.js";
import InventoryHistory from "../models/inventoryHistory.model.js";
import mongoose from "mongoose";
import { logActivity } from "../utils/logger.js";

// --- BƯỚC 3 SẼ TRIỂN KHAI LOGIC CHI TIẾT ---

export const createPO = async (req, res) => {
  try {
    const { items, supplier, note } = req.body;
    
    // Tạo mã phiếu tự động PN + Timestamp
    const poCode = `PN${Date.now()}`;
    
    const newPO = new PurchaseOrder({
      poCode,
      supplier,
      items,
      note,
      createdBy: (req.user?.email || req.user?.id),
      status: "draft",
    });

    await newPO.save();

    // Ghi log hoạt động
    await logActivity(
      req.user.id,
      "CREATE_PURCHASE_ORDER",
      "PurchaseOrder",
      newPO._id,
      `Đã tạo phiếu nhập hàng mới: ${newPO.poCode}`,
      { poCode: newPO.poCode }
    );

    res.status(201).json({ success: true, data: newPO });
  } catch (error) {
    res.status(400).json({ success: false, message: error.message });
  }
};

export const getAllPOs = async (req, res) => {
  try {
    const pos = await PurchaseOrder.find()
      .populate({
        path: "items.variant",
        populate: { path: "product" }
      })
      .sort({ createdAt: -1 });
    res.status(200).json({ success: true, data: pos });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

export const getPOById = async (req, res) => {
  try {
    const po = await PurchaseOrder.findById(req.params.id)
      .populate({
        path: "items.variant",
        populate: { path: "product" }
      })
      ;
    if (!po) return res.status(404).json({ success: false, message: "Không tìm thấy phiếu" });
    res.status(200).json({ success: true, data: po });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

export const updatePO = async (req, res) => {
  try {
    const po = await PurchaseOrder.findById(req.params.id);
    if (!po) return res.status(404).json({ success: false, message: "Không tìm thấy phiếu" });
    if (po.status !== "draft") return res.status(400).json({ success: false, message: "Chỉ có thể sửa phiếu nháp" });

    // Cập nhật dữ liệu từ req.body
    Object.assign(po, req.body);
    
    // Sử dụng .save() để kích hoạt middleware pre('save') tính lại totalAmount
    await po.save();
    
    res.status(200).json({ success: true, data: po });
  } catch (error) {
    res.status(400).json({ success: false, message: error.message });
  }
};

// LOGIC QUAN TRỌNG NHẤT: XÁC NHẬN NHẬP KHO (TRANSACTION)
export const confirmPO = async (req, res) => {
  // Kiểm tra xem có bật Transaction hay không (Mặc định bật, tắt nếu là môi trường Dev Standalone)
  const useTransaction = process.env.ENABLE_TRANSACTIONS === "true" || process.env.NODE_ENV === "production";
  
  let session = null;
  if (useTransaction) {
    session = await mongoose.startSession();
    session.startTransaction();
  } else {
    console.warn("WARN: Running in non-transactional mode. Data integrity is not guaranteed.");
  }

  try {
    const po = useTransaction 
      ? await PurchaseOrder.findById(req.params.id).session(session)
      : await PurchaseOrder.findById(req.params.id);

    if (!po) throw new Error("Không tìm thấy phiếu nhập hàng");
    if (po.status !== "draft") throw new Error("Phiếu này đã được xác nhận hoặc hủy trước đó");

    for (const item of po.items) {
      const variant = useTransaction
        ? await ProductVariant.findById(item.variant).session(session)
        : await ProductVariant.findById(item.variant);

      if (!variant) throw new Error(`Không tìm thấy biến thể sản phẩm ID: ${item.variant}`);

      // 1. Kiểm tra Serial nếu sản phẩm yêu cầu quản lý Serial
      if (variant.hasSerial) {
        if (!item.serials || item.serials.length !== item.quantity) {
          throw new Error(`Sản phẩm ${variant.sku || variant._id} yêu cầu nhập đủ ${item.quantity} mã Serial`);
        }

        // Kiểm tra xem Serial đã tồn tại trong hệ thống chưa
        const existingSerial = useTransaction
          ? await Serial.findOne({ serialNumber: { $in: item.serials } }).session(session)
          : await Serial.findOne({ serialNumber: { $in: item.serials } });
        
        if (existingSerial) {
          throw new Error(`Mã Serial ${existingSerial.serialNumber} đã tồn tại trong hệ thống`);
        }

        // Tạo danh sách Serial mới
        const serialDocs = item.serials.map(sn => ({
          serialNumber: sn,
          variant: variant._id,
          status: "available",
          purchaseOrder: po._id
        }));

        if (useTransaction) {
          await Serial.insertMany(serialDocs, { session });
        } else {
          await Serial.insertMany(serialDocs);
        }
      }

      // 2. Tính toán giá vốn trung bình (MAC)
      const oldStock = variant.stock || 0;
      const oldCost = variant.costPrice || 0;
      const importQty = item.quantity;
      const importPrice = item.importPrice;
      const oldStockBeforeUpdate = variant.stock;
      
      if (oldStock + importQty > 0) {
        const newMAC = ((oldStock * oldCost) + (importQty * importPrice)) / (oldStock + importQty);
        variant.costPrice = Math.round(newMAC);
      }

      variant.stock += importQty;

      if (useTransaction) {
        await variant.save({ session });
      } else {
        await variant.save();
      }

      // 4. Ghi log lịch sử kho (InventoryHistory)
      const history = new InventoryHistory({
        variant: variant._id,
        type: "import",
        referenceId: po._id,
        referenceCode: po.poCode,
        changeQty: importQty,
        oldStock: oldStockBeforeUpdate,
        newStock: variant.stock,
        note: `Nhập hàng từ phiếu ${po.poCode}`,
        createdBy: req.user.id
      });

      if (useTransaction) {
        await history.save({ session });
      } else {
        await history.save();
      }
    }

    // 5. Cập nhật trạng thái phiếu nhập
    po.status = "completed";
    po.confirmedAt = new Date();

    if (useTransaction) {
      await po.save({ session });
      await session.commitTransaction();
    } else {
      await po.save();
    }

    // Ghi log hoạt động
    await logActivity(
      req.user.id,
      "CONFIRM_PURCHASE_ORDER",
      "PurchaseOrder",
      po._id,
      `Đã xác nhận nhập kho phiếu hàng: ${po.poCode}`,
      { poCode: po.poCode }
    );

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('inventory:update', { type: 'import', data: po });
    }

    res.status(200).json({ success: true, message: "Xác nhận nhập kho thành công, tồn kho và giá vốn đã được cập nhật" });
  } catch (error) {
    if (useTransaction && session) {
      await session.abortTransaction();
    }
    res.status(400).json({ success: false, message: error.message });
  } finally {
    if (useTransaction && session) {
      session.endSession();
    }
  }
};

export const deletePO = async (req, res) => {
  try {
    const po = await PurchaseOrder.findById(req.params.id);
    if (!po) return res.status(404).json({ success: false, message: "Không tìm thấy phiếu" });
    if (po.status !== "draft") return res.status(400).json({ success: false, message: "Chỉ có thể xóa phiếu nháp" });

    await PurchaseOrder.findByIdAndDelete(req.params.id);
    res.status(200).json({ success: true, message: "Đã xóa phiếu nhập hàng" });
  } catch (error) {
    res.status(400).json({ success: false, message: error.message });
  }
};
