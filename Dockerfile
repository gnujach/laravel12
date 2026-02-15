# =========================================
# Stage 1 - Composer
# =========================================
FROM composer:2 AS composer_builder

WORKDIR /app

# Copiar TODO el proyecto primero
COPY . .

# Ahora sí instalar dependencias
RUN composer install --no-dev --prefer-dist --no-interaction --no-progress


# =========================================
# Stage 2 - Node
# =========================================
FROM node:20-alpine AS node_builder

WORKDIR /app

COPY --from=composer_builder /app /app

RUN npm ci
RUN cp .env.example .env
RUN npm run build


# =========================================
# Stage 3 - PHP final
# =========================================
FROM php:8.3-fpm-alpine

RUN apk add --no-cache \
    nginx \
    supervisor \
    sqlite \
    sqlite-dev \
    libzip-dev \
    oniguruma-dev \
    icu-dev

RUN docker-php-ext-install \
    pdo \
    pdo_sqlite \
    mbstring \
    intl \
    zip \
    bcmath

WORKDIR /var/www

COPY --from=node_builder /app /var/www

RUN touch database/database.sqlite
RUN chown -R www-data:www-data storage bootstrap/cache database

COPY docker/nginx.conf /etc/nginx/nginx.conf
COPY docker/supervisord.conf /etc/supervisord.conf

EXPOSE 80

CMD ["/usr/bin/supervisord", "-c", "/etc/supervisord.conf"]
