# Taskora

Taskora is an intelligent, mobile-first workspace for tasks, projects, notes, calendar scheduling, focus sessions, files, collaboration, and multi-provider AI assistance — built with React, TypeScript, Vite, Tailwind CSS, and Supabase.

## Features

- **Authentication & Onboarding**: Welcome, Sign In, Create Account, Email Verification, Password Reset, OAuth (Google / Apple), and First-Run Setup.
- **Dashboard**: Today's Focus progress ring, quick actions, Today task list, and Upcoming deadlines with customizable widget layout.
- **AI Inbox**: Text & Voice capture (Web Speech API + Groq Whisper transcription) and Extraction Review before saving tasks.
- **My Tasks & Projects**: List, Kanban Board, Calendar, and Gantt Timeline views; Task Detail with subtasks, reminders, files, comments, and recurring templates.
- **Calendar & Notes & Files**: Month/Week/Day/Agenda calendar views, Event & Task-block creation, rich Note editor with AI summary & Note-to-Task conversion, and encrypted Supabase Storage file management.
- **Modular Multi-Provider AI**: Supports free-tier providers (Google Gemini, Groq, OpenRouter, Mistral) and BYOK (Anthropic Claude, OpenAI ChatGPT, DeepSeek, Custom OpenAI-compatible) via server-side Supabase Edge Functions with AES-GCM encrypted key storage, connection testing, fallback routing, AI Action Approval, and audit logs.
- **Focus & Analytics**: Pomodoro, Custom, and Stopwatch timer synced to task time tracking, Focus History, and Analytics charts computed from stored data.
- **Collaboration & Personalization**: Shared workspaces, role-based access (Owner, Editor, Viewer, Guest), invitations, activity feed, notifications, integrations, Dark/Light/System themes, full CSS token customization, and PWA support.

## Tech Stack

- **Frontend**: React 18, TypeScript, Vite, Tailwind CSS, React Router, Vite PWA
- **Backend**: Supabase (PostgreSQL, Row Level Security, Auth, Storage, Edge Functions)
- **Deployment**: Vercel

## Local Setup

1. **Install dependencies**:
   ```bash
   npm install
   ```

2. **Configure environment variables**:
   Copy `.env.example` to `.env.local` and fill in your Supabase project details:
   ```env
   VITE_SUPABASE_URL=https://your-project-ref.supabase.co
   VITE_SUPABASE_ANON_KEY=your-supabase-anon-key
   ```

3. **Set up Supabase Database & Storage**:
   Apply the migrations in `supabase/migrations/` in order (`0001_core_schema.sql`, `0002_ai_and_personalization.sql`, `0003_rls_and_storage.sql`) via the Supabase Dashboard SQL Editor or Supabase CLI:
   ```bash
   supabase db push
   ```

4. **Deploy Supabase Edge Functions & Secrets**:
   ```bash
   supabase secrets set TASKORA_ENCRYPTION_KEY="your-random-32-char-secret"
   # Optional free-tier server-side keys for Taskora Default AI:
   supabase secrets set GEMINI_API_KEY="your-gemini-key"
   supabase secrets set GROQ_API_KEY="your-groq-key"
   supabase secrets set OPENROUTER_API_KEY="your-openrouter-key"
   supabase secrets set MISTRAL_API_KEY="your-mistral-key"

   supabase functions deploy ai-connect
   supabase functions deploy ai-gateway
   supabase functions deploy ai-execute-action
   supabase functions deploy account-manage
   ```

5. **Run locally**:
   ```bash
   npm run dev
   ```

6. **Run tests & production build**:
   ```bash
   npm test
   npm run build
   ```

## Vercel Deployment

1. Push this repository to GitHub.
2. Import the repository into [Vercel](https://vercel.com).
3. Configure `VITE_SUPABASE_URL` and `VITE_SUPABASE_ANON_KEY` in Vercel Project Settings -> Environment Variables (Production & Preview).
4. `vercel.json` is pre-configured with SPA rewrites so client routes work on refresh, plus PWA headers.
