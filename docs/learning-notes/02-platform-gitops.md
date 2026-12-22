# Ghi chú học tập — 02 platform: GitOps với ArgoCD

Nguồn tham khảo (chỉ đọc, không copy): `argoproj/argocd-example-apps` (không có LICENSE).

## 1. App-of-apps là gì, vì sao dùng

- ArgoCD có đối tượng `Application` = "đồng bộ thư mục Git X vào namespace Y".
- **App-of-apps**: 1 Application "gốc" (root) trỏ tới thư mục chứa **các Application khác**.
  Root sync ⇒ ArgoCD tự tạo/xoá các app con.
- Repo tham khảo: `apps/` là một Helm chart. `values.yaml` liệt kê app (`name`, `path`, `tool`),
  `templates/applications.yaml` dùng `range` sinh mỗi app một `Application`, với
  `syncPolicy.automated` (prune + selfHeal) và `CreateNamespace=true`.
- Vì sao ta dùng:
  - Bootstrap **1 lệnh** (apply root) là dựng lại cả nền tảng + các dự án.
  - Thêm dự án = thêm 1 dòng/1 file, không bấm tay trong UI.
  - Mọi thứ trong Git ⇒ review được, rollback bằng `git revert`.
  - Khớp ADR-0001: mỗi dự án 1 namespace `pNN`.
- Lưu ý: root có `prune` nên xoá file = xoá app.
- Thay thế: **ApplicationSet** (`applicationset/` trong repo mẫu) sinh app từ generator
  `git directories` — hợp với `projects/*/deploy` về sau.

## 2. Helm vs Kustomize vs manifest thuần

| Tiêu chí | Manifest thuần | Kustomize | Helm |
|----------|----------------|-----------|------|
| Cách làm | YAML tĩnh | base + overlay/patch | Template Go + `values.yaml` |
| Độ phức tạp | Thấp nhất | Thấp–vừa | Vừa–cao |
| Theo môi trường | Sao chép file | Overlay | `values-*.yaml` |
| Chart bên thứ ba | Không | Hạn chế | Tốt nhất |
| Ghim phiên bản | Theo commit | Theo commit | `version` chart |
| Debug | Dễ | Dễ (`kustomize build`) | Khó hơn (`helm template`) |
| Mẫu trong repo | `guestbook/` | `kustomize-guestbook/` | `helm-guestbook/` |

ArgoCD tự nhận diện: có `Chart.yaml` ⇒ Helm; `kustomization.yaml` ⇒ Kustomize; còn lại ⇒ YAML thuần.

**Đề xuất cho ta**
- Hạ tầng bên thứ ba (ArgoCD, kube-prometheus-stack, Loki): **Helm**, ghim version chart.
- Phần tự viết nhỏ (namespace, quota, root app): **manifest thuần** hoặc Kustomize.
- Dự án: Helm/Kustomize trong `projects/*/deploy`.

## 3. Cấu trúc `platform/` đề xuất

```
platform/
├── k3d/
│   └── cluster-lite.yaml            # 1 server, ít agent, tắt thành phần thừa
├── bootstrap/
│   ├── argocd-values.yaml           # values lite cho chart argo-cd (ghim version)
│   └── root-app.yaml                # Application gốc, apply tay 1 lần
├── apps/                            # thư mục root-app trỏ tới
│   ├── platform/                    # Application: argocd, monitoring, loki
│   └── projects/                    # Application/ApplicationSet cho p01..p20
├── values/
│   ├── kube-prometheus-stack.yaml   # giới hạn RAM, retention ngắn
│   └── loki.yaml
├── namespaces/                      # Namespace + ResourceQuota/LimitRange cho pNN
└── README.md                        # thứ tự: make cluster → bootstrap → sync
```

Nguyên tắc:
- Ghim version mọi chart/image, không dùng `latest`.
- Không để secret trong Git; lấy mật khẩu admin bằng `kubectl`.
- Cấu hình lite: đặt `resources.limits`, retention ngắn, bật monitoring/Loki khi cần (RAM trống ~4GB).
- ArgoCD local không nhận webhook ⇒ polling hoặc sync tay (ADR-0001).
