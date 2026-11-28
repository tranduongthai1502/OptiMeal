# OptiMeal backend

This Node.js API verifies Firebase Authentication ID tokens and calls Gemini on
the server. The Gemini API key must only be configured in this backend.

## Local setup

Requirements: Node.js 20 or newer, a Firebase service account for project
`opti-meal-7c233`, and a Gemini API key.

1. Copy `.env.example` to `.env` in this directory.
2. In Firebase Console, open **Project settings → Service accounts**, create a
   private key, and save the downloaded file as `service-account.json` here.
   This file is ignored by Git. Never commit or share it.
3. Set `GEMINI_API_KEY` in `backend/.env`.
4. Install dependencies and start the API:

   ```powershell
   npm install
   npm start
   ```

The health endpoint is `http://localhost:3000/health`. The authenticated
recipe endpoint is `POST /api/recipes`.

## Flutter connection

In the project root, set `RECIPE_API_BASE_URL=http://localhost:3000` in `.env`.
For the Android emulator use `http://10.0.2.2:3000`; on a physical phone use the
computer's LAN IP. For a deployed backend, use its HTTPS URL and configure
`ALLOWED_ORIGINS` in the backend environment for the web app's origin.

Each request requires a Firebase ID token. The backend limits each signed-in
user to five recipe requests per minute and never returns the Gemini API key.

## Deploying

Deploy the backend as a Node.js 20 service. Configure `FIREBASE_PROJECT_ID`,
`GEMINI_API_KEY`, and Firebase Admin credentials in the hosting provider's
secret/environment settings. Do not deploy `service-account.json` or `.env`.
