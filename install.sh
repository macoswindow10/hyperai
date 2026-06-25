#!/bin/bash

# ==============================================================================
# HyperAI - Automated Ubuntu VPS Setup & Deployment Script (2026 Edition)
# ==============================================================================
# This script automates the installation of Node.js, SQLite3, Ollama, PM2,
# Nginx, and system dependencies to run HyperAI as a production-grade SaaS app.
#
# Usage:
#   1. Upload your HyperAI source files to `/var/www/hyperai` on your VPS.
#   2. Make this script executable: `chmod +x deploy-hyperai.sh`
#   3. Run with sudo: `sudo ./deploy-hyperai.sh`
# ==============================================================================

# Exit immediately if a command exits with a non-zero status
set -e

# Define Colors for Beautiful Logs
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}======================================================${NC}"
echo -e "${GREEN}      Welcome to the HyperAI VPS Auto-Deployer      ${NC}"
echo -e "${BLUE}======================================================${NC}"
echo "This installer will provision your clean Ubuntu system with:"
echo " - Node.js v20 (LTS)"
echo " - SQLite3"
echo " - Ollama Local LLM Engine (with llama3 and phi3)"
echo " - PM2 Process Manager"
echo " - Nginx Reverse Proxy (Port 80 to Port 3000)"
echo "------------------------------------------------------"

# 1. Update system packages
echo -e "\n${YELLOW}[1/6] Updating Ubuntu APT Package Repository...${NC}"
sudo apt-get update && sudo apt-get upgrade -y

# 2. Install Curl, Git, Build-essential & SQLite
echo -e "\n${YELLOW}[2/6] Installing Essential System Dependencies...${NC}"
sudo apt-get install -y curl git build-essential sqlite3 libsqlite3-dev dirmngr apt-transport-https lsb-release ca-certificates

# 3. Install Node.js v20 LTS
echo -e "\n${YELLOW}[3/6] Fetching and Installing Node.js v20 (LTS)...${NC}"
curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
sudo apt-get install -y nodejs
echo -e "${GREEN}✓ Node.js $(node -v) installed successfully!${NC}"
echo -e "${GREEN}✓ NPM $(npm -v) installed successfully!${NC}"

# 4. Install Ollama & Pull Models
echo -e "\n${YELLOW}[4/6] Installing Ollama local AI Engine...${NC}"
if ! command -v ollama &> /dev/null; then
    curl -fsSL https://ollama.com/install.sh | sh
else
    echo "Ollama is already installed."
fi

echo -e "${YELLOW}Pulling llama3 model (This might take a few minutes depending on your VPS network speed)...${NC}"
ollama pull llama3 || true

echo -e "${YELLOW}Pulling phi3 model...${NC}"
ollama pull phi3 || true
echo -e "${GREEN}✓ Ollama Local AI models configured!${NC}"

# 5. Global NPM Process Utilities
echo -e "\n${YELLOW}[5/6] Installing PM2 Process Manager globally...${NC}"
sudo npm install -g pm2

# 6. Configure Nginx Reverse Proxy
echo -e "\n${YELLOW}[6/6] Setting up Nginx Reverse Proxy...${NC}"
sudo apt-get install -y nginx

# Write default nginx configuration block
VPS_IP=$(hostname -I | awk '{print $1}')
cat <<EOF | sudo tee /etc/nginx/sites-available/default
server {
    listen 80;
    server_name $VPS_IP;

    location / {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host \$host;
        proxy_cache_bypass \$http_upgrade;
    }
}
EOF

# Test and reload Nginx
sudo nginx -t
sudo systemctl restart nginx
sudo systemctl enable nginx
echo -e "${GREEN}✓ Nginx reverse proxy routing configured for IP: $VPS_IP!${NC}"

# Complete Installation
echo -e "\n${GREEN}======================================================${NC}"
echo -e "${GREEN}      System Dependencies Provisioned Successfully!   ${NC}"
echo -e "${GREEN}======================================================${NC}"
echo "To finish deploying HyperAI:"
echo "  1. Move your HyperAI source folder here: /var/www/hyperai"
echo "  2. Run the following command lines to compile & start:"
echo -e "     ${YELLOW}cd /var/www/hyperai${NC}"
echo -e "     ${YELLOW}npm install${NC}"
echo -e "     ${YELLOW}npm run build${NC}"
echo -e "     ${YELLOW}pm2 start dist/server.cjs --name \"hyperai\"${NC}"
echo -e "     ${YELLOW}pm2 startup${NC}"
echo -e "     ${YELLOW}pm2 save${NC}"
echo "------------------------------------------------------"
echo -e "HyperAI will then be online at: ${GREEN}http://$VPS_IP/${NC}"
echo -e "${BLUE}======================================================${NC}"
