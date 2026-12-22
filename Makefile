comma := ,
.PHONY: bootstrap platform-up platform-down platform-status argocd-install argocd-password argocd-ui grafana-secret grafana-password grafana-ui

# kubeconfig của k3d trỏ tới 0.0.0.0 — không được đi qua proxy công ty
_NP := $(if $(NO_PROXY),$(NO_PROXY),$(no_proxy))
export NO_PROXY := $(if $(_NP),$(_NP),)$(if $(_NP),$(comma),)0.0.0.0,.localhost
export no_proxy := $(NO_PROXY)

bootstrap: platform-up argocd-install grafana-secret ## Dựng toàn bộ nền tảng từ máy trắng (idempotent)

platform-up: ## Tạo/khởi động cluster k3d (lite)
	./platform/scripts/cluster-up.sh

platform-down: ## Xoá cluster k3d và registry
	./platform/scripts/cluster-down.sh

platform-status: ## Xem node và pod
	kubectl --context k3d-polyglot get nodes,pods -A

argocd-install: ## Cài ArgoCD (chart ghim version) vào namespace argocd
	./platform/scripts/argocd-install.sh

argocd-password: ## In mật khẩu admin ArgoCD (không lưu ra file)
	@kubectl --context k3d-polyglot -n argocd get secret argocd-initial-admin-secret \
		-o jsonpath='{.data.password}' | base64 -d; echo

argocd-ui: ## In URL UI ArgoCD
	@echo "http://argocd.localhost:8080  (user: admin, mật khẩu: make argocd-password)"

grafana-secret: ## Tạo secret grafana-admin (ngoài Git) nếu chưa có
	./platform/scripts/grafana-secret.sh

grafana-password: ## In mật khẩu admin Grafana (không lưu ra file)
	@kubectl --context k3d-polyglot -n monitoring get secret grafana-admin \
		-o jsonpath='{.data.admin-password}' | base64 -d; echo

grafana-ui: ## In URL UI Grafana
	@echo "http://grafana.localhost:8080  (user: admin, mật khẩu: make grafana-password)"
