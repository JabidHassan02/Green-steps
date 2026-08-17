# 🌱 GreenSteps — Smart Eco-Tracker & Gamified Sustainability Platform

<div align="center">

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Supabase](https://img.shields.io/badge/Supabase-Backend%20%26%20Realtime-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)](https://supabase.com)
[![Google Maps](https://img.shields.io/badge/Google%20Maps-Geolocator-4285F4?style=for-the-badge&logo=googlemaps&logoColor=white)](https://developers.google.com/maps)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg?style=for-the-badge)](https://opensource.org/licenses/MIT)

<p align="center">
  <strong>Empowering individuals to measure, reduce, and gamify their carbon footprint through daily habits, community action, and real-time sustainability mapping.</strong>
</p>

[Key Features](#-key-features) •
[Tech Stack](#-tech-stack) •
[System Architecture](#-system-architecture) •
[Database Schema](#-database--supabase-setup) •
[Getting Started](#-getting-started) •
[Screenshots & Tour](#-screens--features-tour) •
[License](#-license)

</div>

---

## 📖 Overview

**GreenSteps** is a modern, cross-platform mobile application designed to turn climate action from an overwhelming concept into measurable, fun, daily routines. Built with **Flutter** and powered by **Supabase**, GreenSteps combines scientific carbon accounting, habit-forming gamification, crowd-sourced recycling map intelligence, and real-time community engagement.

Whether you are tracking the footprint of your daily commute, taking on zero-waste challenges, earning prestigious badges, finding local recycling centers, or connecting with eco-minded changemakers, GreenSteps provides the complete toolkit to live sustainably.

---

## ✨ Key Features

### 📉 1. Scientific Carbon Footprint Tracking & Calculator
* **Multi-Modal Carbon Estimation**: Accurately calculates CO₂ equivalent emissions ($kg\ CO_2e$) across three primary daily categories:
  * 🚗 **Transport**: Differentiates between Car (with custom passenger occupancy divisor), Public Bus, Passenger Train, Biking, and Walking using standardized DEFRA/EIA emission factors.
  * ⚡ **Household Electricity**: Dynamically computes grid emissions from $kWh$ power consumption.
  * 🥗 **Dietary Choices**: Calculates footprint impact across Vegan, Vegetarian, Poultry/Chicken, Mixed, and Beef-heavy diets based on global life-cycle assessment models.
* **Carbon Logs History**: Chronological log repository displaying categorized metrics, custom notes, and aggregate footprint totals.

---

### 🎯 2. Eco-Goals & Daily Challenges Engine
* **Catalog-Driven Activity Presets**: Daily and milestone challenges (e.g., *Bike to work*, *Zero single-use plastics*, *Turn off standby devices*, *Plant a tree*).
* **Challenge Management**: Accept challenges, track them in your personalized active list, and verify completion.
* **Smart Refresh Logic**: Automatically manages one-time achievements vs. recurring daily challenges to keep users engaged every morning.

---

### 🏆 3. Gamification, Tiered Badges & Leaderboards
* **Point Ledger System**: Verifiable, append-only points ledger rewarding verified completions and sustainable actions.
* **Multi-Tier Badge Progression**:
  * 🥉 **Bronze**: 50 Points
  * 🥈 **Silver**: 150 Points
  * 🥇 **Gold**: 300 Points
  * 💠 **Platinum**: 600 Points
  * 👑 **Diamond**: 1,000 Points
* **Real-time Global Leaderboard**: High-performance Postgres RPC function ranking top eco-heroes worldwide with live avatar and name enrichment.

---

### 📊 4. Advanced Data Visualization & Analytics (`fl_chart`)
* **7-Day Weekly Breakdown**: High-resolution bar charts depicting daily emission spikes and reduction progress.
* **12-Month Trendline Spline**: Smooth bezier curve illustrating monthly footprint trends over the past year.
* **Annual Histogram**: Comparative monthly emissions distribution for macro-level impact analysis.

---

### 🗺️ 5. Crowd-Sourced Recycling Map (Google Maps & Geolocator)
* **Real-Time Spot Discovery**: Interactive map interface identifying verified recycling drop-offs, e-waste collectors, and compost spots.
* **Interactive Map Pinning**: Tap directly on the map to extract precise coordinates or enter exact GPS positions.
* **Instant Postgres Sync**: New locations populate immediately across all user devices via Supabase Realtime Channels.
* **My Location & Country Jump**: Instant camera recalibration to user GPS location or nationwide overview.

---

### 💬 6. Live Eco-Community Feed & Image Sharing
* **Real-Time Public Forum**: Chat room powered by Supabase Realtime change data capture (CDC) with resilient polling fallback.
* **Photo Proof Uploads**: Integrated image picking and upload pipeline to Supabase Cloud Storage buckets (`chat-uploads`).
* **Message Moderation**: Intuitive swipe-to-delete functionality for author message removal.

---

### 🔐 7. Secure Authentication & Profile Sync
* **Supabase Authentication**: Seamless Sign-Up, Sign-In, and Session persistence.
* **Live Profile Sync**: Bi-directional listener keeping user full name, avatars, and metadata synchronized in real time.

---

## 🛠 Tech Stack

| Domain | Technology / Package | Purpose |
| :--- | :--- | :--- |
| **Framework** | [Flutter](https://flutter.dev) (v3.x / Dart v3.x) | High-performance cross-platform UI engine |
| **Backend & Auth** | [Supabase Flutter](https://pub.dev/packages/supabase_flutter) (`^2.10.0`) | Auth, PostgreSQL Database, Realtime, & Storage |
| **Mapping & GPS** | [Google Maps Flutter](https://pub.dev/packages/google_maps_flutter) (`^2.7.0`) | Map tiles, custom markers, camera animations |
| **Geolocation** | [Geolocator](https://pub.dev/packages/geolocator) (`^10.1.0`) | Device GPS position & location permission handler |
| **Data Visualization**| [fl_chart](https://pub.dev/packages/fl_chart) (`^1.1.0`) | Interactive Bar Charts, Line Charts, & Histograms |
| **Media & Storage** | [Image Picker](https://pub.dev/packages/image_picker) | Camera & gallery photo selection |
| **Vector Graphics** | [flutter_svg](https://pub.dev/packages/flutter_svg) (`^2.0.10+1`) | Scalable vector illustrations and icons |
| **Design System** | Material Design 3 | Harmonious natural green palette & typography |

---

## 📐 System Architecture

```mermaid
graph TD
    User([📱 Mobile User]) --> UI[Flutter Material 3 UI Layer]
    
    subgraph Frontend [Flutter Application]
        UI --> AuthGate[Auth Gate & Splash]
        UI --> Dashboard[Eco Dashboard]
        UI --> CarbonTracker[Carbon Calculator & History]
        UI --> Gamification[Goals, Challenges & Rewards]
        UI --> Charts[fl_chart Analytics Engine]
        UI --> MapView[Google Maps & Geolocator]
        UI --> Community[Realtime Community Feed]
        
        CarbonTracker --> CarbonSvc[Carbon Service]
        Gamification --> GameSvc[Gamification Service]
        MapView --> MapSvc[Map Service]
        Community --> AuthSvc[Auth & Storage Service]
    end
    
    subgraph Backend [Supabase Cloud Infrastructure]
        AuthSvc --> SupaAuth[Supabase Auth]
        CarbonSvc --> PostgresDB[(PostgreSQL Database)]
        GameSvc --> PostgresDB
        MapSvc --> PostgresDB
        Community --> StorageBucket[Supabase Cloud Storage]
        
        PostgresDB --> RealtimeChannels[Supabase Realtime Engine CDC]
        RealtimeChannels -.->|Live Stream| Community
        RealtimeChannels -.->|Live Stream| MapView
        RealtimeChannels -.->|Live Stream| Dashboard
    end
```

---

## 📁 Folder & Project Structure

```
final_project/
├── android/                 # Android native project files & Manifest
├── assets/                  # Icons, graphics, and static assets
│   └── icon.png
├── ios/                     # iOS native workspace & Info.plist
├── lib/
│   ├── main.dart            # App entrypoint, Supabase init & Route table
│   ├── pages/               # Application Screens
│   │   ├── auth_gate.dart          # Session listener & routing gate
│   │   ├── carbon_history_page.dart# Historical carbon logs breakdown
│   │   ├── carbon_page.dart        # Carbon footprint calculator
│   │   ├── charts_page.dart        # fl_chart graphical analytics (Week/Month/Year)
│   │   ├── community_feed_page.dart# Real-time community chat & photo uploads
│   │   ├── dashboard_page.dart     # Main interactive hub & eco summary
│   │   ├── eco_goals_page.dart     # Preset & user-selected eco goals
│   │   ├── leaderboard_page.dart   # Top 10 global eco-hero leaderboard
│   │   ├── login_page.dart         # User authentication sign-in
│   │   ├── profile_page.dart       # User profile management
│   │   ├── recycling_map_page.dart # Google Maps recycling locator
│   │   ├── register_page.dart      # New account registration
│   │   ├── rewards_page.dart       # Badge progression & points breakdown
│   │   ├── splash_page.dart        # Animated splash screen
│   │   └── tips_challenges_page.dart# Daily tips & eco-challenge center
│   └── services/            # Core Business Logic & Supabase API Handlers
│       ├── auth_service.dart       # Auth session & profile sync
│       ├── carbon_service.dart     # Emission coefficient formulas & logger
│       ├── gamification_service.dart# Points ledger, badges, & RPC leaderboard
│       └── map_service.dart        # Recycling marker CRUD & Realtime stream
├── pubspec.yaml             # Dependencies & metadata configuration
└── README.md                # Project documentation
```

---

## 🗄 Database & Supabase Setup

GreenSteps uses a PostgreSQL schema with Row Level Security (RLS) and Realtime replication. Execute the following SQL script in your Supabase SQL Editor:

```sql
-- 1. PROFILES TABLE
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID REFERENCES auth.users ON DELETE CASCADE PRIMARY KEY,
  full_name TEXT,
  avatar_url TEXT,
  updated_at TIMESTAMPTZ DEFAULT now()
);

-- 2. CARBON LOGS TABLE
CREATE TABLE IF NOT EXISTS public.carbon_logs (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID REFERENCES auth.users ON DELETE CASCADE NOT NULL,
  log_date DATE NOT NULL DEFAULT CURRENT_DATE,
  transport_mode TEXT DEFAULT 'none',
  transport_distance_km NUMERIC DEFAULT 0,
  car_occupancy NUMERIC DEFAULT 1,
  electricity_kwh NUMERIC DEFAULT 0,
  diet_type TEXT DEFAULT 'mixed',
  total_kg_co2e NUMERIC NOT NULL,
  notes TEXT,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- 3. GAMIFICATION & CATALOGS
CREATE TABLE IF NOT EXISTS public.challenges_catalog (
  id SERIAL PRIMARY KEY,
  title TEXT NOT NULL,
  points INT NOT NULL DEFAULT 10,
  kind TEXT NOT NULL DEFAULT 'daily', -- 'daily' | 'one_time'
  active BOOLEAN DEFAULT true
);

CREATE TABLE IF NOT EXISTS public.user_challenges (
  user_id UUID REFERENCES auth.users ON DELETE CASCADE,
  challenge_id INT REFERENCES public.challenges_catalog ON DELETE CASCADE,
  status TEXT DEFAULT 'accepted',
  accepted_at TIMESTAMPTZ DEFAULT now(),
  PRIMARY KEY (user_id, challenge_id)
);

CREATE TABLE IF NOT EXISTS public.daily_challenge_completions (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID REFERENCES auth.users ON DELETE CASCADE,
  challenge_id INT REFERENCES public.challenges_catalog ON DELETE CASCADE,
  completed_on DATE DEFAULT CURRENT_DATE,
  UNIQUE(user_id, challenge_id, completed_on)
);

CREATE TABLE IF NOT EXISTS public.one_time_challenge_completions (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID REFERENCES auth.users ON DELETE CASCADE,
  challenge_id INT REFERENCES public.challenges_catalog ON DELETE CASCADE,
  completed_at TIMESTAMPTZ DEFAULT now(),
  UNIQUE(user_id, challenge_id)
);

-- 4. GOALS CATALOG
CREATE TABLE IF NOT EXISTS public.goals_catalog (
  id SERIAL PRIMARY KEY,
  title TEXT NOT NULL,
  points INT NOT NULL DEFAULT 20,
  kind TEXT NOT NULL DEFAULT 'daily',
  active BOOLEAN DEFAULT true
);

CREATE TABLE IF NOT EXISTS public.user_goals (
  user_id UUID REFERENCES auth.users ON DELETE CASCADE,
  goal_id INT REFERENCES public.goals_catalog ON DELETE CASCADE,
  status TEXT DEFAULT 'accepted',
  accepted_at TIMESTAMPTZ DEFAULT now(),
  PRIMARY KEY (user_id, goal_id)
);

CREATE TABLE IF NOT EXISTS public.daily_goal_completions (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID REFERENCES auth.users ON DELETE CASCADE,
  goal_id INT REFERENCES public.goals_catalog ON DELETE CASCADE,
  completed_on DATE DEFAULT CURRENT_DATE,
  UNIQUE(user_id, goal_id, completed_on)
);

CREATE TABLE IF NOT EXISTS public.one_time_goal_completions (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID REFERENCES auth.users ON DELETE CASCADE,
  goal_id INT REFERENCES public.goals_catalog ON DELETE CASCADE,
  completed_at TIMESTAMPTZ DEFAULT now(),
  UNIQUE(user_id, goal_id)
);

-- 5. POINTS LEDGER
CREATE TABLE IF NOT EXISTS public.points_ledger (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID REFERENCES auth.users ON DELETE CASCADE NOT NULL,
  source TEXT NOT NULL, -- 'challenge', 'goal', 'redemption', 'manual'
  source_id INT,
  points INT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- 6. RECYCLING MAP LOCATIONS
CREATE TABLE IF NOT EXISTS public.recycle_locations (
  id BIGSERIAL PRIMARY KEY,
  name TEXT NOT NULL,
  lat DOUBLE PRECISION NOT NULL,
  lng DOUBLE PRECISION NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- 7. COMMUNITY CHAT MESSAGES
CREATE TABLE IF NOT EXISTS public.chat_messages (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID REFERENCES auth.users ON DELETE CASCADE NOT NULL,
  sender_name TEXT NOT NULL,
  content TEXT,
  image_url TEXT,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- 8. LEADERBOARD RPC FUNCTION
CREATE OR REPLACE FUNCTION public.leaderboard_top10()
RETURNS TABLE (user_id UUID, total_points BIGINT)
LANGUAGE sql
AS $$
  SELECT user_id, COALESCE(SUM(points), 0)::BIGINT AS total_points
  FROM public.points_ledger
  GROUP BY user_id
  ORDER BY total_points DESC
  LIMIT 10;
$$;

-- Enable Realtime Replication on tables:
ALTER PUBLICATION supabase_realtime ADD TABLE public.profiles;
ALTER PUBLICATION supabase_realtime ADD TABLE public.chat_messages;
ALTER PUBLICATION supabase_realtime ADD TABLE public.recycle_locations;
```

---

## 🚀 Getting Started

### Prerequisites
* [Flutter SDK](https://docs.flutter.dev/get-started/install) (version `>= 3.8.1`)
* [Dart SDK](https://dart.dev/get-dart)
* Android Studio / VS Code with Flutter extensions
* A [Supabase](https://supabase.com) Project
* A [Google Cloud Console](https://console.cloud.google.com/) API Key with Maps SDK for Android/iOS enabled

---

### 1. Clone the Repository
```bash
git clone https://github.com/JabidHassan02/Green-steps.git
cd Green-steps
```

### 2. Install Dependencies
```bash
flutter pub get
```

### 3. Configure API Credentials

#### 🌐 Supabase Configuration
Open `lib/main.dart` and configure your project credentials:
```dart
await Supabase.initialize(
  url: 'YOUR_SUPABASE_URL',
  anonKey: 'YOUR_SUPABASE_ANON_KEY',
);
```

#### 🗺️ Google Maps API Key
* **Android**: Open `android/app/src/main/AndroidManifest.xml` and insert inside `<application>`:
```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="YOUR_GOOGLE_MAPS_API_KEY"/>
```

### 4. Run the Application
Connect a physical device or start an emulator, then execute:
```bash
flutter run
```

---

## 📱 Screens & Features Tour

| 🌿 Eco Dashboard | 📉 Carbon Calculator | 📊 Analytics & Charts |
| :---: | :---: | :---: |
| High-level eco metrics, quick navigation cards, and welcome status | Dynamic multi-category footprint calculator with instant CO₂ results | Weekly bar charts, 12-month bezier trends, & yearly distribution |

| 🗺️ Recycling Map | 🎯 Goals & Challenges | 🏆 Rewards & Leaderboard |
| :---: | :---: | :---: |
| Interactive Google Maps spot locator with crowd-sourced submission | Daily & milestone green challenges with one-tap completion | 5-tier badge progression tracking & global top 10 leaderboard |

---

## 🤝 Contributing

Contributions make the open-source community an inspiring place to learn and build. Any contributions you make are **greatly appreciated**!

1. Fork the Project
2. Create your Feature Branch (`git checkout -b feature/AmazingFeature`)
3. Commit your Changes (`git commit -m 'feat: Add some AmazingFeature'`)
4. Push to the Branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

---

## 📄 License

Distributed under the **MIT License**. See `LICENSE` for more information.

---

## 👨‍💻 Author

**Jabid Hassan Khan**
* GitHub: [@JabidHassan02](https://github.com/JabidHassan02)
* Portfolio: [jabidhassan.vercel.app](https://jabidhassan.vercel.app)
* Email: [jabidreadom92@gmail.com](mailto:jabidreadom92@gmail.com)

<div align="center">
  <sub>Built with 💚 for a cleaner, greener tomorrow.</sub>
</div>
