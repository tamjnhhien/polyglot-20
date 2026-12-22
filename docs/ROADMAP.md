# ROADMAP — Polyglot 20

## 1. Nguyên tắc

1. **Golden path trước, nhân bản sau**: xây nền tảng + 1 dự án mẫu thật chuẩn, rồi 19 dự án còn lại đi theo cùng khuôn.
2. **Mọi dự án phải qua cùng vòng đời** (xem §3) — đây chính là thứ bạn học được, không chỉ code.
3. **0 đồng**: chỉ dùng open source + gói free (GitHub public repo, GHCR, k3d local). Cloud thật là tuỳ chọn ở Wave 5.
4. **Chạy từng dự án một** trên máy local — RAM là tài nguyên khan hiếm nhất (xem §6).
5. **Đứng trên vai người khổng lồ, nhưng tự viết phần lõi**: khung & hạ tầng được phép tham khảo/tái sử dụng
   từ template chính thức và repo open source (license cho phép); **logic nghiệp vụ lõi tự viết** — xem
   [ADR-0002](adr/0002-reuse-public-open-source.md).

## 2. Lộ trình theo Wave (không đi theo thứ tự TIOBE)

| Wave | Nội dung | Dự án | Mục tiêu học |
|------|----------|-------|--------------|
| 0 | Nền tảng | `00-platform` | Git/monorepo, k3d, ArgoCD, GHCR, Grafana, CI template |
| 1 | Golden path | 13 Go `shiptrack`, 01 Python `fraudguard` | Microservice chuẩn: API contract, test, Docker, Helm, GitOps, metrics |
| 2 | Web & enterprise | 06 JS, 10 PHP, 03 Java, 05 C# | Full-stack, DB migration, auth, E2E test (Playwright) |
| 3 | Data & khoa học | 08 SQL, 07 R, 14 MATLAB/Octave, 17 Fortran | Data pipeline, batch job (K8s CronJob), báo cáo |
| 4 | Hệ thống & hiệu năng | 09 Rust, 04 C++, 02 C, 19 Assembly | Benchmark, profiling, multi-stage build distroless, fuzzing |
| 5 | Đặc thù & mobile/desktop | 15 Perl, 11 VB, 20 Pascal, 18 Dart, 16 Swift, 12 Scratch | CI cho desktop/mobile/static, release artifacts, GitHub Pages; (tuỳ chọn) deploy lên Oracle Cloud Always Free |

## 3. Vòng đời chuẩn cho MỖI dự án (Definition of Done)

| Bước | Vai trò | Đầu ra bắt buộc |
|------|---------|-----------------|
| 0. Reference scan | Architect + Gemini CLI | 1–3 repo tham khảo đã lọc license, ghi vào [`docs/REFERENCES.md`](REFERENCES.md) (quy trình: [ADR-0002](adr/0002-reuse-public-open-source.md)) |
| 1. Discover | Product/BA | `docs/brief.md`: persona, 3–5 user story, KPI demo |
| 2. Architect | Architect | `docs/adr/*.md`, sơ đồ C4 (Mermaid) |
| 3. Design | Designer | Wireframe/UI (nếu có UI), `api/openapi.yaml` hoặc `.proto` |
| 4. Build | FE/BE dev | Code + README chạy được bằng 1 lệnh (`make run`) |
| 5. Test | Tester | Unit ≥ 70% logic lõi, integration/E2E tối thiểu 1 luồng chính |
| 6. Package | DevOps | `Dockerfile` multi-stage, non-root, image < 200MB khi có thể |
| 7. CI | DevOps | Workflow: lint → test → build → Trivy scan → push GHCR |
| 8. CD | DevOps/SRE | Helm chart/Kustomize trong `deploy/`, ArgoCD Application |
| 9. Observe | SRE | `/healthz`, `/metrics` (hoặc log có cấu trúc), 1 dashboard Grafana, 1 alert |
| 10. Retro | Cả đội | `docs/learning-notes.md` → nạp vào NotebookLM |

