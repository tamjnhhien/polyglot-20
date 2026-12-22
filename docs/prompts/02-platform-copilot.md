# Bước 2 — `00-platform` · Bộ prompt cho Copilot CLI

> **Vai trò:** Bạn (PO) điều khiển → **Copilot CLI** thực thi → **Claude Code** review.
> Mỗi task = 1 commit trên nhánh `copilot/02-platform`. Xong task nào, gọi Claude review task đó rồi mới sang task tiếp.

## Cách dùng

```bash
cd ~/project_example/20_project
git switch -c copilot/02-platform
copilot                       # chế độ tương tác: bạn duyệt từng lệnh Copilot muốn chạy
```

Trong Copilot, dán **Prompt khởi động** (1 lần), sau đó dán lần lượt **Task 2.0 → 2.5**.
Sau mỗi task, quay lại Claude Code và gõ: `review task 2.x`.

> Không dùng `--allow-all-tools`: duyệt từng lệnh chính là cách bạn học Copilot đang làm gì.

---

## Prompt khởi động (dán 1 lần đầu phiên)

```text
Bạn là DevOps engineer trong dự án "Polyglot 20". Trước khi làm gì, hãy đọc:
README.md, docs/ROADMAP.md, docs/AI-TEAM.md, docs/adr/0001-monorepo-and-local-platform.md,
docs/adr/0002-reuse-public-open-source.md.

Bối cảnh máy: WSL2, Docker đã cài, có sẵn k3d, kubectl, helm. RAM trống chỉ ~4GB nên mọi thứ
phải chạy ở cấu hình NHẸ (lite). Mạng đi qua proxy công ty (biến HTTPS_PROXY/NO_PROXY đã có trong shell)
và đôi khi chập chờn.

Quy tắc bắt buộc cho MỌI task:
1. Chỉ làm trên nhánh hiện tại copilot/02-platform. Không push, không tạo PR, không sửa main.
2. Chỉ tạo/sửa file trong platform/, Makefile, .github/workflows/, .pre-commit-config.yaml,
   docs/learning-notes/ — trừ khi task nói khác.
3. Ghim phiên bản cụ thể cho mọi Helm chart và image (không dùng "latest"). Lấy phiên bản stable
   mới nhất bằng `helm search repo <chart> --versions | head` và ghi rõ trong file.
4. Không chứa secret/mật khẩu trong file commit. Mật khẩu admin lấy bằng lệnh kubectl khi cần.
5. Mỗi task kết thúc bằng 1 commit Conventional Commits (vd. "feat(platform): ...").
6. Cuối mỗi task, in BÁO CÁO theo đúng mẫu:
   ## Báo cáo Task 2.x
   - File đã tạo/sửa: ...
   - Lệnh đã chạy + kết quả (thành công/thất bại): ...
   - Quyết định quan trọng và lý do: ...
   - Việc còn dang dở / rủi ro: ...
7. Nếu một lệnh thất bại 2 lần, DỪNG lại và báo cáo, không tự đoán sửa lung tung.
Xác nhận bạn đã hiểu, tóm tắt kiến trúc mục tiêu trong 5 dòng, rồi chờ task đầu tiên.
```

---

## Task 2.0 — Học từ repo tham khảo (chỉ đọc)

```text
Task 2.0: Reference scan cho GitOps.
1. Chạy: ./scripts/ref-scan.sh clone argoproj/argocd-example-apps
   (repo này KHÔNG có license ⇒ chỉ được ĐỌC, tuyệt đối không copy file nào vào repo ta).
2. Đọc cấu trúc repo đó, đặc biệt các ví dụ app-of-apps, helm, kustomize.
3. Viết docs/learning-notes/02-platform-gitops.md (tiếng Việt, ≤ 80 dòng):
   - App-of-apps là gì, vì sao dùng.
   - So sánh Helm vs Kustomize vs manifest thuần trong ArgoCD.
   - Đề xuất cấu trúc thư mục platform/ cho dự án ta (dạng cây).
4. Cập nhật dòng argocd-example-apps trong docs/REFERENCES.md, cột "Đã lấy gì": "Đọc cấu trúc app-of-apps; không copy".
Commit: "docs(platform): gitops reference notes".
Không chạy bất kỳ script nào bên trong repo đã clone.
```

