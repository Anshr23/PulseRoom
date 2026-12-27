# Cloud Hosting Guide — PulseRoom on AWS EC2 (Docker + Nginx + SSL)

This document summarizes the complete cloud deployment setup for **PulseRoom** (`spotify_clone`) on **AWS EC2** with **Docker**, **Nginx**, a custom **Spaceship** domain, and **Let's Encrypt SSL**.

---

## 1. Architecture Overview

```text
User Browser (HTTPS / WSS)
        │
        ▼
Custom Domain (pulseroom.anshr23.site -> 35.154.103.110)
        │
        ▼
AWS EC2 (Ubuntu 24.04, ap-south-1)
  ├── Nginx Reverse Proxy (Ports 80 & 443)
  │     ├── Terminates HTTPS (Let's Encrypt SSL via Certbot)
  │     ├── Forwards WebSocket Upgrade headers (Socket.IO)
  │     └── Allows 15MB uploads (client_max_body_size 15M)
  │
  └── Docker Container (127.0.0.1:5001, --restart unless-stopped)
        └── Node.js + Express serves:
              ├── REST API (/api/*)
              ├── Socket.IO WebSockets
              └── Static React/Vite build (frontend/dist)
                    │
                    ├── MongoDB Atlas (Database)
                    ├── Cloudinary (Audio & Image CDN)
                    └── Clerk (OAuth & JWT Auth)
```

---

## 2. Repository File Changes

### A. [`Dockerfile`](file:///Users/anshrai/Desktop/repo/spotify_clone/Dockerfile)
Multi-stage build: Stage 1 builds the Vite React frontend; Stage 2 runs the production Node.js backend and serves `../frontend/dist`.

```dockerfile
# Stage 1: Build the React + Vite frontend
FROM node:20-alpine AS frontend-builder

WORKDIR /app/frontend

COPY frontend/package*.json ./
RUN npm ci

COPY frontend/ ./

# Vite bakes VITE_* env vars into the static bundle at build time
ARG VITE_CLERK_PUBLISHABLE_KEY
ENV VITE_CLERK_PUBLISHABLE_KEY=$VITE_CLERK_PUBLISHABLE_KEY

RUN npm run build

# Stage 2: Production backend + static frontend serving
FROM node:20-alpine

WORKDIR /app/backend

COPY backend/package*.json ./
RUN npm ci --omit=dev

COPY backend/ ./
COPY --from=frontend-builder /app/frontend/dist ../frontend/dist

RUN mkdir -p /app/backend/tmp

ENV NODE_ENV=production
EXPOSE 5001

CMD ["node", "src/index.js"]
```

### B. [`.dockerignore`](file:///Users/anshrai/Desktop/repo/spotify_clone/.dockerignore)
Prevents local `node_modules`, `.git`, build artifacts, and `.env` secrets from being baked into the Docker image.

```dockerignore
.git
.DS_Store
node_modules
backend/node_modules
frontend/node_modules
frontend/dist
backend/.env
frontend/.env
backend/tmp/*
```

### C. [`backend/src/lib/socket.js`](file:///Users/anshrai/Desktop/repo/spotify_clone/backend/src/lib/socket.js)
Updated Socket.IO CORS origin from hardcoded `http://localhost:3000` to use `process.env.CLIENT_URL`:

```js
	const io = new Server(server, {
		cors: {
			origin: process.env.CLIENT_URL || "http://localhost:3000",
			credentials: true,
		},
	});
```

---

## 3. Step-by-Step Deployment Commands

### Step 1: Push Code Changes from Mac
```bash
git add Dockerfile .dockerignore backend/src/lib/socket.js
git commit -m "Add Dockerfile and production socket CORS"
git push
```

### Step 2: AWS EC2 Setup (AWS Console)
- **Region:** `ap-south-1` (Mumbai)
- **OS:** Ubuntu Server 24.04 LTS (Free tier eligible)
- **Instance Type:** `t2.micro` / `t3.micro` (Free tier eligible)
- **Security Group (Firewall):** Allow **SSH (22)**, **HTTP (80)**, **HTTPS (443)**
- **Key Pair:** `pulseroom-key.pem` (RSA `.pem`)

### Step 3: SSH from Mac into EC2
*(Moved `.pem` to `~/.ssh/` because macOS blocks terminal access to `~/Downloads` by default.)*

