# AI proxy cho bản demo

Yêu cầu Node.js 22. Không cần npm install. Khóa Gemini chỉ tồn tại ở server.
App gửi `{ "questionId": 1, "language": "vi" }` tới `POST /explain` để giải thích câu trong ngân hàng, hoặc `{ "question": "Flutter là gì?", "language": "vi" }` tới `POST /ask` để hỏi tự do.
Server tự tạo prompt; `/ask` nhận tối đa 500 ký tự và không yêu cầu mã truy cập. `/explain` vẫn yêu cầu `AI_ACCESS_CODE`. Ngôn ngữ hợp lệ: `vi`, `en`, `bilingual`; payload có prompt hay trường khác bị từ chối.

## Chạy thử không dùng hạn mức AI

Terminal thứ nhất:

```powershell
node server/stub-upstream.js
```

Terminal thứ hai:

```powershell
$env:AI_UPSTREAM = 'http://127.0.0.1:9999/explain'
$env:GEMINI_API_KEY = 'demo-not-a-real-key'
$env:AI_ACCESS_CODE = Read-Host 'Tạo mã truy cập demo riêng cho nhóm'
node server/server.js
```

`GET /health` trả `configured: true` khi có `GEMINI_API_KEY` và có thêm
`accessCodeRequired: true/false`. Câu hỏi mở cần khóa Gemini; `/explain` cần cả mã
truy cập. Đóng terminal để xóa biến của phiên.

## Chạy AI thật

Trên server, đặt `GEMINI_API_KEY` từ nhà cung cấp. `AI_ACCESS_CODE` chỉ cần nếu
muốn giữ endpoint `/explain` bảo vệ bằng mã; `/ask` cho phép hỏi tự do không mã
nhưng có giới hạn nghiêm ngặt theo IP và ngân sách. Bỏ `AI_UPSTREAM` để dùng model
mặc định. Không commit các giá trị bí mật và không đưa khóa Gemini vào app.

```powershell
# Chỉ URL được đưa vào app; app tự suy ra /ask từ /explain.
flutter run --dart-define=AI_API_URL=https://your-server.example/explain

# Gọi thử câu hỏi mở với mã truy cập nhóm
Invoke-RestMethod -Method Post -Uri https://your-server.example/ask `
  -Headers @{ Authorization = 'Bearer <AI_ACCESS_CODE>' } `
  -ContentType 'application/json' `
  -Body '{"question":"Flutter là gì?","language":"vi"}'
```

Mở lời giải AI → **Mã truy cập AI** → nhập mã nhóm đã tạo. Mã chỉ giữ trong RAM,
không lưu SharedPreferences. Khi mở lại tiến trình app, nhập lại mã. Mã này cấp
quyền dùng proxy, không phải khóa của Gemini. Mất/hết mã, hết hạn mức hoặc mất
mạng đều chuyển sang lời giải JSON. Nếu lộ mã truy cập, đổi mã trên server và
khởi động lại server.

Để thử bằng điện thoại Android qua cáp USB:

```powershell
adb reverse tcp:8787 tcp:8787
flutter run --dart-define=AI_API_URL=http://127.0.0.1:8787/explain
```

HTTP chỉ dành cho debug cục bộ. APK release dùng HTTPS. Cần triển khai app và
server cùng phiên bản vì giao thức prompt cũ đã bị loại bỏ.

## Giới hạn bảo vệ

- `/explain` không có mã hoặc mã sai: 401; câu không hợp lệ: 400; body trên 4 KB: 413; `/ask` giới hạn 500 ký tự.
- `/ask` công khai nhưng tối đa 3 request/phút/IP và 100 lần gọi nhà cung cấp/ngày UTC; lượt cache vẫn tính vào hạn mức phút.
- `/explain` tối đa 30 request/phút/IP và 1.000 lần gọi nhà cung cấp/ngày UTC. Cả hai route dùng chung giới hạn 2 yêu cầu AI đồng thời.
- Giới hạn đầu ra 600 token, timeout nhà cung cấp 55 giây; lỗi trả thông báo chung.
- Cache 30 phút theo mã câu hoặc nội dung câu hỏi và ngôn ngữ; không cache lỗi. Không tự retry gây tốn lượt.
- Test chỉ dùng fetch giả và khóa giả: `node --test server/server.test.js`.

Đây là cơ chế cho demo một tiến trình server. Mã dùng chung không xác định từng
người dùng. Hạn mức/cache nằm trong RAM, reset khi server khởi động lại và không
chia sẻ giữa nhiều instance. Khi mở cho nhiều người dùng, cần tài khoản/token
được xác thực, bộ đếm dùng chung và giới hạn ngân sách phía nhà cung cấp. Với
reverse proxy, các người dùng có thể cùng chịu giới hạn IP của proxy. Không xem
mã dùng chung là phương án xác thực người dùng cho sản phẩm công khai.

## Triển khai lên mạng (PaaS/VPS)

`Dockerfile` ở gốc repo đã gói server + ngân hàng câu hỏi; hướng dẫn Render,
Railway, Cloud Run, VPS và cách kiểm tra nằm trong
[`docs/deploy-ai.md`](../docs/deploy-ai.md). APK release phải trỏ tới URL HTTPS.
