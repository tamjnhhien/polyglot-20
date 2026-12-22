.PHONY: platform-up platform-down platform-status

platform-up: ## Tạo/khởi động cluster k3d (lite)
	./platform/scripts/cluster-up.sh

platform-down: ## Xoá cluster k3d và registry
	./platform/scripts/cluster-down.sh

platform-status: ## Xem node và pod
	kubectl --context k3d-polyglot get nodes,pods -A
