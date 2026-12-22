comma := ,
.PHONY: platform-up platform-down platform-status

# kubeconfig của k3d trỏ tới 0.0.0.0 — không được đi qua proxy công ty
_NP := $(if $(NO_PROXY),$(NO_PROXY),$(no_proxy))
export NO_PROXY := $(if $(_NP),$(_NP),)$(if $(_NP),$(comma),)0.0.0.0,.localhost
export no_proxy := $(NO_PROXY)

platform-up: ## Tạo/khởi động cluster k3d (lite)
	./platform/scripts/cluster-up.sh

platform-down: ## Xoá cluster k3d và registry
	./platform/scripts/cluster-down.sh

platform-status: ## Xem node và pod
	kubectl --context k3d-polyglot get nodes,pods -A
