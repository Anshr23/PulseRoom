# Stage 1: Build the React + Vite frontend
FROM node:20-alpine AS frontend-builder

WORKDIR /app/frontend

COPY frontend/package*.json ./
RUN npm ci

COPY frontend/ ./

# Vite bakes VITE_* env vars into the static bundle at build time
ARG VITE_CLERK_PUBLISHABLE_KEY
ENV VITE_CLERK_PUBLISHABLE_KEY=$VITE_CLERK_PUBLISHABLE_KEY

RUN npm run build

# Stage 2: Production backend + static frontend serving
FROM node:20-alpine

WORKDIR /app/backend

COPY backend/package*.json ./
RUN npm ci --omit=dev

COPY backend/ ./
COPY --from=frontend-builder /app/frontend/dist ../frontend/dist

RUN mkdir -p /app/backend/tmp

ENV NODE_ENV=production
EXPOSE 5001

CMD ["node", "src/index.js"]
