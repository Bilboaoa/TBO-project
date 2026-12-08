# Use a lightweight official Python runtime as the base image
FROM python:3.12-slim

# Prevent Python from writing .pyc files and enable unbuffered stdout/stderr
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:$PATH"

WORKDIR /app

# Create an isolated virtual environment and a non-root user for security
RUN python -m venv /opt/venv \
    && useradd --create-home --shell /bin/bash appuser

# Copy project metadata, pinned dependencies, and application source code
COPY pyproject.toml requirements.txt LICENSE.txt README.rst ./
COPY flaskr/ ./flaskr/

# Install pinned dependencies and the Flaskr package
RUN pip install --no-cache-dir --upgrade pip \
    && pip install --no-cache-dir -r requirements.txt \
    && pip install --no-cache-dir --no-deps . \
    && chown -R appuser:appuser /app /opt/venv

# Switch to the non-root user
USER appuser

# Initialize the SQLite database inside the virtual environment's instance path
RUN flask --app flaskr init-db

# Expose the application port
EXPOSE 5000

# Run the application with Gunicorn
CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "flaskr:create_app()"]
