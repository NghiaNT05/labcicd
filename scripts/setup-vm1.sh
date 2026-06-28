#!/usr/bin/env bash
# Run ON VM1 to install Jenkins + build tooling (Ubuntu 24.04).
# Usage:  ssh ubuntu@<VM1_PUBLIC_IP> 'bash -s' < scripts/setup-vm1.sh
set -euo pipefail

echo ">> Installing Java, git, rsync, python3, curl..."
sudo apt-get update -y
sudo apt-get install -y fontconfig openjdk-17-jre git rsync curl python3

echo ">> Adding the Jenkins LTS apt repository..."
curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2023.key \
  | sudo tee /usr/share/keyrings/jenkins-keyring.asc >/dev/null
echo "deb [signed-by=/usr/share/keyrings/jenkins-keyring.asc] https://pkg.jenkins.io/debian-stable binary/" \
  | sudo tee /etc/apt/sources.list.d/jenkins.list >/dev/null

echo ">> Installing Jenkins..."
sudo apt-get update -y
sudo apt-get install -y jenkins
sudo systemctl enable --now jenkins

echo
echo "==================================================================="
echo "Jenkins is up. Open:  http://<VM1_PUBLIC_IP>:8080"
echo "Initial admin password:"
sudo cat /var/lib/jenkins/secrets/initialAdminPassword
echo "==================================================================="
echo "Next: install suggested plugins + the 'SSH Agent' plugin,"
echo "then add an SSH credential with ID 'vm2-deploy-key'."
