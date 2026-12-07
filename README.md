# Hướng Dẫn Chạy Đồ Án: Badminton Court & Connection Community

Dự án này gồm hai phần chính:
1. **Backend (FastAPI)**: Chịu trách nhiệm về AI (Vertex AI/Gemini), xuất báo cáo thống kê Word (.docx) và quản lý hệ thống.
2. **Frontend (Flutter)**: Ứng dụng di động dành cho người chơi và quản trị viên, giao tiếp trực tiếp với Firebase (Auth & Firestore) và Backend API.

---

## 🛠️ Yêu cầu hệ thống (Prerequisites)

Trước khi bắt đầu, hãy đảm bảo máy tính của bạn đã được cài đặt:
- **Flutter SDK** (Khuyên dùng bản mới nhất)
- **Python 3.10+** (Môi trường ảo `.venv` đã có sẵn trong dự án)
- **Java & Android SDK** (Để build app Android)
- **Thiết bị chạy app**: Thiết bị Android thật hoặc máy ảo (Android Emulator) đã được bật.

---

## 1. Hướng dẫn chạy Backend (FastAPI)

### Bước 1.1: Kích hoạt môi trường ảo và cài đặt thư viện
Mở terminal tại thư mục gốc của dự án và chạy các lệnh sau để kích hoạt Virtual Environment `.venv` và cài đặt các thư viện Python:

```powershell
# Kích hoạt môi trường ảo (Windows Powershell)
.venv\Scripts\activate

# Cài đặt toàn bộ dependencies cần thiết
pip install fastapi uvicorn pydantic google-genai psutil firebase-admin python-docx python-dotenv
```

### Bước 1.2: Tạo tài khoản Admin (Chỉ cần chạy lần đầu)
Dự án có sẵn file `serviceAccountKey.json` để kết nối với Firebase. Chạy script sau để tự động tạo tài khoản Admin trong Firebase Auth và Firestore:

```powershell
python create_admin.py
```

Sau khi chạy xong, bạn sẽ có tài khoản Admin mặc định:
- **Email**: `admin@badminton.com`
- **Mật khẩu**: `Admin@123456`
- **Vai trò (Role)**: `admin`

*(Bạn cũng có thể dùng script `check_firestore.py` để kiểm tra các collection dữ liệu hiện tại).*

### Bước 1.3: Chạy Backend Server
Chạy lệnh sau để khởi chạy server FastAPI:

```powershell
python main.py
```

Server sẽ tự động tìm giải phóng cổng `8000` (nếu đang bị chiếm dụng) và lắng nghe tại địa chỉ:
`http://172.26.36.152:8000` (Địa chỉ IP cục bộ của máy bạn).

---

## 2. Hướng dẫn chạy Frontend (Flutter)

### Bước 2.1: Tải các gói thư viện Flutter
Mở một terminal mới tại thư mục gốc và chạy:

```powershell
flutter pub get
```

### Bước 2.2: Kiểm tra IP cấu hình kết nối Backend
Hiện tại, ứng dụng Flutter đã được cấu hình sẵn để kết nối tới IP `172.26.36.152` tại các file sau:
- [ai_service.dart](lib/presentation/features/ai/services/ai_service.dart) (dòng 7)
- [admin_provider.dart](lib/presentation/features/admin/providers/admin_provider.dart) (dòng 189 & 205)

> 💡 **Lưu ý quan trọng về IP**:
> - Nếu bạn chạy ứng dụng bằng **Android Emulator (Trình giả lập)** trên chính máy tính này, bạn có thể chuyển IP thành `http://10.0.2.2:8000` để trình giả lập kết nối trực tiếp đến máy chủ localhost.
> - Nếu bạn chạy trên **Thiết bị thật (Android/iOS)** kết nối chung mạng Wi-Fi, hãy giữ nguyên IP `http://172.26.36.152:8000` (IP Wi-Fi hiện tại của máy tính chạy server).

### Bước 2.3: Chạy ứng dụng
Đảm bảo thiết bị của bạn đang kết nối hoặc trình giả lập đang bật:

```powershell
# Xem danh sách thiết bị khả dụng
flutter devices

# Chạy app trên thiết bị mong muốn (ví dụ emulator-5554)
flutter run -d emulator-5554 --android-skip-build-dependency-validation
```

Đăng nhập bằng tài khoản người chơi (đăng ký mới trên giao diện app) hoặc tài khoản admin ở Bước 1.2 để trải nghiệm đầy đủ tính năng!