**Claude sẽ kiểm tra:** không có file nào copy từ repo tham khảo; cấu trúc đề xuất hợp lý.

---

## Task 2.1 — Cluster k3d

```text
Task 2.1: Tạo cluster k3d cấu hình nhẹ.
Tạo:
- platform/k3d/cluster.yaml (k3d config file, apiVersion k3d.io/v1alpha5):
  * tên cluster: polyglot
  * 1 server, 1 agent
  * map cổng loadbalancer 8080->80 và 8443->443 (truy cập qua *.localhost)
  * tạo registry local "registry.localhost" cổng 5001
  * giới hạn bộ nhớ mỗi node (server 2g, agent 2g)
  * truyền HTTP_PROXY, HTTPS_PROXY, NO_PROXY vào các node để containerd kéo image được qua proxy.
    NO_PROXY phải có: localhost,127.0.0.1,10.42.0.0/16,10.43.0.0/16,.svc,.cluster.local,registry.localhost
    Không hard-code giá trị proxy công ty vào file: đọc từ biến môi trường (nếu k3d config không
    hỗ trợ thì làm trong script).
- platform/scripts/cluster-up.sh và cluster-down.sh (bash, set -euo pipefail, idempotent:
  chạy lại khi cluster đã có thì không lỗi).
- Makefile ở gốc repo với target: platform-up, platform-down, platform-status (kubectl get nodes,pods -A).
Sau đó chạy `make platform-up` và `make platform-status`, dán kết quả vào báo cáo.
Commit: "feat(platform): k3d cluster config".
```

**Claude sẽ kiểm tra:** proxy không bị hard-code, script idempotent, cluster `Ready`, RAM dùng thực tế.

---

## Task 2.2 — ArgoCD (cài 1 lần bằng Helm, sau đó tự quản lý bằng GitOps)

```text
Task 2.2: Cài ArgoCD.
1. Thêm repo helm argo (https://argoproj.github.io/argo-helm), chọn phiên bản chart argo-cd stable, ghim lại.
2. Tạo platform/argocd/values-lite.yaml:
   - tắt dex, tắt notifications, tắt applicationSet nếu không cần, 1 replica mỗi thành phần
   - đặt resources requests/limits nhỏ cho từng thành phần
   - server chạy --insecure, Ingress (traefik có sẵn trong k3s) host argocd.localhost
   - repo polling 180s (vì GitHub không gửi webhook được vào máy local)
3. platform/scripts/argocd-install.sh: helm upgrade --install vào namespace argocd, chờ rollout xong,
   in hướng dẫn lấy mật khẩu admin (KHÔNG in mật khẩu ra file).
4. App-of-apps:
   - platform/argocd/root-app.yaml: Application "platform-root" trỏ tới repo GitHub của ta
     (lấy URL từ `git remote get-url origin`), path platform/apps, nhánh main, auto-sync + prune + selfHeal.
   - platform/apps/README.md giải thích: mỗi file trong thư mục này là 1 Application con.
5. Thêm target Makefile: argocd-install, argocd-password, argocd-ui (in URL http://argocd.localhost:8080).
Chạy cài đặt, chứng minh UI truy cập được bằng: curl -sI http://argocd.localhost:8080 | head -1
CHƯA apply root-app (vì nhánh này chưa merge vào main) — chỉ tạo file.
Commit: "feat(platform): argocd lite + app-of-apps".
```

**Claude sẽ kiểm tra:** chart đã ghim, không lộ mật khẩu, resources hợp lý, root-app đúng repo/nhánh.

---

## Task 2.3 — Observability (Prometheus + Grafana + Loki) qua ArgoCD

