# =========================================
# Stage 1 - Composer (instala vendor)
# =========================================
FROM composer:2 AS composer_builder

WORKDIR /app

COPY composer.json composer.lock ./
RUN composer install --no-dev --prefer-dist --no-interaction --no-progress

COPY . .


# =========================================
# Stage 2 - Node (compila assets)
# =========================================
FROM node:20-alpine AS node_builder

WORKDIR /app

# Copiar todo incluyendo vendor
COPY --from=composer_builder /app /app

COPY package*.json ./
RUN npm ci

RUN cp .env.example .env
RUN npm run build


# =========================================
# Stage 3 - PHP final
# =========================================
FROM php:8.3-fpm-alpine

RUN apk add --no-cache \
    bash \
    sqlite \
    sqlite-dev \
    nginx \
    supervisor \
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

# Copiar aplicación completa ya construida
COPY --from=node_builder /app /var/www

RUN chown -R www-data:www-data storage bootstrap/cache database

RUN touch database/database.sqlite

COPY docker/nginx.conf /etc/nginx/nginx.conf
COPY docker/supervisord.conf /etc/supervisord.conf

EXPOSE 80

CMD ["/usr/bin/supervisord", "-c", "/etc/supervisord.conf"]
