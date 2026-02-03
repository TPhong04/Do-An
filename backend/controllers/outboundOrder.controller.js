import OutboundOrder from "../models/outboundOrder.model.js";
import { ProductVariant } from "../models/products.model.js";
import Serial from "../models/serial.model.js";
import InventoryHistory from "../models/inventoryHistory.model.js";
import mongoose from "mongoose";
import ExcelJS from "exceljs";
import PDFDocument from "pdfkit";
import moment from "moment";
import pkgTable from "pdfkit-table";
const { PDFTable } = pkgTable;

export const createOutbound = async (req, res) => {
  try {
    const { items, type, referenceId, referenceCode, reason, note } = req.body;
    
    // Tạo mã phiếu tự động PX + Timestamp
    const outCode = `PX${Date.now()}`;
    
    const newOutbound = new OutboundOrder({
      outCode,
      type: type || "adjustment",
      referenceId,
      referenceCode,
      items,
      reason,
      note,
      createdBy: (req.user?.email || "admin"),
      status: "draft",
    });

    await newOutbound.save();
    res.status(201).json({ success: true, data: newOutbound });
  } catch (error) {
    res.status(400).json({ success: false, message: error.message });
  }
};

export const getAllOutbounds = async (req, res) => {
  try {
    const outbounds = await OutboundOrder.find()
      .populate({
        path: "items.variant",
        populate: { path: "product" }
      })
      .sort({ createdAt: -1 });
    res.status(200).json({ success: true, data: outbounds });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

export const getOutboundById = async (req, res) => {
  try {
    const outbound = await OutboundOrder.findById(req.params.id)
      .populate({
        path: "items.variant",
        populate: { path: "product" }
      })
    if (!outbound) return res.status(404).json({ success: false, message: "Không tìm thấy phiếu" });
    res.status(200).json({ success: true, data: outbound });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

export const confirmOutbound = async (req, res) => {
  const useTransaction = process.env.ENABLE_TRANSACTIONS === "true" || process.env.NODE_ENV === "production";
  
  let session = null;
  if (useTransaction) {
    session = await mongoose.startSession();
    session.startTransaction();
  }

  try {
    const outbound = useTransaction 
      ? await OutboundOrder.findById(req.params.id).session(session)
      : await OutboundOrder.findById(req.params.id);

    if (!outbound) throw new Error("Không tìm thấy phiếu xuất hàng");
    if (outbound.status !== "draft") throw new Error("Phiếu này đã được xác nhận hoặc hủy trước đó");

    for (const item of outbound.items) {
      const variant = useTransaction
        ? await ProductVariant.findById(item.variant).session(session)
        : await ProductVariant.findById(item.variant);

      if (!variant) throw new Error(`Không tìm thấy biến thể sản phẩm ID: ${item.variant}`);

      // 1. Kiểm tra tồn kho
      if (variant.stock < item.quantity) {
        throw new Error(`Sản phẩm ${variant.sku || variant._id} không đủ tồn kho (Cần ${item.quantity}, còn ${variant.stock})`);
      }

      // 2. Xử lý Serial nếu có
      if (variant.hasSerial) {
        // Nếu phiếu chưa có serials, tự động bốc FIFO
        if (!item.serials || item.serials.length === 0) {
          const availableSerials = useTransaction
            ? await Serial.find({ variant: variant._id, status: "available" }).sort({ createdAt: 1 }).limit(item.quantity).session(session)
            : await Serial.find({ variant: variant._id, status: "available" }).sort({ createdAt: 1 }).limit(item.quantity);

          if (availableSerials.length < item.quantity) {
            throw new Error(`Sản phẩm ${variant.sku || variant._id} không đủ mã Serial khả dụng`);
          }

          const pickedSerials = availableSerials.map(s => s.serialNumber);
          item.serials = pickedSerials;

          // Xác định status serial dựa trên loại xuất
          let serialStatus = "sold";
          if (outbound.type === "return") serialStatus = "returned";
          else if (outbound.type === "adjustment") serialStatus = "error"; // Hoặc status khác phù hợp

          if (useTransaction) {
            await Serial.updateMany(
              { _id: { $in: availableSerials.map(s => s._id) } },
              { $set: { status: serialStatus, order: outbound.referenceId } },
              { session }
            );
          } else {
            await Serial.updateMany(
              { _id: { $in: availableSerials.map(s => s._id) } },
              { $set: { status: serialStatus, order: outbound.referenceId } }
            );
          }
        } else {
          // Nếu đã chọn serials cụ thể
          const serialDocs = useTransaction
            ? await Serial.find({ serialNumber: { $in: item.serials }, variant: variant._id }).session(session)
            : await Serial.find({ serialNumber: { $in: item.serials }, variant: variant._id });

          if (serialDocs.length !== item.quantity) {
            throw new Error(`Danh sách Serial của ${variant.sku} không hợp lệ`);
          }

          let serialStatus = "sold";
          if (outbound.type === "return") serialStatus = "returned";
          else if (outbound.type === "adjustment") serialStatus = "error";

          for (const s of serialDocs) {
            if (s.status !== "available") throw new Error(`Mã Serial ${s.serialNumber} không khả dụng`);
            s.status = serialStatus;
            s.order = outbound.referenceId;
            if (useTransaction) await s.save({ session });
            else await s.save();
          }
        }
      }

      // 3. Trừ kho
      const oldStock = variant.stock;
      variant.stock -= item.quantity;
      if (useTransaction) await variant.save({ session });
      else await variant.save();

      // 4. Ghi lịch sử kho
      const history = new InventoryHistory({
        variant: variant._id,
        type: outbound.type === "sale" ? "sale" : (outbound.type === "return" ? "return" : "adjustment"),
        referenceId: outbound._id,
        referenceCode: outbound.outCode,
        changeQty: -item.quantity,
        oldStock: oldStock,
        newStock: variant.stock,
        note: outbound.reason || `Xuất kho từ phiếu ${outbound.outCode}`,
        createdBy: outbound.createdBy
      });

      if (useTransaction) await history.save({ session });
      else await history.save();
    }

    outbound.status = "completed";
    outbound.confirmedAt = new Date();

    if (useTransaction) {
      await outbound.save({ session });
      await session.commitTransaction();
    } else {
      await outbound.save();
    }

    // ⭐ PHÁT TÍN HIỆU REAL-TIME
    if (global.io) {
      global.io.emit('inventory:update', { type: 'outbound', data: outbound });
    }

    res.status(200).json({ success: true, message: "Xác nhận xuất kho thành công" });
  } catch (error) {
    if (useTransaction && session) await session.abortTransaction();
    res.status(400).json({ success: false, message: error.message });
  } finally {
    if (useTransaction && session) session.endSession();
  }
};

// ===== EXPORT DETAIL (PDF/EXCEL) =====
export const exportOutboundDetail = async (req, res) => {
  try {
    const { id, format } = req.params;
    const outbound = await OutboundOrder.findById(id);
    if (!outbound) return res.status(404).json({ success: false, message: "Không tìm thấy phiếu" });

    // Chuẩn bị dữ liệu sản phẩm
    const items = [];
    for (let i = 0; i < outbound.items.length; i++) {
      const it = outbound.items[i];
      const variant = await ProductVariant.findById(it.variant).populate("product");
      const productName = variant?.product?.productname || "Sản phẩm";
      const sku = variant?.sku || "-";
      const price = variant?.price || 0;
      items.push({
        index: i + 1,
        productName,
        sku,
        quantity: it.quantity,
        price,
        amount: (price || 0) * (it.quantity || 0),
      });
    }

    const outCode = outbound.outCode;
    const createdBy = outbound.createdBy || "System";
    const createdAt = moment(outbound.createdAt).format("DD/MM/YYYY HH:mm");
    const confirmedAt = outbound.confirmedAt ? moment(outbound.confirmedAt).format("DD/MM/YYYY HH:mm") : "-";
    const referenceCode = outbound.referenceCode || "-";
    const typeText = outbound.type === "sale" ? "BÁN HÀNG" : (outbound.type === "return" ? "TRẢ NCC" : "KHÁC");

    if (format === "pdf") {
      res.setHeader("Content-Type", "application/pdf");
      res.setHeader("Content-Disposition", `attachment; filename=PXK_${outCode}.pdf`);

      const doc = new PDFDocument({ size: "A4", margin: 36 });
      doc.pipe(res);

      doc.fontSize(16).text(`PHIẾU XUẤT KHO`, { align: "center" });
      doc.moveDown(0.5);
      doc.fontSize(12).text(`Mã phiếu: ${outCode}`);
      doc.text(`Loại: ${typeText}`);
      doc.text(`Tham chiếu: ${referenceCode}`);
      doc.text(`Người tạo: ${createdBy}`);
      doc.text(`Tạo lúc: ${createdAt}`);
      doc.text(`Xác nhận lúc: ${confirmedAt}`);
      doc.moveDown(0.5);
      doc.text(outbound.note || "", { italics: true });
      doc.moveDown(1);

      // Bảng chi tiết bằng pdfkit-table
      const table = {
        headers: ["STT", "Tên SP", "SKU", "SL", "Giá", "Thành tiền"],
        rows: items.map(r => [
          r.index,
          r.productName,
          r.sku,
          r.quantity,
          new Intl.NumberFormat("vi-VN").format(r.price),
          new Intl.NumberFormat("vi-VN").format(r.amount),
        ]),
      };
      await doc.table(table, { width: 520 });

      const totalAmount = items.reduce((s, r) => s + r.amount, 0);
      doc.moveDown(1);
      doc.text(`Tổng cộng: ${new Intl.NumberFormat("vi-VN").format(totalAmount)} VND`, { align: "right" });

      doc.end();
      return;
    }

    if (format === "excel") {
      const wb = new ExcelJS.Workbook();
      const ws = wb.addWorksheet("PXK Chi tiết");

      ws.columns = [
        { header: "STT", key: "index", width: 6 },
        { header: "Tên SP", key: "productName", width: 28 },
        { header: "SKU", key: "sku", width: 16 },
        { header: "SL", key: "quantity", width: 8 },
        { header: "Giá", key: "price", width: 14 },
        { header: "Thành tiền", key: "amount", width: 18 },
      ];

      ws.addRow([`Phiếu: ${outCode}`, "", "", "", "", ""]);
      ws.addRow([`Loại: ${typeText}`, "", "", "", "", ""]);
      ws.addRow([`Tham chiếu: ${referenceCode}`, "", "", "", "", ""]);
      ws.addRow([`Người tạo: ${createdBy}`, "", "", "", "", ""]);
      ws.addRow([`Tạo lúc: ${createdAt}`, "", "", "", "", ""]);
      ws.addRow([`Xác nhận: ${confirmedAt}`, "", "", "", "", ""]);
      ws.addRow([]);

      items.forEach(r => ws.addRow({
        index: r.index,
        productName: r.productName,
        sku: r.sku,
        quantity: r.quantity,
        price: r.price,
        amount: r.amount,
      }));

      const totalAmount = items.reduce((s, r) => s + r.amount, 0);
      ws.addRow([]);
      ws.addRow(["", "", "", "", "Tổng cộng", totalAmount]);

      res.setHeader("Content-Type", "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
      res.setHeader("Content-Disposition", `attachment; filename=PXK_${outCode}.xlsx`);
      await wb.xlsx.write(res);
      res.end();
      return;
    }

    return res.status(400).json({ success: false, message: "Định dạng không hợp lệ" });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};

// ===== EXPORT LIST (EXCEL/PDF) =====
export const exportOutboundList = async (req, res) => {
  try {
    const { format } = req.params;
    const { start, end, status, ids } = req.query;

    let query = {};
    if (status) query.status = status;
    if (ids) {
      const list = ids.split(",").map(s => s.trim()).filter(Boolean);
      query._id = { $in: list };
    }
    if (start || end) {
      query.createdAt = {};
      if (start) query.createdAt.$gte = new Date(start);
      if (end) query.createdAt.$lte = new Date(end);
    }

    const outbounds = await OutboundOrder.find(query).sort({ createdAt: -1 });

    if (format === "excel") {
      const wb = new ExcelJS.Workbook();
      const ws = wb.addWorksheet("Báo cáo xuất kho");

      ws.columns = [
        { header: "Mã phiếu", key: "outCode", width: 18 },
        { header: "Loại", key: "type", width: 12 },
        { header: "Tham chiếu", key: "ref", width: 22 },
        { header: "Trạng thái", key: "status", width: 12 },
        { header: "Người tạo", key: "createdBy", width: 20 },
        { header: "Tạo lúc", key: "createdAt", width: 20 },
        { header: "Xác nhận", key: "confirmedAt", width: 20 },
        { header: "Số dòng", key: "itemCount", width: 10 },
        { header: "Tổng SL", key: "totalQty", width: 10 },
      ];

      outbounds.forEach(o => {
        const itemCount = o.items?.length || 0;
        const totalQty = o.items?.reduce((s, it) => s + (it.quantity || 0), 0) || 0;
        ws.addRow({
          outCode: o.outCode,
          type: o.type,
          ref: o.referenceCode || "-",
          status: o.status,
          createdBy: o.createdBy || "-",
          createdAt: moment(o.createdAt).format("DD/MM/YYYY HH:mm"),
          confirmedAt: o.confirmedAt ? moment(o.confirmedAt).format("DD/MM/YYYY HH:mm") : "-",
          itemCount,
          totalQty,
        });
      });

      const monthText = moment().format("YYYYMM");
      res.setHeader("Content-Type", "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet");
      res.setHeader("Content-Disposition", `attachment; filename=Bao_Cao_Kho_${monthText}.xlsx`);
      await wb.xlsx.write(res);
      res.end();
      return;
    }

    if (format === "pdf") {
      res.setHeader("Content-Type", "application/pdf");
      const monthText = moment().format("YYYYMM");
      res.setHeader("Content-Disposition", `attachment; filename=Bao_Cao_Kho_${monthText}.pdf`);

      const doc = new PDFDocument({ size: "A4", margin: 36 });
      doc.pipe(res);
      doc.fontSize(16).text(`BÁO CÁO XUẤT KHO`, { align: "center" });
      doc.moveDown(1);

      const headers = ["Mã phiếu", "Loại", "Tham chiếu", "Trạng thái", "Người tạo", "Tạo lúc", "Xác nhận", "Số dòng", "Tổng SL"];
      const rows = outbounds.map(o => [
        o.outCode,
        o.type,
        o.referenceCode || "-",
        o.status,
        o.createdBy || "-",
        moment(o.createdAt).format("DD/MM/YYYY HH:mm"),
        o.confirmedAt ? moment(o.confirmedAt).format("DD/MM/YYYY HH:mm") : "-",
        o.items?.length || 0,
        o.items?.reduce((s, it) => s + (it.quantity || 0), 0) || 0,
      ]);
      await doc.table({ headers, rows }, { width: 520 });
      doc.end();
      return;
    }

    return res.status(400).json({ success: false, message: "Định dạng không hợp lệ" });
  } catch (error) {
    res.status(500).json({ success: false, message: error.message });
  }
};
