# frontend/Dockerfile

# --- Etapa 1: Construcción ---
FROM node:22-alpine AS build
WORKDIR /app
COPY package*.json ./
RUN npm install
COPY . .

RUN npm run build

# --- Etapa 2: Servidor Producción (Nginx) ---
FROM nginx:alpine
# Copy the built files from the previous stage to the Nginx folder
COPY --from=build /app/dist /usr/share/nginx/html
# Nginx runs on port 80 by default
EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]