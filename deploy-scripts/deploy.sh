#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
DEPLOY_DIR="/var/www/html"
BACKUP_DIR="/var/www/backup_$(date +%Y%m%d_%H%M%S)"
TEMP_DIR="/tmp/deploy_$(date +%s)"
LOG_FILE="/var/log/deployments.log"

echo -e "${GREEN}🚀 Starting deployment...${NC}"

# Log function
log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" | sudo tee -a $LOG_FILE
}

# Error handler
error_exit() {
    echo -e "${RED}❌ Error: $1${NC}"
    log "DEPLOYMENT FAILED: $1"
    exit 1
}

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${YELLOW}⚠️  Running with sudo...${NC}"
    sudo "$0" "$@"
    exit $?
fi

# Step 1: Create backup
log "Creating backup of current deployment"
if [ -d "$DEPLOY_DIR" ]; then
    sudo mkdir -p "$BACKUP_DIR" || error_exit "Failed to create backup directory"
    sudo cp -r "$DEPLOY_DIR"/* "$BACKUP_DIR"/ 2>/dev/null || echo -e "${YELLOW}⚠️  No files to backup${NC}"
    log "Backup created at: $BACKUP_DIR"
fi

# Step 2: Prepare deployment directory
log "Preparing deployment directory"
sudo mkdir -p "$DEPLOY_DIR" || error_exit "Failed to create deployment directory"

# Step 3: Check if we have new files in /tmp/deploy
if [ -d "/tmp/deploy" ]; then
    log "Found new deployment files in /tmp/deploy"
    
    # Copy files
    sudo cp -r /tmp/deploy/* "$DEPLOY_DIR"/ || error_exit "Failed to copy files"
    
    # Set permissions
    sudo chown -R nginx:nginx "$DEPLOY_DIR" 2>/dev/null || sudo chown -R www-data:www-data "$DEPLOY_DIR" 2>/dev/null
    sudo chmod -R 755 "$DEPLOY_DIR"
    
    # Cleanup temp files
    sudo rm -rf /tmp/deploy
else
    echo -e "${YELLOW}⚠️  No new files in /tmp/deploy. Using existing files.${NC}"
fi

# Step 4: Check if using Docker
if [ -f "docker-compose.yml" ]; then
    log "Docker Compose detected. Starting containers..."
    docker-compose down || echo -e "${YELLOW}⚠️  No running containers to stop${NC}"
    docker-compose up -d --build || error_exit "Docker Compose failed"
    
    # Wait for container to be healthy
    sleep 10
else
    # Step 5: Restart Nginx (non-Docker deployment)
    log "Restarting Nginx..."
    if systemctl is-active --quiet nginx; then
        sudo systemctl restart nginx || error_exit "Failed to restart Nginx"
    else
        sudo service nginx restart || error_exit "Failed to restart Nginx service"
    fi
    
    # Wait for Nginx to start
    sleep 3
fi

# Step 6: Health check
log "Performing health check..."
if curl -f -s http://localhost/ > /dev/null; then
    echo -e "${GREEN}✅ Health check passed!${NC}"
    log "DEPLOYMENT SUCCESSFUL"
    
    # Cleanup old backups (keep last 5)
    BACKUP_COUNT=$(ls -d /var/www/backup_* 2>/dev/null | wc -l)
    if [ $BACKUP_COUNT -gt 5 ]; then
        OLD_BACKUPS=$(ls -d /var/www/backup_* | head -n -5)
        echo "$OLD_BACKUPS" | xargs sudo rm -rf
        log "Cleaned up old backups"
    fi
    
    # Display deployment info
    echo -e "\n${GREEN}========================================${NC}"
    echo -e "${GREEN}🎉 Deployment Successful!${NC}"
    echo -e "${GREEN}🌐 Website: http://$(curl -s ifconfig.me)${NC}"
    echo -e "${GREEN}📁 Location: $DEPLOY_DIR${NC}"
    echo -e "${GREEN}💾 Backup: $BACKUP_DIR${NC}"
    echo -e "${GREEN}📝 Log: $LOG_FILE${NC}"
    echo -e "${GREEN}========================================${NC}"
    
    exit 0
else
    # Step 7: Rollback if health check fails
    echo -e "${RED}❌ Health check failed! Rolling back...${NC}"
    log "Health check failed. Initiating rollback."
    
    if [ -d "$BACKUP_DIR" ]; then
        sudo rm -rf "$DEPLOY_DIR"/* 2>/dev/null
        sudo cp -r "$BACKUP_DIR"/* "$DEPLOY_DIR"/ 2>/dev/null
        sudo systemctl restart nginx 2>/dev/null || sudo service nginx restart 2>/dev/null
        
        if curl -f -s http://localhost/ > /dev/null; then
            echo -e "${YELLOW}⚠️  Rollback successful. Site restored from backup.${NC}"
            log "Rollback successful"
            exit 1
        else
            error_exit "Rollback failed! Manual intervention required."
        fi
    else
        error_exit "Health check failed and no backup available!"
    fi
fi