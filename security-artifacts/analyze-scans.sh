#!/bin/bash

echo "=========================================="
echo "ANALYSE DES SCANS DE SÉCURITÉ"
echo "=========================================="
echo ""

# Analyser Trivy
if [ -f trivy-report.json ]; then
    echo "📊 Résultats Trivy:"
    TRIVY_CRITICAL=$(cat trivy-report.json | jq '[.Results[]?.Vulnerabilities[]? | select(.Severity=="CRITICAL")] | length')
    TRIVY_HIGH=$(cat trivy-report.json | jq '[.Results[]?.Vulnerabilities[]? | select(.Severity=="HIGH")] | length')
    TRIVY_MEDIUM=$(cat trivy-report.json | jq '[.Results[]?.Vulnerabilities[]? | select(.Severity=="MEDIUM")] | length')
    
    echo "  Critiques : $TRIVY_CRITICAL"
    echo "  Hautes    : $TRIVY_HIGH"
    echo "  Moyennes  : $TRIVY_MEDIUM"
else
    echo "❌ Fichier trivy-report.json non trouvé"
fi

echo ""

# Analyser Grype
if [ -f grype-report.json ]; then
    echo "📊 Résultats Grype:"
    GRYPE_CRITICAL=$(cat grype-report.json | jq '[.matches[] | select(.vulnerability.severity=="Critical")] | length')
    GRYPE_HIGH=$(cat grype-report.json | jq '[.matches[] | select(.vulnerability.severity=="High")] | length')
    GRYPE_MEDIUM=$(cat grype-report.json | jq '[.matches[] | select(.vulnerability.severity=="Medium")] | length')
    
    echo "  Critiques : $GRYPE_CRITICAL"
    echo "  Hautes    : $GRYPE_HIGH"
    echo "  Moyennes  : $GRYPE_MEDIUM"
else
    echo "❌ Fichier grype-report.json non trouvé"
fi

echo ""
echo "=========================================="

# Conclusion
if [ "$TRIVY_CRITICAL" -eq 0 ] && [ "$GRYPE_CRITICAL" -eq 0 ]; then
    echo "✅ SUCCÈS : Aucune vulnérabilité critique détectée"
else
    echo "❌ ATTENTION : Vulnérabilités critiques détectées"
fi

echo "=========================================="
