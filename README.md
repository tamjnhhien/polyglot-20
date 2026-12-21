# Polyglot 20 — 20 ngôn ngữ, 20 bài toán kinh doanh, 1 nền tảng DevOps

Portfolio gồm 20 sản phẩm demo, mỗi sản phẩm dùng **1 ngôn ngữ trong Top 20 TIOBE (12/2026)**
và giải **bài toán kinh doanh mà ngôn ngữ đó mạnh nhất**. Tất cả chạy trên **một nền tảng
DevOps chung, miễn phí 100%** (WSL + Docker + k3d + GitHub Actions + ArgoCD + Prometheus/Grafana).

> Tài liệu điều hành: [docs/ROADMAP.md](docs/ROADMAP.md) · Vai trò đội AI: [docs/AI-TEAM.md](docs/AI-TEAM.md) ·
> Quyết định kiến trúc: [docs/adr/](docs/adr/)

## Bản đồ 20 dự án

| # | Ngôn ngữ | Dự án | Lĩnh vực kinh doanh | Vì sao ngôn ngữ này | Stack chính |
|---|----------|-------|---------------------|---------------------|-------------|
| 01 | Python | `fraudguard` | Fintech — phát hiện gian lận giao dịch | Hệ sinh thái AI/ML số 1 | FastAPI, scikit-learn/XGBoost, MLflow |
| 02 | C | `edgesense` | IoT — agent thu thập cảm biến tại biên | Gần phần cứng, footprint cực nhỏ | C11, libmosquitto (MQTT), CMake |
| 03 | Java | `corebank` | Ngân hàng — sổ cái & chuyển tiền | Chuẩn enterprise, transaction, JVM ổn định | Spring Boot 3, PostgreSQL, Kafka |
| 04 | C++ | `matchengine` | Chứng khoán — engine khớp lệnh độ trễ thấp | Hiệu năng & kiểm soát bộ nhớ | C++20, CMake, GoogleTest, Google Benchmark |
| 05 | C# | `hrflow` | Doanh nghiệp — quản lý nhân sự & nghỉ phép | Hệ sinh thái Microsoft/enterprise | ASP.NET Core 8, EF Core, Blazor |
| 06 | JavaScript | `teamboard` | SaaS cộng tác — Kanban realtime | Web full-stack, realtime | Node.js, Express, Socket.IO, React |
| 07 | R | `trialstat` | Y sinh — phân tích thử nghiệm lâm sàng | Thống kê sinh học, chuẩn ngành dược | R, Shiny, tidyverse, survival |
| 08 | SQL | `shopwarehouse` | Bán lẻ — data warehouse & BI | Ngôn ngữ của dữ liệu | PostgreSQL, dbt-core, Metabase |
| 09 | Rust | `irongate` | Hạ tầng — API gateway + rate limiter | An toàn bộ nhớ + hiệu năng C | Rust, Tokio, Axum, Redis |
| 10 | PHP | `shoplite` | Thương mại điện tử — cửa hàng online | Web/CMS/e-commerce phổ biến nhất | Laravel 11, MySQL, Blade |
| 11 | Visual Basic | `invoicegen` | Văn phòng — tự động hoá hoá đơn/báo cáo Excel | Office automation truyền thống | VB.NET (.NET 8), ClosedXML |
| 12 | Scratch | `mathquest` | Giáo dục — game học toán cho trẻ em | Ngôn ngữ dạy lập trình cho trẻ | Scratch 3, TurboWarp Packager, GitHub Pages |
| 13 | Go | `shiptrack` | Logistics — theo dõi vận đơn (cloud-native) | Microservice, K8s-native | Go, gRPC + REST, NATS |
| 14 | MATLAB | `cardiosignal` | Y tế — xử lý tín hiệu ECG | Xử lý tín hiệu/kỹ thuật | **GNU Octave** (tương thích MATLAB, miễn phí) |
| 15 | Perl | `logsleuth` | Vận hành — phân tích log & phát hiện bất thường | Vua xử lý text/regex | Perl 5, Mojolicious |
| 16 | Swift | `fitpulse` | Sức khoẻ — backend ứng dụng fitness | Hệ sinh thái Apple | Swift + Vapor (Linux); iOS build qua runner macOS |
| 17 | Fortran | `climasim` | Khoa học — mô phỏng khuếch tán nhiệt/khí hậu | Tính toán số HPC | Fortran 2008, OpenMP, fpm |
| 18 | Dart | `foodnow` | Đặt đồ ăn — app đa nền tảng | Flutter: 1 codebase mobile/web | Flutter, Dart Frog/Firebase emulator |
| 19 | Assembly | `fastsum` | Bảo mật/hệ thống — checksum CRC32/SIMD tối ưu | Tối ưu tầng thấp nhất | NASM x86-64, gọi từ C, QEMU |
| 20 | Delphi/Object Pascal | `possme` | Bán lẻ SMB — POS & tồn kho desktop | RAD desktop cho doanh nghiệp nhỏ | Free Pascal + Lazarus, SQLite |

## Nền tảng chung (project `00-platform`)

```
 Dev (WSL) ──git push──▶ GitHub (monorepo, public)
                          │  GitHub Actions: lint → test → build → scan(Trivy) → push GHCR
                          ▼
                 GitOps repo/thư mục deploy/  ◀── cập nhật image tag
                          │
                 ArgoCD (trong k3d trên WSL) ──sync──▶ namespaces p01..p20
                          │
            Prometheus + Grafana + Loki  (observability chung)
```

## Cấu trúc thư mục

```
.
├── docs/                 # roadmap, ADR, hướng dẫn, ghi chú học tập
├── platform/             # k3d, ArgoCD, observability, templates CI dùng chung
├── projects/
│   ├── 01-python-fraudguard/
│   ├── ...
│   └── 20-pascal-possme/
└── .github/workflows/    # CI theo path filter cho từng project
```
