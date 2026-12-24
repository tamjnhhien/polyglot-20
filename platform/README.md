# Platform (00) — nền tảng GitOps cục bộ, cấu hình lite

k3d (1 server + 1 agent) + ArgoCD + Prometheus/Grafana/Loki, tối ưu cho WSL2 ~4GB RAM trống.
Mọi thứ sau ArgoCD được khai báo trong Git (`platform/apps/`) — không `helm install` tay.

## Kiến trúc

```mermaid
flowchart LR
  Dev[Dev] -->|git push / PR| GH[GitHub]
  GH -->|trigger| GA[GitHub Actions]
  GA -->|build + push image| GHCR[(GHCR)]
  GH -.->|poll 180s| Argo
  subgraph k3d["k3d cluster 'polyglot'"]
    subgraph server["server-0 (control plane, taint)"]
      CP[k3s control plane]
    end
    subgraph agent["agent-0 (workload)"]
      Argo[ArgoCD<br/>ns argocd]
      Argo -->|app-of-apps| NSmon[ns monitoring<br/>Prometheus + Grafana]
      Argo --> NSlog[ns logging<br/>Loki + Alloy]
      Argo --> NSapp[ns dự án 01..20]
      NSlog -. log .-> NSmon
    end
  end
  GHCR -->|pull image| NSapp
```

Grafana có 2 datasource: Prometheus (metrics) và Loki (log, do Alloy thu từ mọi node).

## URL (qua Traefik của k3s, cổng host 8080/8443)

| Thành phần | URL | Đăng nhập |
|---|---|---|
| ArgoCD | http://argocd.localhost:8080 | `admin` / `make argocd-password` |
| Grafana | http://grafana.localhost:8080 | `admin` / `make grafana-password` |
| Registry local | `registry.localhost:5001` | không cần (push image dev) |

Chrome/Edge trên Windows tự phân giải `*.localhost`. Chỉ `curl` trong WSL mới cần:
`curl --noproxy '*' --resolve argocd.localhost:8080:127.0.0.1 -sI http://argocd.localhost:8080`

## Quickstart (máy trắng)

Yêu cầu: Docker, k3d, kubectl, helm.

```bash
make bootstrap        # = platform-up → argocd-install → grafana-secret (idempotent)
# sau khi nhánh đã merge vào main:
kubectl --context k3d-polyglot apply -f platform/argocd/root-app.yaml
```

Sau mỗi lần tạo lại cluster (`make platform-down`) chỉ cần `make bootstrap` rồi apply lại root-app.
Các target lẻ: `platform-up`, `platform-down`, `platform-status`, `argocd-install`, `grafana-secret`.

> ⚠️ **root-app có finalizer + prune**: xoá `platform-root` sẽ xoá mọi Application con
> **và toàn bộ tài nguyên của chúng** (Prometheus, Grafana, Loki…). Xoá 1 file trong `platform/apps/` cũng gỡ app đó.

## RAM ước tính (requests → limits)

| Thành phần | Requests | Limits |
|---|---|---|
| ArgoCD: controller | 256Mi | 512Mi |
| ArgoCD: repo-server | 128Mi | 256Mi |
| ArgoCD: server | 64Mi | 192Mi |
| ArgoCD: applicationSet | 48Mi | 128Mi |
| ArgoCD: redis | 32Mi | 64Mi |
| Prometheus | 300Mi | 800Mi |
| kube-prometheus-stack khác (Grafana, operator, kube-state-metrics, node-exporter, sidecar) | ~310Mi | ~650Mi |
| Loki (single binary) + sidecar | 288Mi | 576Mi |
| Alloy (DaemonSet, mỗi node) | 80Mi | 160Mi |
| **Tổng requests** | **≈ 1.5GiB** | |

Đây là số requests theo file values; mức dùng thực tế đo bằng `docker stats --no-stream | grep polyglot`.
Node giới hạn: server 2g, agent 4g. Chưa tính các dự án 01–20.

## Troubleshooting