Dự án không có server (Scratch, Assembly, Fortran, Pascal desktop…) thay bước 8–9 bằng:
**release artifact** (GitHub Releases/Pages) + **benchmark/report** trong CI.

## 4. Cấu trúc chuẩn của 1 dự án

```
projects/NN-lang-name/
├── README.md            # chạy thế nào, kiến trúc 1 hình
├── Makefile             # make run | test | lint | docker | deploy
├── docs/ (brief.md, adr/, learning-notes.md)
├── api/                 # openapi.yaml / *.proto (nếu có)
├── src/ , tests/
├── Dockerfile
└── deploy/              # helm chart hoặc kustomize
```

## 5. Công cụ DevOps miễn phí đã chọn

| Nhu cầu | Công cụ | Ghi chú |
|---------|---------|---------|
| Source + CI | GitHub public repo + Actions | Public repo = phút Actions không giới hạn, có runner macOS (cho Swift) |
| Registry | GHCR (ghcr.io) | Free cho public |
| K8s local | **k3d** (đã cài) | Nhẹ hơn kind, có sẵn LoadBalancer + registry |
| GitOps | ArgoCD | Pull-based, học đúng chuẩn ngành |
| IaC | Terraform (provider helm/kubernetes) + Helm | Quản lý cả platform bằng code |
| Observability | kube-prometheus-stack + Loki | Grafana dashboard chung |
| Bảo mật | Trivy, gitleaks, Dependabot | Chạy trong CI |
| Chất lượng | pre-commit, SonarCloud (free cho public) | |
| Cloud thật (tuỳ chọn) | Oracle Cloud Always Free (ARM 4 core/24GB) | Cần thẻ để xác minh, không trừ tiền |

## 6. Ràng buộc tài nguyên máy (đã kiểm tra 21/12/2026)

- WSL: 16GB RAM, 16 core. Lúc kiểm tra **chỉ còn ~3GB RAM trống**.
- Đang chạy ~10 container cũ (jenkins, neo4j, mysql, nhiều postgres, qdrant…) và 1 tiến trình
  `VieNeu-TTS` chiếm ~6GB.
- ⇒ Trước Wave 0 cần dọn: `docker stop $(docker ps -q)` cho các container không dùng, tắt TTS.
- Ngân sách đề xuất: k3d + ArgoCD + monitoring ≈ 3–4GB; mỗi dự án ≈ 0.5–2GB.

## 7. Theo dõi tiến độ

| # | Dự án | Wave | Trạng thái |
|---|-------|------|------------|
| 00 | platform | 0 | 🟨 (đang review) |
| 13 | go-shiptrack | 1 | ⬜ |
| 01 | python-fraudguard | 1 | ⬜ |
| 06 | js-teamboard | 2 | ⬜ |
| 10 | php-shoplite | 2 | ⬜ |
| 03 | java-corebank | 2 | ⬜ |
| 05 | csharp-hrflow | 2 | ⬜ |
| 08 | sql-shopwarehouse | 3 | ⬜ |
| 07 | r-trialstat | 3 | ⬜ |
| 14 | matlab-cardiosignal | 3 | ⬜ |
| 17 | fortran-climasim | 3 | ⬜ |
| 09 | rust-irongate | 4 | ⬜ |
| 04 | cpp-matchengine | 4 | ⬜ |
| 02 | c-edgesense | 4 | ⬜ |
| 19 | asm-fastsum | 4 | ⬜ |
| 15 | perl-logsleuth | 5 | ⬜ |
| 11 | vb-invoicegen | 5 | ⬜ |
| 20 | pascal-possme | 5 | ⬜ |
| 18 | dart-foodnow | 5 | ⬜ |
| 16 | swift-fitpulse | 5 | ⬜ |
| 12 | scratch-mathquest | 5 | ⬜ |
