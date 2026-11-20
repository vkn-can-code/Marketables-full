# 🎓 The Marketable Store — Full-Stack Educational & Streaming Platform

[![React](https://img.shields.io/badge/React-19-61DAFB?logo=react&logoColor=black)](https://react.dev/)
[![Node.js](https://img.shields.io/badge/Node.js-18%2B-339933?logo=nodedotjs&logoColor=white)](https://nodejs.org/)
[![TypeScript](https://img.shields.io/badge/TypeScript-5%2B-3178C6?logo=typescript&logoColor=white)](https://www.typescriptlang.org/)
[![Prisma](https://img.shields.io/badge/Prisma-ORM-2D3748?logo=prisma&logoColor=white)](https://www.prisma.io/)
[![Flutter](https://img.shields.io/badge/Flutter-Cross--Platform-02569B?logo=flutter&logoColor=white)](https://flutter.dev/)
[![Tailwind CSS](https://img.shields.io/badge/Tailwind-CSS-38B2AC?logo=tailwind-css&logoColor=white)](https://tailwindcss.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

An enterprise-grade, omnichannel e-learning and secure video education ecosystem comprising a **Node.js/TypeScript Express backend** with **Prisma ORM**, an **interactive React 19 administrative and student web portal**, and a **cross-platform Flutter mobile application**. 

Equipped with **AI Biometric Face Verification** (CompreFace), **Single-Device Lockout & Hardware Fingerprinting**, **dynamic drag-and-drop course video sequencing**, **live screen time analytics**, and **program subscription management**.

---

## 🎬 Sneak Peek

![Marketables Platform Demo](docs/sneak-peek.gif)

---

## 🌟 Key Features

### 🛡️ Biometric Security & Device Integrity
- **👤 AI Face Recognition & Verification**: Integrates with CompreFace to enforce biometric facial enrollment and instant identity checks, eliminating credential sharing and proxy attendance.
- **📱 Single-Device Lockout**: Enforces a strict one-active-device security policy through hardware device fingerprinting and automated device transfer authorization logs.
- **⏱️ Live Screen Time & Engagement Tracking**: Real-time recording of daily and weekly screen time, session counts, and video completion percentages.

### 📚 Course & Curriculum Management
- **🔄 Dynamic Drag-and-Drop Sequencing**: Rearrange modules and videos dynamically with auto-date scheduling that instantly syncs across the student web and mobile interfaces.
- **🎥 Multi-Source Video Delivery**: Secure playback support for Cloudflare Stream and embedded providers with custom bookmarks and playback resumption.
- **👁️ Visibility & Access Toggles**: Publish, unpublish, hide, and schedule video releases with free teaser previews for prospective learners.

### 👥 Administrative Command Center
- **📊 Real-time Metric Overview**: Visualized statistics for total user base, active premium subscribers, revenue trends (INR), and recent upgrades.
- **🔍 Advanced User Directory**: AJAX pagination, server-side filtering, role assignment (`SUPERADMIN`, `ADMIN`, `STUDENT`), and one-click account suspension.
- **💳 Subscription & Reactivations**: Manage student enrollments, plan expiries, manual administrative extensions, and Razorpay payment history.

### 📱 Omnichannel Mobile Learning (Flutter)
- Cross-platform support for iOS, Android, macOS, Windows, Linux, and Web.
- Native mobile video player with chapter navigation, bookmarking, and offline persistence.
- Biometric verification and OTP login flows built for low-latency authentication.

---

## 🏗️ System Architecture

```mermaid
flowchart TD
    subgraph Clients["Clients"]
        W["React 19 Web App (Vite + Tailwind)"]
        M["Flutter Mobile App (iOS / Android / Web)"]
    end

    subgraph Gateway["API & Reverse Proxy"]
        N["Nginx / Cloudflare"]
        GW["Express 5 / TypeScript API Server"]
    end

    subgraph Security["Security & Identity"]
        AUTH["JWT & Helmet Protection"]
        DEV["Device Lockout & Transfer Logs"]
        FACE["CompreFace AI Biometric Service"]
    end

    subgraph Storage["Data & Media"]
        DB[("PostgreSQL / Supabase via Prisma")]
        CFS["Cloudflare Stream / Media Storage"]
    end

    W --> N
    M --> N
    N --> GW
    GW --> AUTH
    AUTH --> DEV
    GW --> FACE
    GW --> DB
    W -.-> CFS
    M -.-> CFS
```

---

## 📂 Repository Layout

```plaintext
Marketables-full/
├── backend-node/               # Express + TypeScript + Prisma Backend
│   ├── src/
│   │   ├── routes/             # Auth, User, Admin, Content, Device endpoints
│   │   ├── services/           # Face recognition (CompreFace), Login limits
│   │   ├── middleware/         # JWT auth, Rate limiting, AppCheck
│   │   └── index.ts            # Server entrypoint
│   ├── prisma/
│   │   └── schema.prisma       # Database models (User, Device, Program, Video, etc.)
│   └── .env.example            # Backend environment configuration
│
├── web-react/                  # React 19 + TypeScript + Vite Admin & Student Web App
│   ├── src/
│   │   ├── pages/admin/        # Overview, Content Management, User Management
│   │   ├── pages/student/      # Student Dashboard, Course View, Video Player
│   │   ├── components/         # FaceScanner, Navigation, Modals
│   │   └── services/           # Typed API Client & Axios Interceptors
│   └── .env.example            # Web frontend environment configuration
│
├── mobile_flutter/             # Flutter Multi-platform Mobile Client
│   ├── lib/
│   │   ├── screens/            # Login, Video Player, Courses, Dashboard
│   │   ├── services/           # Auth, API client, Biometric services
│   │   └── providers/          # App state management
│   └── pubspec.yaml            # Flutter dependencies
│
└── docs/
    └── sneak-peek.gif          # Application walkthrough demo
```

---

## 🚀 Getting Started

### Prerequisites

- **Node.js**: v18.x or v20.x+
- **npm** or **yarn**
- **PostgreSQL**: Local database or cloud provider (e.g., Supabase / Neon)
- **Flutter SDK**: (Optional, if running the mobile application)

---

### 1. Backend Setup (`backend-node`)

1. Navigate to the backend directory:
   ```bash
   cd backend-node
   ```
2. Install dependencies:
   ```bash
   npm install
   ```
3. Configure your environment variables:
   ```bash
   cp .env.example .env
   # Update DATABASE_URL, JWT_SECRET, and COMPREFACE_URL in .env
   ```
4. Run database migrations & generate the Prisma client:
   ```bash
   npx prisma generate
   npx prisma db push
   ```
5. Start the development server:
   ```bash
   npm run dev
   ```
   The backend API will run at `http://localhost:3001`.

---

### 2. Web Frontend Setup (`web-react`)

1. Navigate to the web frontend directory:
   ```bash
   cd web-react
   ```
2. Install dependencies:
   ```bash
   npm install
   ```
3. Configure frontend environment variables:
   ```bash
   cp .env.example .env
   ```
4. Start the Vite development server:
   ```bash
   npm run dev
   ```
   The web application will open at `http://localhost:5173`.

---

### 3. Mobile Application Setup (`mobile_flutter`)

1. Navigate to the Flutter directory:
   ```bash
   cd mobile_flutter
   ```
2. Install Flutter packages:
   ```bash
   flutter pub get
   ```
3. Run on your target device or browser:
   ```bash
   flutter run -d chrome  # For Web
   # or
   flutter run            # For connected Android/iOS device
   ```

---

## 🔐 Security Best Practices

- **Strict Environment Isolation**: All sensitive server credentials, API tokens, database connection strings, and biometric endpoints are governed via environment variables.
- **Biometric Fraud Prevention**: Re-verifies facial traits before issuing elevated tokens or releasing high-value learning content.
- **Hardware Lockout**: Restricts session hijacking by ensuring active tokens match registered device IDs.

---

## 👤 Author

**Vivek K Nair**
- GitHub: [@vkn-can-code](https://github.com/vkn-can-code)
- Portfolio: [github.com/vkn-can-code](https://github.com/vkn-can-code)

---

## 📄 License

This repository is distributed under the [MIT License](LICENSE).