**Không kéo được image / chart (proxy)**
- Node k3d nằm trên bridge, không tới được proxy Windows trực tiếp. `cluster-up.sh` tạo network `k3d-polyglot` với subnet cố định
  `K3D_SUBNET` (mặc định `172.30.0.0/24`, gateway `172.30.0.1`; báo lỗi nếu trùng network Docker khác) và chạy relay
  `polyglot-proxy-relay` (socat, host network, cổng 3128). Node dùng `http://172.30.0.1:3128` — dùng IP nên không phụ thuộc DNS
  `host.k3d.internal` (k3d chỉ chèn lúc tạo node, mất sau khi Docker/WSL khởi động lại). Kiểm tra: `docker ps | grep proxy-relay`
  và `docker network inspect k3d-polyglot`. Đổi `K3D_SUBNET` thì phải đổi cả `platform/argocd/values-proxy.yaml`.
- Sau khi nâng cấp từ bản cũ (network tự sinh): `make platform-down && make bootstrap` để tạo lại với subnet cố định.
- `kubectl logs/exec` lỗi 502 hoặc không đọc được log: đọc trực tiếp trong node, vd.
  `docker exec k3d-polyglot-agent-0 sh -c 'crictl logs --tail 30 $(crictl ps -a --name "^loki$" -q | head -1)'`.
- ArgoCD repo-server dùng `platform/argocd/values-proxy.yaml` (tự thêm khi shell có `HTTPS_PROXY`).
  Thử: `kubectl -n argocd exec deploy/argocd-repo-server -- git ls-remote https://github.com/tamjnhhien/polyglot-20.git HEAD`.
- `kubectl` bị lỗi qua proxy: thêm `0.0.0.0,.localhost` vào `NO_PROXY` (Makefile đã làm). Go không hiểu dạng `172.*`.

**`*.localhost` không phân giải**
- Trình duyệt Windows thì OK. Trong WSL dùng `curl --resolve …` như trên hoặc thêm
  `127.0.0.1 argocd.localhost grafana.localhost` vào `/etc/hosts`.
- Cổng 8080 bị chiếm (vd. container khác): `docker ps --format '{{.Names}} {{.Ports}}' | grep 8080`.

**Thiếu RAM / OOMKilled**
- `kubectl --context k3d-polyglot get pods -A` thấy `OOMKilled`/`CrashLoopBackOff` → `kubectl describe pod` xem `Last State`.
- Giảm RAM: dừng cluster k3d khác (`k3d cluster stop <tên>`), đóng container không dùng, hoặc hạ `limits` trong `platform/apps/*.yaml`
  (PR mới — ArgoCD tự sync). Prometheus là thành phần nặng nhất.
- WSL2 giới hạn bởi `.wslconfig` (`memory=`); sau khi đổi cần `wsl --shutdown`.
- Kernel WSL2 5.15 dùng cgroup v1: k3s cần `--kubelet-arg=fail-cgroupv1=false` (đã đặt trong `platform/k3d/cluster.yaml`);
  dài hạn nên chuyển sang cgroup v2.

## Bảo mật CI

- **Ghim version** mọi action, binary (kubeconform, gitleaks, actionlint, k3d), chart và image: build lặp lại được, không bị
  đổi hành vi âm thầm khi upstream ra bản mới.
- **Kiểm checksum** binary tải về (`sha256sum -c` với file checksums của release): phát hiện file bị hỏng hoặc bị thay thế.
  Giới hạn: checksums lấy cùng nguồn release, nên nếu cả release bị chiếm thì không phát hiện được.
- **Giới hạn của ghim tag**: tag Git có thể bị di chuyển (force-push). Mức chặt nhất là ghim theo commit SHA; hiện dùng tag
  cụ thể để dễ đọc và để Dependabot cập nhật.
- **Dependabot** (`.github/dependabot.yml`): mỗi tuần kiểm tra bản mới của GitHub Actions và gom mọi cập nhật vào 1 PR
  để review; CI chạy trên PR đó trước khi merge.
- Workflow chỉ có `permissions: contents: read`, không dùng secret. `security.yaml` (gitleaks, actionlint) chạy trên mọi PR/push main.
