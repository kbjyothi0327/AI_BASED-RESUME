# AWS deployment

This repository is a monorepo with a FastAPI backend in `backend/` and a Vite/React frontend in `frontend/`.

## Application entry points

- Backend: `backend/app/main.py` (`app.main:app`), with routers under `backend/app/routers/`.
- Frontend: `frontend/src/main.jsx`, which mounts `frontend/src/App.jsx`.
- Backend dependencies: `backend/requirements.txt`.
- Frontend dependencies and scripts: `frontend/package.json` and `frontend/package-lock.json`.
- App Runner source configuration: `backend/apprunner.yaml`.
- Amplify Hosting monorepo build configuration: `amplify.yml`.

## Before deploying

1. Push this repository to a Git provider supported by the selected AWS service.
2. Create an Amazon RDS PostgreSQL database and an S3 bucket for persistent production data. Do not rely on the local SQLite database or `local_s3_storage` in an autoscaled service; those are development fallbacks and local container files are not durable.
3. Configure least-privilege IAM access for the backend runtime to the resume bucket (list, get, put, and delete objects). Grant CloudWatch or Bedrock permissions only if those integrations are enabled.
4. Put database credentials and any LLM API keys in AWS Secrets Manager or the service's secret-reference facility. Do not commit credentials or put secrets in frontend variables.
5. Configure exact HTTPS origins in the backend `CORS_ORIGINS` environment variable. Include the Amplify-assigned production origin and any custom frontend domain, comma-separated, with no paths or trailing slash. Production startup rejects wildcard, HTTP, and malformed origins.

The resume upload endpoint is `POST /api/resumes/upload` and accepts multipart files under the `files` field. PDF and DOCX parsing, ranking, and candidate filtering are provided by the existing API; create a job and upload resumes before calling `POST /api/jobs/{job_id}/rank`.

## Recommended deployment order

The Amplify domain is needed for backend CORS, while the App Runner URL is needed for the frontend API setting. Avoid that circular dependency with this order:

1. Create the Amplify app and run an initial frontend build with `VITE_API_BASE_URL` unset. The static UI will deploy, but backend-dependent features will not work yet.
2. Copy the Amplify HTTPS domain. Create App Runner with that exact domain configured in `CORS_ORIGINS`.
3. After App Runner provides its service URL, set `VITE_API_BASE_URL` in Amplify and redeploy the frontend.
4. Verify health, uploads, and ranking as described below.

## Backend: AWS App Runner

> **Availability:** AWS currently states that App Runner is closed to new customers. Existing App Runner customers can continue to create services. If your AWS account is not eligible, use a supported container service such as Amazon ECS Express Mode for the backend and keep Amplify Hosting for the frontend.

1. In App Runner, create a service from the repository and select the backend source directory `backend` (not the repository root).
2. Select the configuration file option and use `apprunner.yaml` from that source directory. It installs the backend dependencies at runtime and starts Uvicorn on `0.0.0.0:8080`.
3. Configure the service's runtime instance role with access to the S3 bucket and any enabled AWS integrations.
4. Add backend environment variables in the App Runner service configuration before deployment:
   - `APP_ENV=production`
   - `CORS_ORIGINS=https://<your-amplify-domain>,https://<your-custom-domain>` (omit the second origin if unused)
   - `DATABASE_URL=<RDS SQLAlchemy connection string>`
   - `RDS_SSL_MODE=require`
   - `S3_BUCKET_NAME=<resume-bucket>`
   - `AWS_REGION=<bucket-region>`
   - `CLOUDWATCH_ENABLED=true` only when the instance role has the required CloudWatch permissions
   - Optional `AI_PROVIDER`, model settings, and LLM credentials if using a hosted LLM provider
5. Store `DATABASE_URL` and LLM credentials as service secrets rather than plain-text repository values.
6. Deploy and wait for the service to become healthy. Record its HTTPS service URL; the API health check is `https://<service-url>/api/health`, and API docs are at `https://<service-url>/docs`.

The backend defaults to port `8080` and binds to `0.0.0.0`. App Runner's configured network port is also `8080`.

## Frontend: AWS Amplify Hosting

1. Create an Amplify Hosting app connected to this repository and branch.
2. When prompted that this is a monorepo, set the app root to `frontend`. Amplify uses the repository-root `amplify.yml`; it runs `npm ci` and `npm run build`, publishing `frontend/dist`.
3. For the initial bootstrap build, leave `VITE_API_BASE_URL` unset so Amplify assigns its HTTPS domain. The UI can be opened, but API features won't work until the backend is deployed.
4. After the App Runner service is deployed, set this Amplify production branch environment variable:
   - `VITE_API_BASE_URL=https://<your-app-runner-service-url>` (origin only; no `/api` suffix and no trailing slash)
5. Save the setting and trigger a new build. Vite embeds `VITE_API_BASE_URL` into the browser bundle at build time, so changing it requires rebuilding the frontend.
6. Copy the Amplify-assigned HTTPS domain into the backend's `CORS_ORIGINS`. If using a custom domain, add that exact HTTPS origin too, then redeploy/restart the backend.

`frontend/src/api/client.js` uses `VITE_API_BASE_URL` when it is set. When unset during local development, API calls remain relative and use the Vite `/api` proxy configured in `frontend/vite.config.js` to reach port `8080`.

## Deployment verification

After both services deploy:

1. Open `https://<app-runner-service-url>/api/health`; expect HTTP 200 and `"status": "ok"`.
2. Open `https://<app-runner-service-url>/docs` and verify the resume upload and job-ranking routes are listed.
3. Open the Amplify URL, verify the dashboard loads without a backend/CORS error, create a job, upload a sample PDF or DOCX, and run AI Ranking.
4. Confirm the candidate table shows extracted skills and scores. The status banner should report S3 and PostgreSQL as connected rather than local fallbacks.

## Local commands

PowerShell, from the repository root, using separate terminals. The backend commands explicitly select development mode so local HTTP CORS origins are allowed and no AWS services are required:

```powershell
Set-Location .\backend
py -3.12 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
$env:APP_ENV = "development"
$env:CORS_ORIGINS = "http://localhost:5173,http://127.0.0.1:5173"
$env:DATABASE_URL = ""
$env:CLOUDWATCH_ENABLED = "false"
$env:AI_PROVIDER = "local"
uvicorn app.main:app --reload --host 0.0.0.0 --port 8080
```

```powershell
Set-Location .\frontend
npm.cmd ci
npm.cmd run dev
```

The local Vite proxy targets `http://127.0.0.1:8080`; leave `VITE_API_BASE_URL` unset for local development.
