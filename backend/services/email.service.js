import nodemailer from "nodemailer";

// Cấu hình email transporter
const transporter = nodemailer.createTransport({
  service: "gmail", // Hoặc 'outlook', 'yahoo', etc.
  auth: {
    user: process.env.EMAIL_USER, // Email của bạn
    pass: process.env.EMAIL_PASSWORD, // App Password của Gmail
  },
});

// Hàm gửi mã xác thực
export const sendResetCode = async (email, resetCode) => {
  const mailOptions = {
    from: `"Royal Watch" <${process.env.EMAIL_USER}>`,
    to: email,
    subject: "Mã xác thực đặt lại mật khẩu - Royal Watch",
    html: `
      <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto;">
        <div style="background-color: #333333; padding: 20px; text-align: center;">
          <h1 style="color: #FFD700; margin: 0;">Royal Watch</h1>
          <p style="color: #ffffff; margin: 5px 0;">Be the master of your time</p>
        </div>
        
        <div style="padding: 30px; background-color: #f9f9f9;">
          <h2 style="color: #333333;">Đặt lại mật khẩu</h2>
          <p style="color: #666666; line-height: 1.6;">
            Chào bạn,<br><br>
            Bạn đã yêu cầu đặt lại mật khẩu cho tài khoản Royal Watch của mình.
            Vui lòng sử dụng mã xác thực bên dưới:
          </p>
          
          <div style="background-color: #ffffff; padding: 20px; text-align: center; margin: 20px 0; border-radius: 5px;">
            <h1 style="color: #4CAF50; letter-spacing: 5px; margin: 0; font-size: 36px;">
              ${resetCode}
            </h1>
          </div>
          
          <p style="color: #666666; line-height: 1.6;">
            Mã này sẽ hết hạn sau <strong>10 phút</strong>.<br>
            Nếu bạn không yêu cầu đặt lại mật khẩu, vui lòng bỏ qua email này.
          </p>
        </div>
        
        <div style="background-color: #333333; padding: 15px; text-align: center;">
          <p style="color: #ffffff; margin: 0; font-size: 12px;">
            © 2025 Royal Watch. Vì thời gian là di sản của những người biết trân trọng.
          </p>
        </div>
      </div>
    `,
  };

  try {
    await transporter.sendMail(mailOptions);
    return { success: true, message: "Email đã được gửi" };
  } catch (error) {
    console.error("Lỗi gửi email:", error);
    return { success: false, message: "Không thể gửi email" };
  }
};