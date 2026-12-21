# ADR-0002: Tái sử dụng template chính thức & repo open source

- Trạng thái: Chấp nhận
- Ngày: 2026-12-21

## Bối cảnh
20 dự án học tập, 1 người, thời gian có hạn. Viết mọi thứ từ đầu tốn công và dễ sai chuẩn;
copy nguyên xi thì vừa rủi ro pháp lý/bảo mật vừa không học được gì. Repo của ta là **public**.

## Quyết định

### 3 mức tái sử dụng (ưu tiên từ trên xuống)
| Mức | Cách | Được dùng cho |
|-----|------|---------------|
| 1. Template chính thức | Generator của ngôn ngữ/framework (`go mod init`, Spring Initializr, `dotnet new`, `laravel new`, `cargo new`, `flutter create`, `fpm new`…) | Khung mọi dự án |
| 2. Tham khảo (đọc → tự viết lại) | Học kiến trúc, Dockerfile, Helm, CI, cách test | Hạ tầng, cấu trúc, pattern |
| 3. Sao chép có ghi nguồn | Copy đoạn code/file, giữ header license | Chỉ phần **không** phải trọng tâm học |

**Logic nghiệp vụ lõi** của mỗi dự án (vd. khớp lệnh, chấm điểm gian lận, sổ cái) **luôn tự viết** (có AI hỗ trợ).

### Ma trận license
| License của repo nguồn | Đọc/tham khảo | Copy code vào repo ta |
|------------------------|:-------------:|:---------------------:|
| MIT, Apache-2.0, BSD-2/3, ISC, Unlicense, CC0 | ✅ | ✅ giữ copyright + ghi `docs/REFERENCES.md` (Apache-2.0: giữ cả file NOTICE nếu có) |
| MPL-2.0 | ✅ | ⚠️ chỉ copy nguyên file, giữ nguyên license file đó |
| GPL / LGPL / AGPL | ✅ | ❌ không copy (sẽ ép cả dự án theo GPL) |
| Không có license / "All rights reserved" | ✅ chỉ đọc | ❌ tuyệt đối không copy |

### Tiêu chí chọn repo tham khảo
- License nằm trong nhóm ✅ ở trên.
- Có commit trong ~12 tháng gần đây, không bị archive.
- Có test và CI; ưu tiên repo của tổ chức chính thức (vendor, CNCF, foundation).
- Số sao chỉ là tín hiệu phụ, không phải tiêu chí chính.

### An toàn khi dùng code lạ (supply chain)
1. Clone vào `~/refs/<repo>` — **ngoài** thư mục dự án, không bao giờ clone vào `projects/`.
2. **Không chạy** script/`make`/`npm install`/`docker compose up` của repo lạ trước khi đọc chúng.
3. Đọc kỹ: `Makefile`, `package.json` (scripts `postinstall`), `setup.py`, `Dockerfile`, workflow CI, các file `.sh`.
4. Nếu cần chạy thử: chạy trong container tạm (`docker run --rm`), không mount thư mục home.
5. Phụ thuộc mang sang dự án ta phải được **ghim phiên bản** và qua Trivy/Dependabot trong CI.

### Ghi nguồn
Mọi tham khảo mức 2–3 phải có 1 dòng trong [`docs/REFERENCES.md`](../REFERENCES.md).
Code copy (mức 3) giữ nguyên header license gốc và có comment `// Adapted from <url> (<license>)`.

## Quy trình (Bước 0 của mỗi dự án)
1. **Tìm**: `scripts/ref-scan.sh search "<từ khoá>" <ngôn ngữ>` (hoặc nhờ Copilot CLI).
2. **Lọc**: `scripts/ref-scan.sh check owner/repo` → xem license, ngày commit cuối, archived.
3. **Clone an toàn**: `scripts/ref-scan.sh clone owner/repo` → vào `~/refs/`.
4. **Phân tích**: Gemini CLI đọc repo, tóm tắt kiến trúc + đề xuất phần nên học.
5. **Ghi lại** vào `docs/REFERENCES.md`; nạp ghi chú vào NotebookLM.

## Phương án đã loại
- *Tự viết 100%*: chậm, dễ lệch chuẩn ngành.
- *Fork nguyên dự án rồi sửa*: nhanh nhưng không hiểu kiến trúc, dễ dính license, khó tạo dấu ấn riêng.

## Hệ quả
- (+) Tiết kiệm thời gian ở phần khung/hạ tầng; học được pattern chuẩn từ dự án thật.
- (+) Portfolio public sạch về pháp lý.
- (−) Tốn thêm ~30 phút/dự án cho Bước 0.
