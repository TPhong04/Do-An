import ActivityLog from "../models/activityLog.model.js";

/**
 * Ghi lại hoạt động của nhân viên vào Database
 * @param {string} staffId - ID của nhân viên thực hiện
 * @param {string} action - Tên hành động (ví dụ: CONFIRM_ORDER)
 * @param {string} targetType - Loại đối tượng bị tác động (ví dụ: Order)
 * @param {string} targetId - ID của đối tượng bị tác động
 * @param {string} description - Mô tả chi tiết hành động
 * @param {object} metadata - Thông tin bổ sung (tùy chọn)
 */
export const logActivity = async (staffId, action, targetType, targetId, description, metadata = {}) => {
  try {
    const log = new ActivityLog({
      staff: staffId,
      action,
      targetType,
      targetId,
      description,
      metadata,
    });
    await log.save();
    console.log(`[ActivityLog] ${action} on ${targetType} by Staff ${staffId}`);
  } catch (error) {
    console.error("[ActivityLog Error]", error.message);
  }
};
