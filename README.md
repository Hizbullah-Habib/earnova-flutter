# Earnova — Earn While Studying

A role-based student freelancing marketplace built with **Flutter** and **Firebase** (Android & Web), enabling university students to discover skill-matched micro-projects, submit deliverables, and work within an escrow-managed workflow.

## Core Features
- **Role-Based Access Control (RBAC):** Dedicated interfaces for **Students**, **Clients**, and **Admins**.
- **Offline Skill-Matching Engine:** Deterministic local scoring logic that evaluates student skills against project requirements with zero API latency.
- **Profile & Portfolio Management:** Editable student profile (`University & Program`, `Skills`, `Resume / Portfolio Link`) persisted in Cloud Firestore.
- **Subscription Tiers:** Built-in `Free` and `Pro` (`PKR 499/month`) membership management.
- **Admin Control Center:** 4-tab moderation dashboard (**Overview**, **Listings**, **Users**, **Escrow**) for managing user roles, account statuses, subscriptions, and escrow workflows.

## Architecture (MVVM-Style)
- **Model:** Strongly-typed Dart entities for users, listings, proposals, deliverables, and payment records.
- **View:** Reactive Flutter screens and bottom sheets across Student, Client, and Admin workflows.
- **ViewModel / State Layer:** Coordinates loading/error states, role synchronization, CRUD actions, and local skill-matching logic.
- **Data & Services:** Firebase Authentication, Cloud Firestore, and deterministic matching utilities.

## Roadmap
- Automated payment gateway webhooks (JazzCash, EasyPaisa, Cards)
- Real-time in-app messaging and push notifications
- Post-project ratings, reviews, and dispute resolution
- Self-service account deletion and hardened production security rules
