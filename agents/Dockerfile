# Build from repository root:
#   gcloud builds submit . --tag gcr.io/infinityguardian-dev/agent-backend:v0.5.8-jcs -f agents/Dockerfile
FROM python:3.11-slim

WORKDIR /app

COPY agents/pyproject.toml agents/README.md ./
COPY agents ./agents

RUN pip install --no-cache-dir .

ENV PORT=8080
EXPOSE 8080

CMD ["uvicorn", "agents.main:app", "--host", "0.0.0.0", "--port", "8080"]
