# TBO Project - Flaskr

## Run Locally

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
pip install -e ".[test]"
flask --app flaskr init-db
flask --app flaskr run
```

App runs at `http://127.0.0.1:5000`.

## Unit Tests

```bash
pytest
```

## Docker Build & Run

```bash
docker build -t tbo-project:local .
docker run --rm -p 5000:5000 tbo-project:local
```

## Security Scans (Manual)

**SCA - Trivy:**
```bash
docker run --rm -v "$PWD":/src aquasec/trivy:latest fs \
  --scanners vuln --severity HIGH,CRITICAL --exit-code 1 /src
```

**SAST - Semgrep:**
```bash
docker run --rm -v "$PWD":/src semgrep/semgrep:latest semgrep scan \
  --config p/python --config p/flask --config p/security-audit --error /src/flaskr
```

**DAST - OWASP ZAP** *(requires the app running on port `5000`)*:
```bash
docker run --rm --network host ghcr.io/zaproxy/zaproxy:stable \
  zap-baseline.py -t http://127.0.0.1:5000
```

## CI/CD Pipeline

The CI/CD pipeline is implemented using **GitHub Actions** in `.github/workflows/ci-cd.yml` for the Flaskr (Python/Flask) application, with built Docker images published to **Docker Hub (`docker.io`)**.

### Triggers

- `push` to any branch (`"**"`), including newly created branches
- `pull_request` targeting `main` (runs all verification jobs without pushing an image)
- `workflow_dispatch` (manual trigger)

### Pipeline Stages

Before any Docker image is built or published, four verification jobs run in parallel:

1. **Unit Tests (`unit-tests`)** - Sets up Python `3.12`, installs dependencies from `requirements.txt` and `pyproject.toml`, and runs `pytest -v`.
2. **SCA (`sca-trivy`)** - Scans project dependencies using `aquasec/trivy:latest` (`trivy fs --scanners vuln --severity HIGH,CRITICAL --exit-code 1`). Fails on `HIGH` or `CRITICAL` vulnerabilities.
3. **SAST (`sast-semgrep`)** - Performs static analysis on `flaskr/` using `semgrep/semgrep:latest` with the `p/python`, `p/flask`, and `p/security-audit` rulesets (`--error`). Fails on detected findings.
4. **DAST (`dast-zap`)** - Initializes the SQLite database, starts Flaskr with Gunicorn on `127.0.0.1:5000`, and runs an OWASP ZAP active scan (`zap-full-scan.py`) using rules defined in `.github/zap-rules.tsv`. High-severity active vulnerabilities (Reflected/Persistent XSS, SQL Injection, Server-Side Code Injection, OS Command Injection, SSTI, Path Traversal) fail the pipeline, while passive baseline alerts remain warnings (`-I`). The HTML report (`zap-report.html`) is always uploaded as the `zap-dast-report` artifact.

### Image Build, Tagging & Publishing (`build-and-push`)

- Runs **only if all four verification jobs succeed** (`needs: [unit-tests, sca-trivy, sast-semgrep, dast-zap]`) and only on `push` or `workflow_dispatch` events.
- Logs in to Docker Hub and runs `docker build` + `docker push` to `<DOCKERHUB_USERNAME>/tbo-project:<tag>`:
  - Pushes to `main` build and publish tag **`:latest`**.
  - Pushes to any other (or newly created) branch build and publish tag **`:beta`**.

### Repository & Secrets Configuration

- **GitHub Actions secrets** required for publishing images:
  - `DOCKERHUB_USERNAME` - Docker Hub username
  - `DOCKERHUB_TOKEN` - Docker Hub access token

## For Polish README refer to [docs/README_pl.md](docs/README_pl.md)