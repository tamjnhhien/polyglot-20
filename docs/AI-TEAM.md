# Đội AI — ai làm gì

Bạn là **Product Owner + người ra quyết định cuối**. Claude Code là **tổng chỉ huy kỹ thuật**.
Mỗi công cụ khác được giao đúng việc nó mạnh nhất, để tránh 5 AI cùng sửa 1 file.

| Công cụ | Vai trò trong đội | Giao việc gì | Không giao việc gì |
|---------|------------------|--------------|--------------------|
| **Claude Code** | Tech Lead / Architect / DevOps lead | Lập kế hoạch, ADR, scaffold dự án, code lõi, Dockerfile, CI/CD, Helm, review cuối, cập nhật ROADMAP | — |
| **Copilot CLI** (`copilot`) | DevOps trợ lý về GitHub | Lệnh shell/`gh`, debug GitHub Actions fail, tạo issue/PR, cấu hình repo, Dependabot | Thiết kế kiến trúc |
| **Gemini CLI** (`gemini`) | Reviewer thứ 2 / Tester | Review toàn repo (context lớn), sinh test case, tìm edge case, so sánh 2 cách làm, viết docs dài | Commit trực tiếp lên nhánh chính |
| **Antigravity** | Frontend dev / Designer | UI có preview trình duyệt: React (06), Laravel Blade (10), Blazor (05), Flutter web (18), Shiny (07) | Backend, hạ tầng |
| **NotebookLM** | Giảng viên / Knowledge base | Nạp README, ROADMAP, ADR, learning-notes → hỏi đáp, Audio Overview, quiz ôn tập | Sinh code |

## Quy tắc phối hợp (tránh xung đột)

1. **1 nhánh git cho 1 công cụ cho 1 việc**: `feat/13-shiptrack-api` (Claude), `ui/06-board` (Antigravity), `test/01-edge-cases` (Gemini).
2. Mọi thay đổi vào `main` qua **Pull Request** + CI xanh. Claude Code review PR của các AI khác.
3. Hợp đồng giao tiếp giữa FE/BE là **file `api/openapi.yaml`** — Claude viết, Antigravity tiêu thụ.
4. Sau mỗi dự án, Claude tổng hợp `learning-notes.md` → bạn upload lên NotebookLM.

## Prompt mẫu để bạn dùng

**Gemini CLI — review:**
```
gemini -p "Đọc projects/13-go-shiptrack. Đóng vai senior reviewer + tester. Liệt kê: (1) bug tiềm ẩn, (2) edge case chưa có test, (3) rủi ro bảo mật. Trả về dạng checklist, không sửa file."
```

**Copilot CLI — debug CI:**
```
copilot -p "Workflow CI của project 13 vừa fail trên GitHub. Dùng gh run view --log-failed để đọc log và giải thích nguyên nhân."
```

**Antigravity — UI:**
```
Đọc projects/06-js-teamboard/api/openapi.yaml và docs/brief.md. Xây giao diện React cho Kanban board theo các endpoint này, chạy dev server và kiểm tra trên trình duyệt. Chỉ sửa thư mục web/.
```

**NotebookLM:** tạo 1 notebook "Polyglot 20", nguồn = README.md, docs/ROADMAP.md, docs/adr/*, và learning-notes của từng dự án. Hỏi: *"Giải thích luồng GitOps của dự án như cho người mới"*, *"Tạo 10 câu quiz về Wave 1"*.
