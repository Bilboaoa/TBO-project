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

## Proces CI/CD

Proces CI/CD został zaimplementowany przy użyciu **GitHub Actions** w pliku `.github/workflows/ci-cd.yml` dla aplikacji Flaskr (Python/Flask), a zbudowane obrazy Docker są publikowane w rejestrze **Docker Hub (`docker.io`)**.

### Wyzwalacze

- `push` na dowolną gałąź (`"**"`), w tym nowo utworzone gałęzie
- `pull_request` skierowany do gałęzi `main` (uruchamia wszystkie testy bez publikacji obrazu)
- `workflow_dispatch` (uruchomienie ręczne)

### Etapy procesu

Przed zbudowaniem i wypchnięciem jakiejkolwiek wersji obrazu uruchamiane są równolegle cztery zadania weryfikacyjne:

1. **Testy jednostkowe (`unit-tests`)** - Konfiguruje Pythona `3.12`, instaluje zależności z `requirements.txt` oraz `pyproject.toml` i uruchamia `pytest -v`.
2. **Testy SCA (`sca-trivy`)** - Skanuje zależności projektu narzędziem `aquasec/trivy:latest` (`trivy fs --scanners vuln --severity HIGH,CRITICAL --exit-code 1`). Kończy się błędem w przypadku wykrycia podatności o poziomie `HIGH` lub `CRITICAL`.
3. **Testy SAST (`sast-semgrep`)** - Wykonuje analizę statyczną kodu w katalogu `flaskr/` za pomocą `semgrep/semgrep:latest` z zestawami reguł `p/python`, `p/flask` oraz `p/security-audit` (`--error`). Kończy się błędem przy wykryciu problemów bezpieczeństwa.
4. **Testy DAST (`dast-zap`)** - Inicjalizuje bazę SQLite, uruchamia aplikację Flaskr pod serwerem Gunicorn na `127.0.0.1:5000`, a następnie wykonuje aktywny skan OWASP ZAP (`zap-full-scan.py`) z regułami z pliku `.github/zap-rules.tsv`. Wykrycie poważnych aktywnych podatności (Reflected/Persistent XSS, SQL Injection, Server-Side Code Injection, OS Command Injection, SSTI, Path Traversal) kończy zadanie błędem, natomiast pasywne alerty bazowe pozostają ostrzeżeniami (`-I`). Raport HTML (`zap-report.html`) jest zapisywany jako artefakt `zap-dast-report`.

### Budowanie, tagowanie i publikacja obrazu

- Uruchamiane **wyłącznie po pomyślnym przejściu wszystkich czterech zadań testowych** (`needs: [unit-tests, sca-trivy, sast-semgrep, dast-zap]`) oraz tylko dla zdarzeń `push` i `workflow_dispatch`.
- Loguje się do Docker Hub i wykonuje `docker build` oraz `docker push` obrazu `<DOCKERHUB_USERNAME>/tbo-project:<tag>`:
  - Wypchnięcie zmian na gałąź `main` buduje i publikuje obraz z tagiem **`:latest`**.
  - Wypchnięcie zmian na dowolną inną (lub nowo utworzoną) gałąź buduje i publikuje obraz z tagiem **`:beta`**.

### Konfiguracja repozytorium i sekretów

- **Sekrety GitHub Actions** wymagane do publikacji obrazów:
  - `DOCKERHUB_USERNAME` - nazwa użytkownika Docker Hub
  - `DOCKERHUB_TOKEN` - token dostępowy Docker Hub
