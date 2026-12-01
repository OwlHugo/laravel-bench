FROM composer:2 AS vendor
WORKDIR /app
COPY . /app
RUN composer install --no-dev --optimize-autoloader --no-interaction --no-scripts --ignore-platform-reqs

FROM dunglas/frankenphp:php8.5
RUN install-php-extensions pdo_pgsql pcntl opcache
WORKDIR /app
COPY --from=vendor /app /app
CMD cp -n .env.example .env; php artisan key:generate --force -q \
 && php artisan package:discover -q && php artisan config:cache -q && php artisan route:cache -q \
 && php artisan migrate --force \
 && php artisan octane:start --server=frankenphp --host=0.0.0.0 --port=8000 --workers=${WORKERS:-2}
