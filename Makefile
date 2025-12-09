.PHONY: help build sbom scan push sign verify test clean all

IMAGE_NAME ?= votre-username/secure-app
IMAGE_TAG ?= latest
FULL_IMAGE = $(IMAGE_NAME):$(IMAGE_TAG)

GREEN := \033[0;32m
YELLOW := \033[1;33m
NC := \033[0m

help: ## Afficher l'aide
	@echo "$(GREEN)Commandes disponibles:$(NC)"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(YELLOW)%-15s$(NC) %s\n", $1, $2}'

all: build sbom scan push sign verify ## Exécuter tout le pipeline

build: ## Construire l'image Docker
	@echo "$(GREEN)Construction de l'image...$(NC)"
	docker build -t $(FULL_IMAGE) .
	@echo "$(GREEN)✅ Image construite$(NC)"

sbom: ## Générer le SBOM
	@echo "$(GREEN)Génération du SBOM...$(NC)"
	@mkdir -p security-artifacts
	syft packages docker:$(FULL_IMAGE) -o cyclonedx-json=security-artifacts/sbom.json
	@echo "$(GREEN)✅ SBOM généré$(NC)"

scan: ## Scanner les vulnérabilités
	@echo "$(GREEN)Scan avec Trivy...$(NC)"
	trivy image --severity CRITICAL,HIGH $(FULL_IMAGE)
	@echo "$(GREEN)✅ Scan terminé$(NC)"

push: ## Pousser l'image
	@echo "$(GREEN)Push de l'image...$(NC)"
	docker push $(FULL_IMAGE)
	@echo "$(GREEN)✅ Image poussée$(NC)"

sign: push ## Signer l'image
	@echo "$(GREEN)Signature de l'image...$(NC)"
	cosign sign $(FULL_IMAGE)
	cosign attest --predicate security-artifacts/sbom.json --type cyclonedx $(FULL_IMAGE)
	@echo "$(GREEN)✅ Image signée$(NC)"

verify: ## Vérifier signature et attestation
	@echo "$(GREEN)Vérification...$(NC)"
	cosign verify --certificate-identity-regexp=".*" --certificate-oidc-issuer-regexp=".*" $(FULL_IMAGE)
	@echo "$(GREEN)✅ Signature vérifiée$(NC)"

test: ## Tester le conteneur
	@echo "$(GREEN)Test du conteneur...$(NC)"
	docker run -d --name test-app -p 3000:3000 $(FULL_IMAGE)
	@sleep 5
	@curl -s http://localhost:3000/health | jq .
	@docker stop test-app
	@docker rm test-app
	@echo "$(GREEN)✅ Test réussi$(NC)"

clean: ## Nettoyer
	@echo "$(YELLOW)Nettoyage...$(NC)"
	@rm -rf security-artifacts
	@docker rmi $(FULL_IMAGE) || true
	@echo "$(GREEN)✅ Nettoyage terminé$(NC)"
