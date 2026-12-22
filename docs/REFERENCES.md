# REFERENCES — Nguồn tham khảo & tái sử dụng

Quy tắc: xem [ADR-0002](adr/0002-reuse-public-open-source.md).
Mức: **T** = template chính thức · **R** = tham khảo (đọc rồi tự viết) · **C** = copy có ghi nguồn.
Cột "Kiểm tra" = ngày chạy `scripts/ref-scan.sh check` (license lấy từ GitHub API `license.spdx_id`).

## Dùng chung (nền tảng & DevOps)

| Repo | License | Push cuối | Kiểm tra | Mức cho phép | Dùng cho | Đã lấy gì / thay đổi gì |
|------|---------|-----------|----------|--------------|----------|-------------------------|
| [open-telemetry/opentelemetry-demo](https://github.com/open-telemetry/opentelemetry-demo) | Apache-2.0 | 2026-12-17 | 2026-12-21 | R, C | Microservice đa ngôn ngữ, Helm, observability | _(chưa dùng)_ |
| [GoogleCloudPlatform/microservices-demo](https://github.com/GoogleCloudPlatform/microservices-demo) | Apache-2.0 | 2026-12-19 | 2026-12-21 | R, C | Dockerfile, manifest K8s gọn | _(chưa dùng)_ |
| [argoproj/argocd-example-apps](https://github.com/argoproj/argocd-example-apps) | **NONE** | 2026-05-19 | 2026-12-21 | **R (chỉ đọc)** | Cấu trúc GitOps cho `00-platform` | Đọc cấu trúc app-of-apps; không copy — không có LICENSE ⇒ học cấu trúc, tự viết manifest |

## Theo dự án

| # | Dự án | Repo | License | Push cuối | Mức cho phép | Đã lấy gì / thay đổi gì |
|---|-------|------|---------|-----------|--------------|-------------------------|
| 03 | java-corebank | [spring-projects/spring-petclinic](https://github.com/spring-projects/spring-petclinic) | Apache-2.0 | 2026-12-14 | R, C | _(ứng viên)_ |
| 05 | csharp-hrflow | [dotnet/eShop](https://github.com/dotnet/eShop) | MIT | 2026-12-21 | R, C | _(ứng viên)_ |
| 08 | sql-shopwarehouse | [dbt-labs/jaffle_shop_duckdb](https://github.com/dbt-labs/jaffle_shop_duckdb) | Apache-2.0 | 2026-10-09 | R, C | _(ứng viên)_ — ta dùng PostgreSQL thay DuckDB |
| 08 | sql-shopwarehouse | [dbt-labs/jaffle-shop](https://github.com/dbt-labs/jaffle-shop) | **NONE** | 2026-12-16 | **R (chỉ đọc)** | _(ứng viên)_ — bản mới nhất của dbt, chỉ học mô hình dữ liệu |

## Đã loại

| Repo | Lý do |
|------|-------|
| [dbt-labs/jaffle_shop](https://github.com/dbt-labs/jaffle_shop) | Archived, không push từ 2024-09 (license Apache-2.0) — thay bằng `jaffle_shop_duckdb` |
