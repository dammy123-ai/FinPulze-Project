#!/bin/bash
apt-get update -y
apt-get install -y nginx certbot python3-certbot-nginx unzip git
curl -fsSL https://get.docker.com | sh
usermod -aG docker ubuntu
snap install aws-cli --classic
