# =========================================================================
# STAGE 1: BUILDER - Compilation du code TypeScript
# =========================================================================
FROM node:20-alpine AS builder

# Métadonnées de l'image
LABEL stage=builder
LABEL description="Stage de compilation TypeScript"

# Définir le répertoire de travail
WORKDIR /app

# Copier uniquement les fichiers de dépendances d'abord (optimisation du cache)
COPY package.json package-lock.json tsconfig.json ./

# Installer TOUTES les dépendances (y compris dev pour la compilation)
RUN npm ci --quiet

# Copier le code source
COPY src ./src

# Compiler TypeScript vers JavaScript
RUN npm run build

# Vérifier que la compilation a réussi
RUN ls -la dist/

# =========================================================================
# STAGE 2: DEPENDENCIES - Installation des dépendances de production
# =========================================================================
FROM node:20-slim-bookworm

LABEL stage=dependencies
LABEL description="Installation des dépendances de production uniquement"

WORKDIR /app

# Copier les fichiers de dépendances
COPY package.json package-lock.json ./

# Installer UNIQUEMENT les dépendances de production
# --omit=dev exclut les dépendances de développement
RUN npm ci --only=production --omit=dev --quiet && \
    npm cache clean --force

# =========================================================================
# STAGE 3: RUNTIME - Image finale de production (Distroless)
# =========================================================================
FROM gcr.io/distroless/nodejs20-debian12:nonroot

# Métadonnées de l'image finale
LABEL maintainer="votre-email@example.com"
LABEL description="Application sécurisée avec SBOM et signature"
LABEL version="1.0.0"
LABEL org.opencontainers.image.source="https://github.com/votre-username/projet"
LABEL org.opencontainers.image.licenses="MIT"

# Définir le répertoire de travail
WORKDIR /app

# Copier les dépendances de production depuis le stage "dependencies"
# --chown=nonroot:nonroot définit le propriétaire des fichiers
COPY --from=dependencies --chown=nonroot:nonroot /app/node_modules ./node_modules

# Copier le code compilé depuis le stage "builder"
COPY --from=builder --chown=nonroot:nonroot /app/dist ./dist

# Copier package.json (nécessaire pour Node.js)
COPY --chown=nonroot:nonroot package.json ./

# L'utilisateur nonroot est déjà défini dans l'image distroless
# UID: 65532, GID: 65532
USER nonroot

# Exposer le port 3000
EXPOSE 3000

# Variables d'environnement
ENV NODE_ENV=production \
    PORT=3000

# Healthcheck pour Docker et orchestrateurs
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD ["/nodejs/bin/node", "-e", "require('http').get('http://localhost:3000/health', (r) => process.exit(r.statusCode === 200 ? 0 : 1))"]

# Commande de démarrage
CMD ["dist/index.js"]
