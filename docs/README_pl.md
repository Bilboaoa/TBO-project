# Projekt TBO - Flaskr

## Uruchomienie lokalne

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
pip install -e ".[test]"
flask --app flaskr init-db
flask --app flaskr run
```

Aplikacja działa pod adresem `http://127.0.0.1:5000`.

## Testy jednostkowe

```bash
pytest
```

## Budowanie i uruchomienie w Dockerze

```bash
docker build -t tbo-project:local .
docker run --rm -p 5000:5000 tbo-project:local
```

## Ręczne skany bezpieczeństwa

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

**DAST - OWASP ZAP** *(wymaga uruchomionej aplikacji na porcie `5000`)*:
```bash
docker run --rm --network host ghcr.io/zaproxy/zaproxy:stable \
  zap-baseline.py -t http://127.0.0.1:5000
```
