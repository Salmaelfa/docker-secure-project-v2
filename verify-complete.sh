#!/bin/bash

IMAGE="votre-username/secure-app:latest"

echo "=========================================="
echo "VÉRIFICATION COMPLÈTE DE L'IMAGE"
echo "=========================================="
echo ""

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

# Test 1 : Image existe
echo "Test 1 : Existence de l'image"
if docker image inspect $IMAGE > /dev/null 2>&1; then
    echo -e "${GREEN}✅ Image trouvée${NC}"
else
    echo -e "${RED}❌ Image non trouvée${NC}"
    exit 1
fi
echo ""

# Test 2 : Taille de l'image
echo "Test 2 : Taille de l'image"
SIZE=$(docker image inspect $IMAGE --format='{{.Size}}' | awk '{print $1/1024/1024}')
echo "Taille : ${SIZE} MB"
if (( $(echo "$SIZE < 150" | bc -l) )); then
    echo -e "${GREEN}✅ Taille optimisée${NC}"
else
    echo -e "${RED}⚠️  Image volumineuse${NC}"
fi
echo ""

# Test 3 : Utilisateur non-root
echo "Test 3 : Utilisateur non-root"
USER=$(docker image inspect $IMAGE --format='{{.Config.User}}')
if [ "$USER" == "nonroot" ] || [ "$USER" == "65532" ]; then
    echo -e "${GREEN}✅ Utilisateur non-root : $USER${NC}"
else
    echo -e "${RED}❌ Utilisateur root détecté${NC}"
fi
echo ""

# Test 4 : Signature Cosign
echo "Test 4 : Vérification signature"
if cosign verify --certificate-identity-regexp=".*" --certificate-oidc-issuer-regexp=".*" $IMAGE > /dev/null 2>&1; then
    echo -e "${GREEN}✅ Signature valide${NC}"
else
    echo -e "${RED}❌ Signature invalide ou absente${NC}"
fi
echo ""

# Test 5 : SBOM attesté
echo "Test 5 : Vérification attestation SBOM"
if cosign verify-attestation --type cyclonedx $IMAGE > /dev/null 2>&1; then
    echo -e "${GREEN}✅ SBOM attesté et valide${NC}"
else
    echo -e "${RED}❌ Attestation SBOM invalide${NC}"
fi
echo ""

# Test 6 : Scan Trivy
echo "Test 6 : Scan de vulnérabilités"
if trivy image --severity CRITICAL,HIGH --exit-code 1 $IMAGE > /dev/null 2>&1; then
    echo -e "${GREEN}✅ Aucune vulnérabilité critique${NC}"
else
    echo -e "${RED}❌ Vulnérabilités détectées${NC}"
fi
echo ""

echo "=========================================="
echo -e "${GREEN}VÉRIFICATION TERMINÉE${NC}"
echo "=========================================="
