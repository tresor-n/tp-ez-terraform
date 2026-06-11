#!/bin/bash
apt-get update -y
apt-get install -y curl

# Créer le répertoire .ssh pour l'utilisateur ubuntu
mkdir -p /home/ubuntu/.ssh
chmod 700 /home/ubuntu/.ssh

# Déposer la clé privée interne sur l'admin
# Permet à l'admin de SSH vers le Reverse Proxy et les Web Servers
cat > /home/ubuntu/.ssh/internal_key.pem <<'KEYEOF'
${internal_private_key}
KEYEOF
