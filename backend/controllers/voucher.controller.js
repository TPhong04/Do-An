import Voucher from "../models/voucher.model.js";
import generateCode from "../utils/generatecode.js";

export const getAllVoucher = async (req, res) => {
  try {
    const vouchers = await Voucher.find();
    res.json(vouchers);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

export const getVoucherById = async (req, res) => {
  try {
    const vouchers = await Voucher.findById(req.params.id);

    if (!vouchers) {
      return res.status(404).json({ message: "Voucher không tồn tại" });
    }
    res.json(vouchers);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
export const createdVoucher = async (req, res) => {
  try {
    const { special_day, discount, start_date, end_date } = req.body;
    const code_voucher = generateCode();

    const newVoucher = await Voucher.create({
      code_voucher,
      special_day,
      discount,
      start_date,
      end_date,
    });

    res.status(201).json({
      message: "Tạo voucher thành công",
      vouchers: newVoucher,
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
export const updatedVoucher = async (req, res) => {
  try {
    const vouchers = await Voucher.findByIdAndUpdate(req.params.id, req.body, {
      new: true,
    });

    if (!vouchers)
      return res.status(404).json({ message: "Voucher không tồn tại" });

    res.json(vouchers);
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
export const deletedVoucher = async (req, res) => {
  try {
    const vouchers = await Voucher.findByIdAndDelete(req.params.id);

    if (!vouchers)
      return res.status(404).json({ message: "Voucher không tồn tại" });

    res.json({ message: "Xóa voucher thành công" });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};

export const applyVoucher = async (req, res) => {
  try {
    const { code_voucher, totalAmount } = req.body;

    const vouchers = await Voucher.findOne({ code_voucher });
    if (!vouchers)
      return res.status(400).json({ message: "Mã voucher không tồn tại " });
    // kiểm tra xem mã còn thơi gian hiệu lựuc
    const today = new Date();
    if (today < vouchers.start_date || today > vouchers.end_date) {
      return res.status(400).json({ message: "Mã voucher đã hết hạn" });
    }
    // kiểm tra mã còn hoạt dộng
    if (vouchers.status !== "active") {
      res.status(400).json({ message: "Mã voucher không khả dụng" });
    }

    // áp mã thành công sẽ tính giá theo % được giảm
    const discountAmount = (totalAmount * vouchers.discount) / 100;
    const totalPrice = totalAmount - discountAmount;

    res.json({
      message: "Áp dụng mã giảm giá thành công ",
      vouchers: {
        code_voucher: vouchers.code_voucher,
        discount: vouchers.discount + "%",
      },
      discountAmount,
      totalPrice,
    });
  } catch (error) {
    res.status(500).json({ message: error.message });
  }
};
