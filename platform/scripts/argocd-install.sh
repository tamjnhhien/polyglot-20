#!/usr/bin/env bash
# Cài/nâng cấp ArgoCD (lite) vào namespace argocd. Idempotent.
set -euo pipefail

CHART_VERSION="10.20.12" # argo/argo-cd, app v3.6.6
CTX="k3d-polyglot"
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# kubeconfig của k3d trỏ tới 0.0.0.0 — không được đi qua proxy
NP="${NO_PROXY:-${no_proxy:-}}"
export NO_PROXY="${NP:+$NP,}0.0.0.0,.localhost"
export no_proxy="$NO_PROXY"

helm repo add argo https://argoproj.github.io/argo-helm --force-update >/dev/null
helm repo update argo >/dev/null

# Cùng điều kiện với relay trong cluster-up.sh: chỉ khi shell có proxy
VALUES_ARGS=(-f "$DIR/argocd/values-lite.yaml")
if [[ -n "${HTTPS_PROXY:-${https_proxy:-}}" ]]; then
  VALUES_ARGS+=(-f "$DIR/argocd/values-proxy.yaml")
fi

helm upgrade --install argocd argo/argo-cd \
  --kube-context "$CTX" \
  --namespace argocd --create-namespace \
  --version "$CHART_VERSION" \
  "${VALUES_ARGS[@]}" \
  --wait --timeout 10m

for d in $(kubectl --context "$CTX" -n argocd get deploy -o name) ; do
  kubectl --context "$CTX" -n argocd rollout status "$d" --timeout=300s
done
kubectl --context "$CTX" -n argocd rollout status statefulset/argocd-application-controller --timeout=300s

cat <<'EOF'

✅ ArgoCD đã sẵn sàng: http://argocd.localhost:8080  (user: admin)
Lấy mật khẩu admin (không lưu ra file):
  make argocd-password
  # hoặc: kubectl --context k3d-polyglot -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
EOF
