# REFERENCES — Nguồn tham khảo & tái sử dụng

Quy tắc: xem [ADR-0002](adr/0002-reuse-public-open-source.md).
Mức: **T** = template chính thức · **R** = tham khảo (đọc rồi tự viết) · **C** = copy có ghi nguồn.

## Dùng chung (nền tảng & DevOps)

| Repo | License | Mức | Dùng cho | Đã lấy gì / thay đổi gì |
|------|---------|-----|----------|-------------------------|
| [open-telemetry/opentelemetry-demo](https://github.com/open-telemetry/opentelemetry-demo) | Apache-2.0 | R | Mẫu microservice đa ngôn ngữ, Helm, observability | _(chưa dùng)_ |
| [GoogleCloudPlatform/microservices-demo](https://github.com/GoogleCloudPlatform/microservices-demo) | Apache-2.0 | R | Dockerfile, manifest K8s gọn | _(chưa dùng)_ |
| [argoproj/argocd-example-apps](https://github.com/argoproj/argocd-example-apps) | Apache-2.0 | R | Cấu trúc GitOps cho `00-platform` | _(chưa dùng)_ |

## Theo dự án

| # | Dự án | Repo | License | Mức | Đã lấy gì / thay đổi gì |
|---|-------|------|---------|-----|-------------------------|
| 03 | java-corebank | [spring-projects/spring-petclinic](https://github.com/spring-projects/spring-petclinic) | Apache-2.0 | R | _(ứng viên)_ |
| 05 | csharp-hrflow | [dotnet/eShop](https://github.com/dotnet/eShop) | MIT | R | _(ứng viên)_ |
| 08 | sql-shopwarehouse | [dbt-labs/jaffle_shop](https://github.com/dbt-labs/jaffle_shop) | Apache-2.0 | R | _(ứng viên)_ |

> Cột license phải được xác nhận lại bằng `scripts/ref-scan.sh check` trước khi chuyển từ _ứng viên_ sang dùng thật.
