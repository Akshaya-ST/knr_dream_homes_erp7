# KNR Dream Homes ERP – Production Deployment Preparation

## Security prerequisites

- Use a managed PostgreSQL database with TLS and automated backups.
- Set every value in the private deployment environment; do not commit a real .env file.
- Generate a unique JWT_SECRET (at least 32 random characters) and store it in the hosting provider's secret manager.
- Set CORS_ALLOWED_ORIGINS to the exact HTTPS frontend origin(s), comma-separated. Do not use *.
- Production profile disables demo OTP and demo seed passwords.
- Configure a real mail provider for OTP delivery.
- Persist /app/uploads on durable private storage. Container-local files are lost when a container is replaced.
- Terminate HTTPS at the hosting platform or a trusted reverse proxy.
- Run database migrations as a controlled release step before deploying application code. Back up the database first.

## Backend container

Build from repository root:

```sh
docker build -f backend-java/Dockerfile -t knr-erp-backend .
```

Run with the production environment variables configured by the hosting platform and a persistent upload volume:

```sh
docker run --env-file .env -p 5000:5000 -v knr-erp-uploads:/app/uploads knr-erp-backend
```

Health endpoint: `/api/health`.

## Flutter Web container

Build from repository root, replacing the URL with the deployed HTTPS API base URL:

```sh
docker build -f app/Dockerfile --build-arg API_BASE_URL=https://YOUR_API_DOMAIN/api -t knr-erp-web .
```

Run:

```sh
docker run -p 8080:80 knr-erp-web
```

The Nginx configuration supports Flutter Web client-side route fallback.

## Release validation checklist

1. Confirm the production database backup and restore procedure.
2. Apply all pending SQL migrations once, in order.
3. Confirm the backend starts with SPRING_PROFILES_ACTIVE=prod.
4. Confirm /api/health reports database connectivity (the endpoint should be enhanced to perform a real DB check before relying on it for readiness).
5. Confirm OTP delivery using the configured mail provider.
6. Verify CORS rejects unknown origins.
7. Verify login, token expiry, role permissions and project-level access.
8. Upload and download a document, then restart the container and verify it remains available.
9. Run Maven tests and Flutter analysis/tests in CI.
10. Run end-to-end smoke tests for each role before public release.

Do not deploy publicly until the release checklist passes. This repository change prepares container builds and safer configuration; it does not itself provision hosting, a database, DNS, TLS certificates or durable file storage.
