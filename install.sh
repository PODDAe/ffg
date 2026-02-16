#!/bin/bash
# Made by Joy

echo "📦 Installing Pterodactyl Panel with Docker..."

# Step 1: Create directory structure
mkdir -p pterodactyl/panel
cd pterodactyl/panel || exit

# Step 2: Create docker-compose.yml file
cat <<EOF > docker-compose.yml
version: '3.8'

x-common:
  database:
    &db-environment
    MYSQL_PASSWORD: &db-password "CHANGE_ME"
    MYSQL_ROOT_PASSWORD: "CHANGE_ME_TOO"
  panel:
    &panel-environment
    APP_URL: "http://localhost"  # Change this to your domain
    APP_TIMEZONE: "UTC"
    APP_SERVICE_AUTHOR: "noreply@example.com"
    TRUSTED_PROXIES: "*"
  mail:
    &mail-environment
    MAIL_FROM: "noreply@example.com"
    MAIL_DRIVER: "smtp"
    MAIL_HOST: "mail"
    MAIL_PORT: "1025"
    MAIL_USERNAME: ""
    MAIL_PASSWORD: ""
    MAIL_ENCRYPTION: "true"

services:
  database:
    image: mariadb:10.5
    restart: always
    command: --default-authentication-plugin=mysql_native_password
    volumes:
      - "./data/database:/var/lib/mysql"
    environment:
      <<: *db-environment
      MYSQL_DATABASE: "panel"
      MYSQL_USER: "pterodactyl"

  cache:
    image: redis:alpine
    restart: always

  panel:
    image: ghcr.io/pterodactyl/panel:latest
    restart: always
    ports:
      - "80:80"
      - "443:443"
    links:
      - database
      - cache
    volumes:
      - "./data/var/:/app/var/"
      - "./data/nginx/:/etc/nginx/http.d/"
      - "./data/certs/:/etc/letsencrypt/"
      - "./data/logs/:/app/storage/logs"
    environment:
      <<: [*panel-environment, *mail-environment]
      DB_PASSWORD: *db-password
      APP_ENV: "production"
      APP_ENVIRONMENT_ONLY: "false"
      CACHE_DRIVER: "redis"
      SESSION_DRIVER: "redis"
      QUEUE_DRIVER: "redis"
      REDIS_HOST: "cache"
      DB_HOST: "database"
      DB_PORT: "3306"

networks:
  default:
    ipam:
      config:
        - subnet: 172.20.0.0/16
EOF

# Step 3: Creating folders
mkdir -p ./data/{database,var,nginx,certs,logs} || exit

# Step 4: Start the containers
echo "🚀 Starting Docker containers..."
docker-compose up -d

# Step 5: Wait for database to be ready
echo "⏳ Waiting for database to be ready..."
sleep 15

# Step 6: Run the database setup
echo "🗄️ Setting up the database..."
docker-compose exec -T panel php artisan migrate --force

# Step 7: Create admin user
echo "👤 Creating admin user..."
docker-compose exec -T panel php artisan p:user:make

# Step 8: Set permissions
echo "🔧 Setting permissions..."
docker-compose exec -T panel chown -R nginx:nginx /app/var/

echo "✅ Pterodactyl Panel installation complete!"
echo "🌐 Access your panel at: http://localhost"
echo "📝 If you changed APP_URL, use that URL instead"
