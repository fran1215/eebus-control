# syntax=docker/dockerfile:1

FROM node:22-slim AS build
WORKDIR /app

COPY frontend/package.json frontend/package-lock.json ./
RUN --mount=type=cache,target=/root/.npm npm ci --no-audit --no-fund

COPY frontend/ ./
RUN npm run build


FROM nginx:1.28-alpine

# The nginx entrypoint renders /etc/nginx/templates/*.template into
# /etc/nginx/conf.d/ with these values, replacing the stock default.conf.
ENV UI_PORT=4321 \
    BACKEND_URL=http://127.0.0.1:8080

COPY docker/nginx/default.conf.template /etc/nginx/templates/default.conf.template
COPY --from=build /app/dist /usr/share/nginx/html
