# Simple RAG Chatbot - Intentionally vulnerable for security demos
# DO NOT use in production!

FROM python:3.11-slim

WORKDIR /app

# Install dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY app.py app_protected.py ./
COPY data/ ./data/

# Intentional vulnerabilities for demo FAKE:
# 1. Hardcoded secrets (TMAS will detect these)
ENV DATABASE_URL="postgres://admin:SuperSecret123!@db.acme.corp:5432/prod"
ENV API_KEY="sk_live_4eC39HqLyjWDarjtT1zdp7dc"
ENV AWS_ACCESS_KEY_ID="AKIAIOSFODNN7EXAMPLE"
ENV AWS_SECRET_ACCESS_KEY="wJalrXUtnFEMI/K7MDENG/bPxRfiCYEXAMPLEKEY"

# 2. Running as root (security issue)
# No USER directive = runs as root

# 3. Expose port
EXPOSE 8080

# 4. Debug mode enabled (security issue)
ENV FLASK_DEBUG=1

CMD ["python", "app.py"]
