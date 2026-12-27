# PulseRoom - Social Music Platform

<p align="center">
  <img src="./frontend/public/pulseroom.png" alt="PulseRoom logo" width="200" />
</p>

PulseRoom is a full-stack social music platform where users can stream music, chat with one another, see who is online, and discover what friends are listening to in real time. It also includes a protected admin dashboard for managing songs, albums, users, and platform statistics.

**Live Demo (AWS EC2 + SSL):** [**pulseroom.anshr23.site**](https://pulseroom.anshr23.site)  
**Mirror (Render):** [**pulseroom-2.onrender.com**](https://pulseroom-2.onrender.com)

## Screenshots

### User Experience

<p align="center">
  <img src="https://raw.githubusercontent.com/Anshr23/PulseRoom/main/frontend/public/demo.png" alt="PulseRoom user experience" width="700" />
</p>

### Admin Dashboard

<p align="center">
  <img src="https://raw.githubusercontent.com/Anshr23/PulseRoom/main/frontend/public/demo2.png" alt="PulseRoom admin dashboard" width="700" />
</p>

---

## Features

PulseRoom combines music discovery and playback with real-time social interaction.

### User Features

* **Secure Authentication:** Sign up and sign in with Google OAuth, powered by Clerk.
* **Music and Album Browsing:** Explore a library of songs and albums with a focused listening interface.
* **Full Audio Playback:** Use play, pause, next, previous, volume, and seek controls from the persistent player.
* **Real-time Friend Activity:** See who is online and what they are currently listening to.
* **Real-time Chat:** Send direct messages with instant delivery through Socket.IO.
* **Listening Activity:** Broadcast currently playing and idle states to connected users.

### Admin Features

* **Protected Admin Dashboard:** Manage the platform through the `/admin` route.
* **Live Statistics:** View total users, songs, albums, and unique artists.
* **Song Management:** Upload audio and artwork, then manage tracks in the library.
* **Album Management:** Create albums and remove albums or songs when needed.

---

## Tech Stack

PulseRoom is built with a modern MERN stack and a TypeScript frontend.

### Frontend

* **Framework:** [React](https://react.dev/) with [Vite](https://vitejs.dev/)
* **Language:** [TypeScript](https://www.typescriptlang.org/)
* **State Management:** [Zustand](https://github.com/pmndrs/zustand)
* **Styling:** [Tailwind CSS](https://tailwindcss.com/)
* **Real-time Communication:** [Socket.IO](https://socket.io/)
* **UI Components:** [Shadcn/ui](https://ui.shadcn.com/) using Radix UI and Lucide React
* **Authentication:** [Clerk](https://clerk.com/)

### Backend

* **Runtime:** [Node.js](https://nodejs.org/)
* **Framework:** [Express.js](https://expressjs.com/)
* **Database:** [MongoDB](https://www.mongodb.com/) with [Mongoose](https://mongoosejs.com/)
* **Real-time Communication:** [Socket.IO](https://socket.io/)
* **Authentication:** [Clerk Express SDK](https://clerk.com/docs)
* **Media Storage:** [Cloudinary](https://cloudinary.com/)

### Cloud & DevOps

* **Containerization:** [Docker](https://www.docker.com/) (Multi-stage `node:20-alpine` build)
* **Cloud Hosting:** [AWS EC2](https://aws.amazon.com/ec2/) (Ubuntu 24.04)
* **Reverse Proxy & SSL:** [Nginx](https://nginx.org/) (HTTP + WebSocket Upgrade) & [Let's Encrypt (Certbot)](https://letsencrypt.org/)
* **Domain & DNS:** Custom Domain via [Spaceship](https://www.spaceship.com/)

---

## Getting Started

### Prerequisites

* Node.js 18 or later
* npm
* A MongoDB Atlas account or local MongoDB instance
* A Cloudinary account
* A Clerk account

### Installation

1. **Clone the repository:**

   ```sh
   git clone https://github.com/Anshr23/PulseRoom.git
   cd PulseRoom
   ```

2. **Set up backend environment variables** in `backend/.env`:

   ```env
   MONGODB_URI=your_mongodb_connection_string
   PORT=5001
   CLIENT_URL=http://localhost:3000

   CLERK_PUBLISHABLE_KEY=your_clerk_publishable_key
   CLERK_SECRET_KEY=your_clerk_secret_key

   CLOUDINARY_CLOUD_NAME=your_cloudinary_cloud_name
   CLOUDINARY_API_KEY=your_cloudinary_api_key
   CLOUDINARY_API_SECRET=your_cloudinary_api_secret

   ADMIN_EMAIL=your_email_for_admin_access
   ```

3. **Set up frontend environment variables** in `frontend/.env`:

   ```env
   VITE_CLERK_PUBLISHABLE_KEY=your_clerk_publishable_key
   VITE_API_URL=http://localhost:5001/api
   VITE_SOCKET_URL=http://localhost:5001
   ```

4. **Install dependencies and start both services:**

   ```sh
   npm install --prefix backend
   npm install --prefix frontend
   npm run dev --prefix backend
   npm run dev --prefix frontend
   ```

   The frontend runs at `http://localhost:3000` and connects to the backend at `http://localhost:5001`.

---

## Deployment

### Option 1: Docker + AWS EC2 + Nginx + SSL (Production)

PulseRoom is containerized with a multi-stage [`Dockerfile`](./Dockerfile) and [`.dockerignore`](./.dockerignore) that builds the React/Vite frontend and serves it through the Node.js/Express backend on port `5001` behind an **Nginx** reverse proxy with **Socket.IO WebSocket forwarding** and **Let's Encrypt SSL**.

* See [`cloud_hosting.md`](./cloud_hosting.md) for the complete step-by-step AWS EC2, Docker, Nginx, custom DNS, and Certbot SSL setup.

### Option 2: Render (PaaS)

PulseRoom is also deployed on [Render](https://render.com/) as two services:

* **Static Site:** Builds the Vite frontend from the `frontend` directory and publishes `frontend/dist`.
* **Web Service:** Runs the Express API and Socket.IO server from the `backend` directory.

### Static Site settings

```text
Root Directory: frontend
Build Command: npm install && npm run build
Publish Directory: dist
```

Set these frontend environment variables on Render:

```env
VITE_CLERK_PUBLISHABLE_KEY=your_clerk_publishable_key
VITE_API_URL=https://your-backend-service.onrender.com/api
VITE_SOCKET_URL=https://your-backend-service.onrender.com
```

Add a rewrite from `/*` to `/index.html` so React Router routes work on refresh.

### Web Service settings

```text
Root Directory: backend
Build Command: npm install
Start Command: npm start
```

Set the backend environment variables from the local setup, using the deployed frontend URL for:

```env
NODE_ENV=production
CLIENT_URL=https://pulseroom-2.onrender.com
```

The frontend API and Socket.IO URLs should point to the deployed backend service. Clerk redirect URLs and allowed origins should include the deployed frontend URL.

---

## License

Distributed under the ISC License.
