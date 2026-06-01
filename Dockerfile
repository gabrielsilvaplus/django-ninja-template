# syntax=docker/dockerfile:1
ARG PYTHON_VERSION=3.14

# --- Estágio Base comum ---
FROM python:${PYTHON_VERSION}-slim AS base

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    UV_LINK_MODE=copy \
    UV_COMPILE_BYTECODE=1 \
    UV_PROJECT_ENVIRONMENT=/app/.venv

# Copia o executável do uv diretamente da imagem oficial
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /bin/

# --- Estágio Builder (instala apenas dependências de produção) ---
FROM base AS builder

COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --no-install-project --no-dev

# --- Estágio de Desenvolvimento ---
FROM base AS development

COPY pyproject.toml uv.lock ./
RUN uv sync --frozen

COPY . .

EXPOSE 8000
CMD ["uv", "run", "manage.py", "runserver", "0.0.0.0:8000"]

# --- Estágio de Produção ---
FROM python:${PYTHON_VERSION}-slim AS production

WORKDIR /app

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/app/.venv/bin:$PATH"

# Criação de um usuário não-root para segurança
RUN groupadd -g 10001 appgroup && \
    useradd -u 10001 -g appgroup -m -d /home/appuser -s /sbin/nologin appuser

# Copia o ambiente virtual gerado no builder e o código da aplicação
COPY --from=builder /app/.venv /app/.venv
COPY . .

RUN chown -R appuser:appgroup /app
USER appuser

EXPOSE 8000

# Execução da aplicação em produção
# Substitua por gunicorn/uvicorn quando for para produção real
CMD ["python", "manage.py", "runserver", "0.0.0.0:8000"]
