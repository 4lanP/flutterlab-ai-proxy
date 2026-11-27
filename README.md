---
title: Flutter Lab AI Proxy
emoji: 🤖
colorFrom: green
colorTo: gray
sdk: docker
app_port: 7860
pinned: false
---

# AI proxy cho Flutter Lab — repo deploy riêng

Repo này chỉ chứa phần cần thiết để chạy **proxy giữ khoá Gemini** cho app
Flutter Lab. Không có mã Flutter, không có lịch sử của repo nhóm.

- `server/` — HTTP proxy: `GET /health`, `POST /explain`.
- `assets/flutter_quiz_300.json` — server tạo prompt từ ngân hàng câu hỏi này.
- `Dockerfile` — image Node 22-alpine, chạy non-root.

## Biến môi trường bắt buộc

| Biến | Ý nghĩa |
| --- | --- |
| `GEMINI_API_KEY` | Khoá Gemini thật. **Chỉ đặt trên nền tảng, không commit.** |
| `AI_ACCESS_CODE` | Mã demo dùng chung, app nhập trong panel AI |
| `PORT` | Nền tảng tự cấp; mặc định 7860 cho Hugging Face Spaces |

## Cách A — Render (miễn phí thật, $0)

1. Vào https://huggingface.co/new-space → **SDK: Docker** → **Blank** → chọn
   hardware **CPU basic · Free** → tạo.
2. Trong Space: **Files → Add file → Upload files**, kéo `Dockerfile`,
   `.dockerignore`, thư mục `server/` và thư mục `assets/` vào.
   (Hoặc `git clone` Space rồi copy các tệp này vào và push.)
3. **Settings → Variables and secrets → New secret**:
   - `GEMINI_API_KEY` = khoá của bạn
   - `AI_ACCESS_CODE` = mã demo tự đặt
   - `PORT` = `7860`
4. Space tự build; URL dạng `https://<user>-<space>.hf.space`.
5. Kiểm tra: mở `https://<user>-<space>.hf.space/health` → `{"ok":true,"configured":true}`.

Space free ngủ khi lâu không dùng; mở `/health` để đánh thức trước buổi demo.

## Cách B — Hugging Face Spaces (CHỈ khi có PRO $9/tháng)

1. Đẩy repo này lên GitHub của bạn (public hoặc private đều được).
2. Render → **New → Web Service** → chọn repo → **Runtime: Docker** →
   **Instance: Free** → **Health Check Path: `/health`**.
3. **Environment**: thêm `GEMINI_API_KEY`, `AI_ACCESS_CODE` (Render tự cấp `PORT`).
4. URL dạng `https://<tên>.onrender.com`.

Gói free ngủ sau 15 phút rảnh, request đánh thức mất ~1 phút — hãy gọi `/health`
trước khi demo.

## Nối app vào proxy

```powershell
flutter build apk --release --dart-define=AI_API_URL=https://<url-đã-deploy>/explain
```

Mã truy cập **không** đưa vào `--dart-define`; nhập trong panel AI của app.
APK release bắt buộc HTTPS.

## Kiểm tra nhanh bằng curl/PowerShell

```powershell
Invoke-RestMethod https://<url>/health

$body = '{"questionId":1,"language":"vi"}'
Invoke-WebRequest -Method Post -Uri https://<url>/explain `
  -Headers @{ Authorization = 'Bearer <AI_ACCESS_CODE>' } `
  -ContentType 'application/json' -Body $body -UseBasicParsing
```

## Bảo mật

- Không commit `GEMINI_API_KEY`; nếu lộ, đổi khoá ở Google AI Studio.
- `AI_ACCESS_CODE` là mã dùng chung cho demo, không phải xác thực người dùng;
  lộ thì đổi mã và restart dịch vụ.
- Proxy đã giới hạn 6 request/phút/IP, 2 yêu cầu đồng thời, 100 lần gọi nhà cung
  cấp/ngày UTC, cache 30 phút.

## Chạy thử tại máy

```powershell
docker build -t flutterlab-ai-proxy .
docker run --rm -p 7860:7860 `
  -e GEMINI_API_KEY="..." -e AI_ACCESS_CODE="..." flutterlab-ai-proxy
```

Hoặc không cần Docker: `node server/server.js` (cần `assets/` cùng cấp).
