.DEFAULT_GOAL := help

include VERSION

GATEWAY_COMPOSE_FILE := docker-compose-gateway.yaml
COMPOSE_FILE         ?= docker-compose.yaml
COMPOSE              := $(shell docker compose version >/dev/null 2>&1 && echo "docker compose" || (command -v docker-compose >/dev/null 2>&1 && echo "docker-compose"))
PLATFORMS            := linux/amd64,linux/arm64
PUSH                 ?= 0
PROJECT_NAME         ?= $(notdir $(CURDIR))

PYTHON               ?= python3
SBX                  ?= sbx
SBX_ENV_FILE         ?= sbxenv.yaml
SBX_CONFIG_DIR       ?= $(HOME)/.config/opencode
SBX_PROFILE          ?= personal
SBX_SERVER_PASSWORD  ?= opencode
SBX_NAME             := opencode-devbox-$(PROJECT_NAME)
SBX_ARGS             := --env-arg projectName=$(PROJECT_NAME) \
                        --env-arg workspace=$(CURDIR) \
                        --env-arg configDir=$(abspath $(SBX_CONFIG_DIR)) \
                        --env-arg devboxVersion=$(DEVBOX_VERSION) \
                        --env-arg profile=$(SBX_PROFILE) \
                        --env-arg serverPassword=$(SBX_SERVER_PASSWORD)

export CODESERVER_VERSION DEVBOX_VERSION DEVBOX_IMAGE GO_VERSION \
       HELM_VERSION KUBECTL_VERSION NODE_MAJOR \
       OPENCODE_VERSION OPENSPEC_VERSION OPENTOFU_VERSION PYTHON_VERSION \
       UV_VERSION YQ_VERSION PROJECT_NAME

.PHONY: help gateway-up gateway-down build build-multiarch run-dev \
        sync-examples sessions sbx-build sbx-plan sbx-run sbx-stop sbx-rm \
        sbx-ports sbx-shell sbx-virtualhost clean

help: ## Show this help
	@grep -hE '^[a-zA-Z_-]+:.*## ' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*## "}; {printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'

gateway-up: ## Start the Traefik gateway (creates the external traefik-net network, loads dynamic/)
	$(COMPOSE) -f $(GATEWAY_COMPOSE_FILE) up -d

gateway-down: ## Stop the Traefik gateway
	$(COMPOSE) -f $(GATEWAY_COMPOSE_FILE) down

build: ## Rebuild the opencode devbox image for the host's native arch
	$(COMPOSE) -f $(COMPOSE_FILE) build

build-multiarch: ## Build amd64+arm64 from compose config with buildx (PUSH=1 to push)
	@docker buildx version 2>/dev/null | grep -q 'buildx' || { \
		echo "error: docker buildx is required for multi-arch builds."; \
		echo "Install the Docker buildx plugin: https://docs.docker.com/build/install-buildx/"; \
		exit 1; \
	}
	docker buildx bake -f $(COMPOSE_FILE) \
		--set "opencode.platform=$(PLATFORMS)" \
		$(if $(filter 1,$(PUSH)),--push,--set "opencode.output=type=cacheonly")

run-dev: ## Run opencode devbox
	$(COMPOSE) -f $(COMPOSE_FILE) up

sync-examples: ## Sync the pinned devbox and code-server versions with VERSION
	perl -pi -e 's{^(\s*image: \S+:)\S+$$}{$${1}$(DEVBOX_VERSION)}' examples/docker-compose-devbox.yaml
	perl -0pi -e 's{(devboxVersion:\n\s+default: ")[^"]*"}{$${1}$(DEVBOX_VERSION)"}' examples/sbxenv-devbox.yaml
	perl -0pi -e 's{(version:\n\s+default: ")[^"]*"}{$${1}$(CODESERVER_VERSION)"}' sbx/code-server/code-server.yaml

sbx-build: build ## Build the devbox image and load it into Docker Sandboxes
	docker image save opencode-devbox:$(DEVBOX_VERSION) -o opencode-devbox-$(DEVBOX_VERSION).tar
	$(SBX) template load opencode-devbox-$(DEVBOX_VERSION).tar && rm opencode-devbox-$(DEVBOX_VERSION).tar

sbx-plan: ## Show the Docker Sandboxes environment plan
	$(SBX) env plan $(SBX_ENV_FILE) $(SBX_ARGS)

sbx-run: ## Create or attach the Docker Sandboxes devbox
	$(SBX) env run $(SBX_ENV_FILE) $(SBX_ARGS)

sbx-stop: ## Stop the Docker Sandboxes devbox
	$(SBX) stop $(SBX_NAME)

sbx-rm: ## Remove the Docker Sandboxes devbox and its state
	$(SBX) env rm $(SBX_ENV_FILE) --force $(SBX_ARGS)

sbx-ports: ## Show published ports of the Docker Sandboxes devbox
	$(SBX) ports $(SBX_NAME)

sbx-shell: ## Open a shell inside the Docker Sandboxes devbox
	$(SBX) exec -it $(SBX_NAME) bash

sbx-virtualhost: ## Generate Traefik routes for running sbx sandboxes (dynamic/sandboxes.yml)
	$(PYTHON) scripts/sbx_virtualhost.py

sessions: ## Manage OpenCode session backups (ARGS="export|import|list ...")
	$(PYTHON) scripts/opencode_sessions.py $(ARGS)

clean: ## Remove the devbox containers and volumes (PROJECT_NAME=<name> to override)
	docker stop $(SBX_NAME)-code || true
	docker rm $(SBX_NAME)-code || true
	docker stop $(SBX_NAME) || true
	docker rm $(SBX_NAME) || true
	docker volume rm $(SBX_NAME)-home $(SBX_NAME)-workspace || true

