#!/usr/bin/env bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
apt-get -o Acquire::Retries=5 update
apt-get -o Acquire::Retries=5 install -y docker.io docker-compose-v2
systemctl enable --now docker
usermod -aG docker ubuntu