```text
Task 2.3: Observability bản lite, khai báo dưới dạng ArgoCD Application (GitOps, không helm install tay).
Tạo trong platform/apps/:
- monitoring.yaml: Application cài chart kube-prometheus-stack (prometheus-community), ghim version.
  values inline hoặc file platform/values/monitoring-lite.yaml:
  * tắt alertmanager (sẽ bật ở bước sau), tắt các rule/dashboards không cần cho k3s
    (kubeEtcd, kubeScheduler, kubeControllerManager, kubeProxy)
  * prometheus retention 2d, không dùng PVC (emptyDir) để tiết kiệm
  * resources requests/limits nhỏ
  * grafana Ingress host grafana.localhost; mật khẩu admin KHÔNG ghi vào file (để chart tự sinh secret)
  * namespace monitoring, syncOptions CreateNamespace=true, ServerSideApply=true (CRD lớn)
- logging.yaml: Application cài Loki chế độ single binary (chart grafana/loki), lưu filesystem,
  retention 48h, + 1 collector log (Grafana Alloy hoặc Promtail — chọn 1 và giải thích lý do),
  ghim version. Thêm Loki làm datasource cho Grafana.
Ước lượng tổng RAM (requests) của toàn bộ platform và ghi vào báo cáo; mục tiêu ≤ 2.5GB.
Chỉ chạy `helm template` để kiểm tra values render được — KHÔNG cài lên cluster
(ArgoCD sẽ cài sau khi merge vào main).
Commit: "feat(platform): monitoring & logging apps (lite)".
```

**Claude sẽ kiểm tra:** tổng RAM, CRD sync options, không có secret, `helm template` pass.

---

## Task 2.4 — CI cho phần platform

```text
Task 2.4: CI kiểm tra hạ tầng.
1. .github/workflows/platform-ci.yaml:
   - trigger: pull_request và push lên main, chỉ khi thay đổi platform/**, Makefile, scripts/**, chính workflow này
   - jobs: shellcheck (mọi *.sh), yamllint, kubeconform (-strict, bỏ qua CRD không có schema bằng
     -ignore-missing-schemas), helm template cho từng Application helm rồi pipe qua kubeconform,
     gitleaks quét secret
   - ghim action theo version tag cụ thể (vd. actions/checkout@v4), permissions: contents: read
   - concurrency để hủy run cũ cùng nhánh
2. .yamllint.yaml ở gốc (line-length 160, cho phép "---").
3. .pre-commit-config.yaml: shellcheck, yamllint, gitleaks, end-of-file-fixer, trailing-whitespace (ghim rev).
Chạy thử local những gì cài được (shellcheck, yamllint) và sửa lỗi phát sinh.
Commit: "ci(platform): lint, schema validation, secret scan".
```

**Claude sẽ kiểm tra:** path filter, permissions tối thiểu, action được ghim, job thật sự fail khi có lỗi.

---

## Task 2.5 — Tài liệu & bàn giao

```text
Task 2.5: Viết platform/README.md (tiếng Việt):
- Sơ đồ kiến trúc (Mermaid): Dev → GitHub → Actions → GHCR; ArgoCD (k3d) → namespaces; Prometheus/Grafana/Loki.
- Bảng URL: argocd.localhost:8080, grafana.localhost:8080, registry.localhost:5001
- Quickstart từ máy trắng: make platform-up → make argocd-install → (sau merge) kubectl apply -f platform/argocd/root-app.yaml
- Bảng RAM ước tính từng thành phần.
- Troubleshooting: proxy/không kéo được image, *.localhost không phân giải, thiếu RAM (OOMKilled).
Cập nhật docs/ROADMAP.md §7: dòng 00 platform → 🟨 (đang review).
Commit: "docs(platform): readme & runbook".
Sau đó in `git log --oneline main..HEAD` và `git diff --stat main..HEAD`.
```

---

## Sau khi Claude review xong cả 6 task

```bash
git push -u origin copilot/02-platform
gh pr create --fill --base main          # hoặc nhờ Copilot: "tạo PR cho nhánh này"
# CI xanh + Claude duyệt → merge → rồi:
kubectl apply -f platform/argocd/root-app.yaml
```