```bash
mkdir -p ~/.ssh && mv ~/Downloads/pulseroom-key.pem ~/.ssh/
chmod 400 ~/.ssh/pulseroom-key.pem
ssh -i ~/.ssh/pulseroom-key.pem ubuntu@35.154.103.110
```

### Step 4: Server Prep on EC2 (2 GB Swap + Docker + Nginx + Git)
*(2 GB swap prevents `vite build` from running out of RAM on 1 GB `micro` instances.)*

```bash
sudo fallocate -l 2G /swapfile && sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile
echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab

sudo apt update && sudo apt install -y docker.io nginx git
sudo systemctl enable --now docker
sudo usermod -aG docker ubuntu
newgrp docker
```

### Step 5: Clone Repo & Create Production `backend/.env`
*(In Ghostty terminal, export `TERM=xterm-256color` so `nano` works properly.)*

```bash
export TERM=xterm-256color
git clone https://github.com/Anshr23/PulseRoom.git
cd PulseRoom
nano backend/.env
```
Ensure `backend/.env` has:
- `NODE_ENV=production`
- `CLIENT_URL=https://pulseroom.anshr23.site`
- All MongoDB, Clerk, Cloudinary, and `ADMIN_EMAIL` variables.

### Step 6: Build & Run Docker Container
```bash
docker build \
  --build-arg VITE_CLERK_PUBLISHABLE_KEY=<YOUR_CLERK_PUBLISHABLE_KEY> \
  -t pulseroom .

docker run -d \
  --name pulseroom \
  --restart unless-stopped \
  -p 127.0.0.1:5001:5001 \
  --env-file backend/.env \
  pulseroom
```
- `-d`: Detached mode (runs in the background even after you close SSH).
- `--restart unless-stopped`: Automatically restarts if the app crashes or EC2 reboots.
- `-p 127.0.0.1:5001:5001`: Exposes port `5001` only to localhost so all external traffic goes through Nginx.

### Step 7: Configure Nginx Reverse Proxy (HTTP + WebSockets)
```bash
sudo tee /etc/nginx/sites-available/pulseroom > /dev/null << 'EOF'
server {
    listen 80;
    server_name pulseroom.anshr23.site;

    client_max_body_size 15M;

    location / {
        proxy_pass http://127.0.0.1:5001;
        proxy_http_version 1.1;

        # WebSocket support for Socket.IO
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";

        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_cache_bypass $http_upgrade;
    }
}
EOF

sudo ln -sf /etc/nginx/sites-available/pulseroom /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t && sudo systemctl reload nginx
```

### Step 8: Custom Domain (Spaceship DNS) + Let's Encrypt SSL
1. On [Spaceship](https://www.spaceship.com/), add an **A Record** in DNS (`pulseroom` → `35.154.103.110`) for `pulseroom.anshr23.site`.
2. Verify DNS propagation on EC2 before running Certbot:
```bash
dig @8.8.8.8 +short pulseroom.anshr23.site
# Should print: 35.154.103.110
```
3. Run Certbot on EC2:
```bash
sudo apt install -y certbot python3-certbot-nginx
sudo certbot --nginx -d pulseroom.anshr23.site
```

---

## 4. Day-to-Day Maintenance & Useful Commands

### Check if app is running & view logs
```bash
docker ps
docker logs pulseroom
docker logs -f pulseroom   # live stream logs (Ctrl+C to exit)
```

### Redeploy after pushing new code to GitHub
```bash
ssh -i ~/.ssh/pulseroom-key.pem ubuntu@35.154.103.110
cd ~/PulseRoom
git pull
docker build --build-arg VITE_CLERK_PUBLISHABLE_KEY=<YOUR_CLERK_PUBLISHABLE_KEY> -t pulseroom .
docker rm -f pulseroom
docker run -d --name pulseroom --restart unless-stopped -p 127.0.0.1:5001:5001 --env-file backend/.env pulseroom
```

### Important Notes to Remember
- **Closing your Mac terminal will NOT stop the website.** Everything runs on AWS in the background (`-d` + Nginx systemd service).
- **If you Stop & Start your EC2 instance in AWS:** AWS assigns a new Public IPv4 address (unless you attach an Elastic IP). Update that new IP in your Spaceship DNS `A` record and use the new IP when running `ssh`.
- **SSL Auto-Renewal:** Certbot automatically sets up a renewal timer on Ubuntu, so your HTTPS certificate renews automatically.


to check the credits left on aws
https://settings.aws.com/billing
