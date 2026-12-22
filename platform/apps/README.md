# platform/apps — app-of-apps

Thư mục này được Application `platform-root` (`platform/argocd/root-app.yaml`) theo dõi.
**Mỗi file YAML ở đây là 1 `Application` con** (kind: `argoproj.io/v1alpha1`, namespace `argocd`).
ArgoCD sync root ⇒ tự tạo/cập nhật/xoá các app con tương ứng (auto-sync + prune + selfHeal).

Quy ước:
- 1 file = 1 Application, đặt tên theo thành phần (vd. `monitoring.yaml`, `loki.yaml`).
- Ghim `targetRevision` (version chart hoặc commit); không dùng `latest`.
- Không đặt secret ở đây.
- Xoá file = xoá app (prune), nên review kỹ trước khi merge.

Hiện có:
- `monitoring.yaml` — kube-prometheus-stack (Prometheus, Grafana, node-exporter), ns `monitoring`.
- `logging.yaml` — Loki single binary, ns `logging`.
- `logging-alloy.yaml` — Grafana Alloy (collector log) đẩy vào Loki. Tách file riêng vì mỗi Application chỉ cài 1 chart.
