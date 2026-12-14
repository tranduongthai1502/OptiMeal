# OptiMeal

Ứng dụng chia sẻ thực phẩm dư thừa — kết nối người cho và người nhận theo mô hình tự đến lấy (self-pickup).

---

## Chỉ đường trên Food Map (OSRM)

Nút "Xem đường đi" gọi [OSRM demo server](https://github.com/Project-OSRM/osrm-backend/wiki/Demo-server) trực tiếp từ app để vẽ tuyến lái xe, quãng đường và thời gian dự kiến. Không cần API key hoặc backend. App chỉ gửi yêu cầu khi người dùng bấm nút.

Chạy hoặc build ứng dụng:
```bash
flutter run
flutter build apk
```

OSRM demo phù hợp thử nghiệm với lượng truy cập nhỏ; dịch vụ có thể giới hạn hoặc tạm ngừng. Nút "App bản đồ" vẫn mở Google Maps bên ngoài nếu cần.

---

## Backend gợi ý công thức AI

Gemini được gọi từ backend trong thư mục `backend/`; API key chỉ nằm ở backend,
không được gửi xuống app Flutter.

1. Tạo API key tại [Google AI Studio](https://aistudio.google.com/app/apikey).
2. Sao chép `backend/.env.example` thành `backend/.env`, tạo Firebase service account
   và lưu thành `backend/service-account.json` theo hướng dẫn trong
    [backend/README.md](backend/README.md). Điền Gemini API key vào `backend/.env`.
3. Mở terminal tại `backend/`, cài dependencies và chạy backend:

```bash
npm install
npm start
```

4. Tạo file `.env` ở thư mục gốc từ `.env.example`, đặt
   `RECIPE_API_BASE_URL=http://localhost:3000`, rồi chạy Flutter.

Backend yêu cầu Firebase đăng nhập, giới hạn 5 yêu cầu/phút trên mỗi người dùng
và giữ API key Gemini ở phía máy chủ. Khi Gemini hết quota, app tạm dừng gọi AI
trong phiên hiện tại. Khi triển khai cho người khác dùng, cần deploy backend và
đổi `RECIPE_API_BASE_URL` sang URL HTTPS của backend.

---

## Firestore — Cấu hình thủ công cần làm

Lịch sử công thức AI được lưu cục bộ trên thiết bị và tự xóa sau 24 giờ, không
cần thay đổi hay deploy Firestore rules cho phần này.

### Composite Index

Collection `food_listings`:

| Field | Hướng |
|---|---|
| `status` | Ascending |
| `expiresAt` | Ascending |

**Tạo tại:** Firebase Console → Firestore Database → Indexes → Add Composite Index

### Security Rules gợi ý
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /food_listings/{listingId} {
      // Ai cũng đọc được listing available
      allow read: if true;
      // Chỉ người đăng nhập mới tạo được
      allow create: if request.auth != null;
      // Chỉ owner mới sửa/xoá
      allow update: if request.auth != null &&
        (request.auth.uid == resource.data.ownerId ||
         // Hoặc người nhận đơn (claim transaction)
         request.resource.data.status == 'reserved');
      allow delete: if request.auth.uid == resource.data.ownerId;
    }
  }
}
```

---

## Tính năng bản đồ đã triển khai

- ✅ Bản đồ OSM với attribution đúng chuẩn ToS
- ✅ Xin quyền GPS, fallback Đà Nẵng nếu từ chối
- ✅ Stream realtime marker món ăn (Firestore snapshots + Haversine)
- ✅ CircleLayer bán kính tìm kiếm
- ✅ Bottom sheet chi tiết + nhận đơn (Firestore transaction)
- ✅ Chỉ đường OSRM + PolylineLayer + fitCamera
- ✅ Mở app bản đồ ngoài (Google Maps link, không cần API key)
- ✅ Map picker khi tạo đơn

---

## Cấu trúc thư mục bản đồ

```
lib/features/map_search/
├── data/
│   └── services/
│       └── osrm_routing_service.dart  # OSRM demo API client
├── domain/
│   └── entities/
│       ├── route_result.dart           # Data class kết quả tuyến đường
│       └── search_filter.dart          # Bộ lọc tìm kiếm
├── presentation/
│   ├── providers/
│   │   ├── location_provider.dart      # GPS stream provider
│   │   ├── map_search_provider.dart    # Stream listings realtime
│   │   └── routing_provider.dart      # OSRM FutureProvider.family
│   ├── screens/
│   │   ├── home_map_search_screen.dart # Màn hình bản đồ chính
│   │   └── location_picker_screen.dart # Chọn vị trí khi tạo đơn
│   └── widgets/
│       ├── listing_bottom_sheet.dart   # Bottom sheet chi tiết đơn
│       ├── map_controls.dart           # Search bar, category pills
│       └── map_pin_widgets.dart        # Marker, beacon, cluster pin
```
