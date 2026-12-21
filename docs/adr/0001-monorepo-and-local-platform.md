# ADR-0001: Monorepo + nền tảng Kubernetes local (k3d) + GitOps

- Trạng thái: Đề xuất (chờ PO duyệt)
- Ngày: 2026-12-21

## Bối cảnh
20 dự án, 1 người vận hành, ngân sách 0 đồng, máy WSL 16GB RAM.

## Quyết định
1. **Monorepo** trên GitHub (public): 1 nơi chứa code, docs, CI; workflow dùng `paths:` filter để chỉ build dự án thay đổi.
2. **k3d** làm cluster Kubernetes local; mỗi dự án 1 namespace.
3. **ArgoCD** (GitOps) đọc thư mục `projects/*/deploy` để triển khai.
4. **GHCR** làm container registry.
5. Cloud thật là tuỳ chọn (Oracle Cloud Always Free), không phải điều kiện hoàn thành.

## Phương án đã loại
- *Polyrepo (20 repo)*: chi phí quản lý cao cho 1 người, khó dùng chung CI template.
- *Docker Compose thuần*: đơn giản nhưng không học được K8s/GitOps — mục tiêu chính của bạn là DevOps.
- *Cloud free tier (GKE/EKS)*: hết hạn hoặc tính phí, rủi ro bị trừ tiền.

## Hệ quả
- (+) Một golden path duy nhất, học 1 lần áp dụng 20 lần.
- (−) Phải quản lý RAM chặt; không chạy 20 dự án cùng lúc.
- (−) ArgoCD local không nhận webhook từ GitHub → dùng polling (3 phút) hoặc sync tay.
