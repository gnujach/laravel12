# =========================================
# Stage 1 - Build frontend assets
# =========================================
FROM node:20-alpine AS node_builder

WORKDIR /app

COPY package*.json ./
RUN npm install

COPY . .
RUN npm run build


# =========================================
# Stage 2 - PHP + Laravel
# =========================================
FROM php:8.3-fpm-alpine

# Instalar dependencias del sistema
RUN apk add --no-cache \
    bash \
    git \
    curl \
    libzip-dev \
    zip \
    unzip \
    sqlite \
    sqlite-dev \
    oniguruma-dev \
    icu-dev \
    libpng-dev \
    libjpeg-turbo-dev \
    freetype-dev \
    nginx \
    supervisor

# Instalar extensiones PHP necesarias para Laravel
RUN docker-php-ext-install \
    pdo \
    pdo_sqlite \
    mbstring \
    intl \
    zip \
    bcmath \
    gd

# Instalar Composer
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www

# Copiar archivos del proyecto
COPY . .

# Copiar assets compilados desde el stage de node
COPY --from=node_builder /app/public/build public/build

# Instalar dependencias de PHP
RUN composer install --no-dev --optimize-autoloader --no-interaction

# Crear base de datos SQLite si no existe
RUN touch database/database.sqlite \
    && chown -R www-data:www-data database

# Permisos
RUN chown -R www-data:www-data storage bootstrap/cache

# Configuración Nginx
COPY docker/nginx.conf /etc/nginx/nginx.conf

# Configuración Supervisor
COPY docker/supervisord.conf /etc/supervisord.conf

EXPOSE 80

CMD ["/usr/bin/supervisord", "-c", "/etc/supervisord.conf"]
