# ⚡ Template: Django Ninja + Docker (Padrão Ouro 2026)

Um template com a infraestrutura Docker pronta para você criar seu projeto **Django Ninja** do zero. Este guia vai te levar do `git clone` até a API rodando em containers com PostgreSQL.

---

## 🏗️ O que já vem pronto neste template?

| Arquivo | O que faz |
| :--- | :--- |
| `Dockerfile` | Build multi-stage otimizado com `uv` (base → builder → development → production) |
| `compose.yaml` | Docker Compose com PostgreSQL 18 + Docker Compose Watch para hot-reload |
| `.dockerignore` | Ignora arquivos desnecessários no build Docker |
| `.gitignore` | Ignora `.env`, `.venv`, `db.sqlite3`, caches, etc. |
| `.env.example` | Template de variáveis de ambiente |

---

## 🧰 Pré-requisitos

Antes de começar, certifique-se de ter instalado:

- [**Docker**](https://docs.docker.com/get-docker/) (com Docker Compose)
- [**uv**](https://docs.astral.sh/uv/getting-started/installation/) (gerenciador de dependências Python em Rust)

Para instalar o `uv` rapidamente:
```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
```

---

## 🚀 Tutorial Completo: Criando o Projeto do Zero

### Passo 1 — Clonar o template

```bash
git clone https://github.com/seu-usuario/template-django-ninja.git meu-projeto
cd meu-projeto
```

> Substitua `meu-projeto` pelo nome real do seu projeto.

---

### Passo 2 — Inicializar o projeto Python com `uv`

O `uv` é o gerenciador de dependências que vamos usar. Ele é escrito em Rust e é absurdamente mais rápido que `pip` ou `poetry`.

```bash
uv init --no-readme
```

> Isso vai criar os arquivos `pyproject.toml`, `uv.lock`, `.python-version` e `main.py`.

Agora **delete o `main.py`** que foi gerado automaticamente, pois não vamos precisar dele:
```bash
rm main.py
```

---

### Passo 3 — Adicionar as dependências do projeto

Instale as dependências principais:
```bash
uv add django django-ninja "psycopg[binary]"
```

Instale as dependências de desenvolvimento:
```bash
uv add --group dev ruff
```

> **O que cada pacote faz:**
> - `django` — O framework web principal
> - `django-ninja` — Framework para APIs (estilo FastAPI, com Swagger automático)
> - `psycopg[binary]` — Driver PostgreSQL para Python
> - `ruff` — Linter e formatador de código ultrarrápido

---

### Passo 4 — Criar o projeto Django

Agora vamos usar o `django-admin` para gerar a estrutura do projeto Django:

```bash
uv run django-admin startproject core .
```

> O ponto (`.`) no final é **muito importante**! Ele diz ao Django para criar o projeto no diretório atual, sem criar uma pasta extra.

Sua estrutura agora deve estar assim:
```
meu-projeto/
├── core/
│   ├── __init__.py
│   ├── asgi.py
│   ├── settings.py
│   ├── urls.py
│   └── wsgi.py
├── manage.py
├── pyproject.toml
├── uv.lock
├── .python-version
├── Dockerfile          ← Já veio do template
├── compose.yaml        ← Já veio do template
├── .dockerignore       ← Já veio do template
├── .gitignore          ← Já veio do template
└── .env.example        ← Já veio do template
```

---

### Passo 5 — Configurar o `settings.py`

Abra o arquivo `core/settings.py` e faça as seguintes alterações:

#### 5.1 — Adicionar a importação do `os` no topo do arquivo:
```python
import os
from pathlib import Path
```

#### 5.2 — Configurar `SECRET_KEY` e `DEBUG` para lerem do ambiente:

Substitua as linhas originais de `SECRET_KEY` e `DEBUG` por:
```python
SECRET_KEY = os.environ.get(
    'SECRET_KEY',
    'django-insecure-substitua-por-uma-chave-segura-em-producao'
)

DEBUG = os.environ.get('DEBUG', 'True').lower() in ('true', '1', 'yes')
```

#### 5.3 — Configurar `ALLOWED_HOSTS`:
```python
ALLOWED_HOSTS = ["localhost", "127.0.0.1", "0.0.0.0"]
```

#### 5.4 — Configurar o banco de dados híbrido (PostgreSQL no Docker / SQLite local):

Substitua todo o bloco `DATABASES` por:
```python
# Banco de dados híbrido:
# - Se encontrar DB_HOST (Docker), usa PostgreSQL
# - Se não encontrar (rodando local), usa SQLite
if os.environ.get("DATABASE_URL") or os.environ.get("DB_HOST"):
    DATABASES = {
        "default": {
            "ENGINE": "django.db.backends.postgresql",
            "NAME": os.environ.get("DB_NAME", "postgres"),
            "USER": os.environ.get("DB_USER", "postgres"),
            "PASSWORD": os.environ.get("DB_PASSWORD", "postgres"),
            "HOST": os.environ.get("DB_HOST", "db"),
            "PORT": os.environ.get("DB_PORT", "5432"),
        }
    }
else:
    DATABASES = {
        "default": {
            "ENGINE": "django.db.backends.sqlite3",
            "NAME": BASE_DIR / "db.sqlite3",
        }
    }
```

#### 5.5 — (Opcional) Configurar idioma e fuso horário para pt-br:
```python
LANGUAGE_CODE = 'pt-br'
TIME_ZONE = 'America/Sao_Paulo'
```

---

### Passo 6 — Configurar o Django Ninja (rotas da API)

Abra o arquivo `core/urls.py` e substitua todo o conteúdo por:

```python
from django.contrib import admin
from django.urls import path
from ninja import NinjaAPI

api = NinjaAPI(
    title="Meu Projeto API",
    version="1.0.0",
    description="API construída com Django Ninja",
)


@api.get("/health", tags=["Health"])
def health_check(request):
    """Endpoint de verificação de saúde da API."""
    return {"status": "ok"}


urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/', api.urls),
]
```

---

### Passo 7 — Personalizar nomes no Docker

#### 7.1 — Edite o `compose.yaml`:

Altere o `name` do projeto e os `container_name` para o nome do seu projeto:
```yaml
name: meu-projeto
# ...
    container_name: meu_projeto_db
# ...
    container_name: meu_projeto_web
```

#### 7.2 — Edite o `.env.example`:

Atualize os nomes do banco e credenciais conforme o seu projeto:
```env
DB_NAME=meu_projeto_db
DB_USER=meu_projeto_user
DB_PASSWORD=minha_senha_segura
```

---

### Passo 8 — Configurar as variáveis de ambiente

Copie o template de variáveis de ambiente:
```bash
cp .env.example .env
```

Edite o arquivo `.env` com as credenciais que você deseja para o seu ambiente local.

---

### Passo 9 — Subir o Docker e testar! 🎉

Agora é a hora da verdade. Suba os containers:
```bash
docker compose up --watch
```

> Na **primeira vez**, o Docker vai baixar as imagens do Python e PostgreSQL e instalar todas as dependências. Isso pode levar alguns minutos. Nas próximas vezes, será quase instantâneo graças ao cache.

Em **outra aba do terminal**, aplique as migrações do banco de dados:
```bash
docker compose exec web uv run manage.py migrate
```

Agora acesse no navegador:
- **API:** [http://localhost:8000/api/](http://localhost:8000/api/)
- **Swagger (Documentação Automática):** [http://localhost:8000/api/docs](http://localhost:8000/api/docs)
- **Health Check:** [http://localhost:8000/api/health](http://localhost:8000/api/health)
- **Painel Admin:** [http://localhost:8000/admin/](http://localhost:8000/admin/)

**Pronto! Sua API está rodando!** 🚀

---

## 💻 Guia de Comandos do Dia a Dia

### Comandos Django do Dia a Dia

Aqui está a divisão correta de onde executar cada comando para evitar conflitos de permissões no Linux (onde processos dentro do Docker rodam como `root` e criam arquivos protegidos).

#### 📁 Comandos executados LOCALMENTE (Criam/Modificam arquivos)
Sempre execute estes comandos no terminal da sua máquina física (fora do Docker). Os novos arquivos serão criados com o seu usuário do sistema:

```bash
# Criar um novo app Django
uv run manage.py startapp meu_app

# Criar novas migrações (após alterar models.py)
uv run manage.py makemigrations

# Rodar o Linter/Formatador Ruff localmente
uv run ruff check
```

#### 🗄️ Comandos executados no DOCKER (Interagem com o Banco de Dados/Ambiente)
Execute estes comandos em outra aba do terminal utilizando o `docker compose exec` para que o Django interaja diretamente com os containers ativos (como o PostgreSQL):

```bash
# Aplicar migrações ao banco de dados
docker compose exec web uv run manage.py migrate

# Criar usuário administrador (para acessar /admin)
docker compose exec web uv run manage.py createsuperuser

# Abrir o shell interativo do Django
docker compose exec web uv run manage.py shell

# Executar os testes do Django
docker compose exec web uv run manage.py test
```

### Gerenciamento de Containers

```bash
# Subir com hot-reload (recomendado para desenvolvimento)
docker compose up --watch

# Subir em segundo plano (silencioso)
docker compose up -d

# Ver logs em tempo real (todos os serviços)
docker compose logs -f

# Ver logs apenas da aplicação web
docker compose logs -f web

# Parar os containers (sem apagar dados)
docker compose stop

# Parar e remover containers e redes
docker compose down

# Resetar tudo (apaga o banco de dados!)
docker compose down -v

# Forçar reconstrução da imagem (sem cache)
docker compose build --no-cache
```

### Gerenciamento de Dependências (uv)

```bash
# Adicionar uma nova dependência
uv add nome-do-pacote

# Adicionar dependência apenas de desenvolvimento
uv add --group dev nome-do-pacote

# Remover uma dependência
uv remove nome-do-pacote
```

> Após alterar dependências, o Docker Compose Watch detectará a mudança no `pyproject.toml` ou `uv.lock` e reconstruirá o container automaticamente.

---

## 🔐 Variáveis de Ambiente

| Variável | Descrição | Exemplo |
| :--- | :--- | :--- |
| `DEBUG` | Ativa/desativa o modo debug | `True` |
| `SECRET_KEY` | Chave secreta do Django | `django-insecure-...` |
| `DB_HOST` | Host do banco de dados | `db` |
| `DB_NAME` | Nome do banco de dados | `meu_projeto_db` |
| `DB_USER` | Usuário do banco de dados | `meu_projeto_user` |
| `DB_PASSWORD` | Senha do banco de dados | `minha_senha` |
| `DB_PORT` | Porta do banco de dados | `5432` |

> **Dica:** Quando o projeto roda **sem Docker** (direto na máquina), a variável `DB_HOST` não existe, então o Django usa **SQLite** automaticamente. Isso é útil para testes rápidos sem precisar ligar o Docker.

---

## 🏭 Build de Produção

Quando estiver pronto para ir para produção:

1. Adicione um servidor de produção:
   ```bash
   uv add gunicorn uvicorn
   ```

2. Edite o `CMD` do estágio `production` no `Dockerfile`:
   ```dockerfile
   CMD ["gunicorn", "core.wsgi:application", "--bind", "0.0.0.0:8000"]
   ```

3. Construa a imagem final:
   ```bash
   docker build --target production -t meu-projeto:prod .
   ```

> A imagem de produção é ultraleve, roda com usuário não-root e não contém ferramentas de desenvolvimento.

---

## 📋 Bônus: Criando sua Primeira API Assíncrona (CRUD Completo)

Agora que o ambiente está rodando, vamos criar um exemplo prático com **rotas assíncronas** e **ORM assíncrono** do Django 6 para você testar o poder do Django Ninja.

### 1 — Criar um novo App Django

Execute o comando **fora do container** (diretamente no terminal da sua máquina hospedeira) para evitar problemas de permissões no Linux:

```bash
uv run manage.py startapp produtos
```

### 2 — Registrar o app no `settings.py`

Abra `core/settings.py` e adicione `'produtos'` na lista `INSTALLED_APPS`:

```python
INSTALLED_APPS = [
    'django.contrib.admin',
    'django.contrib.auth',
    'django.contrib.contenttypes',
    'django.contrib.sessions',
    'django.contrib.messages',
    'django.contrib.staticfiles',
    'produtos',  # ← Adicione aqui
]
```

### 3 — Criar o Model

Abra `produtos/models.py` e substitua o conteúdo por:

```python
from django.db import models


class Produto(models.Model):
    nome = models.CharField(max_length=200)
    descricao = models.TextField(blank=True, default="")
    preco = models.DecimalField(max_digits=10, decimal_places=2)
    estoque = models.IntegerField(default=0)
    criado_em = models.DateTimeField(auto_now_add=True)
    atualizado_em = models.DateTimeField(auto_now=True)

    def __str__(self):
        return self.nome

    class Meta:
        ordering = ["-criado_em"]
```

### 4 — Criar e aplicar as migrações

Primeiro, crie as migrações **fora do container** (para gerar os arquivos físicos com as permissões do seu usuário):
```bash
uv run manage.py makemigrations
```

Depois, aplique-as no banco de dados **dentro do container** (onde está rodando o PostgreSQL):
```bash
docker compose exec web uv run manage.py migrate
```

### 5 — Criar os Schemas (Pydantic)

Crie o arquivo `produtos/schemas.py`:

```python
from decimal import Decimal
from datetime import datetime
from ninja import Schema


class ProdutoIn(Schema):
    """Schema de entrada para criar/atualizar um produto."""
    nome: str
    descricao: str = ""
    preco: Decimal
    estoque: int = 0


class ProdutoOut(Schema):
    """Schema de saída com todos os campos do produto."""
    id: int
    nome: str
    descricao: str
    preco: Decimal
    estoque: int
    criado_em: datetime
    atualizado_em: datetime
```

### 6 — Criar as Rotas Assíncronas da API

Crie o arquivo `produtos/api.py`:

```python
from ninja import Router
from django.shortcuts import aget_object_or_404

from .models import Produto
from .schemas import ProdutoIn, ProdutoOut

router = Router(tags=["Produtos"])


@router.get("/", response=list[ProdutoOut])
async def listar_produtos(request):
    """Lista todos os produtos cadastrados."""
    return [produto async for produto in Produto.objects.all()]


@router.get("/{produto_id}", response=ProdutoOut)
async def buscar_produto(request, produto_id: int):
    """Busca um produto pelo ID."""
    return await aget_object_or_404(Produto, id=produto_id)


@router.post("/", response={201: ProdutoOut})
async def criar_produto(request, payload: ProdutoIn):
    """Cria um novo produto."""
    produto = await Produto.objects.acreate(**payload.dict())
    return 201, produto


@router.put("/{produto_id}", response=ProdutoOut)
async def atualizar_produto(request, produto_id: int, payload: ProdutoIn):
    """Atualiza um produto existente."""
    produto = await aget_object_or_404(Produto, id=produto_id)
    for attr, value in payload.dict().items():
        setattr(produto, attr, value)
    await produto.asave()
    return produto


@router.delete("/{produto_id}", response={204: None})
async def deletar_produto(request, produto_id: int):
    """Deleta um produto pelo ID."""
    produto = await aget_object_or_404(Produto, id=produto_id)
    await produto.adelete()
    return 204, None
```

> **Observe o padrão assíncrono do Django 6:**
> - `async for produto in Produto.objects.all()` — Iteração assíncrona sobre o queryset
> - `await Produto.objects.acreate(...)` — Criação assíncrona
> - `await produto.asave()` — Salvamento assíncrono
> - `await produto.adelete()` — Deleção assíncrona
> - `await aget_object_or_404(...)` — Busca assíncrona com 404 automático

### 7 — Registrar o Router no `urls.py`

Abra `core/urls.py` e adicione o router de produtos:

```python
from django.contrib import admin
from django.urls import path
from ninja import NinjaAPI

api = NinjaAPI(
    title="Meu Projeto API",
    version="1.0.0",
    description="API construída com Django Ninja",
)


# Registrar os routers
from produtos.api import router as produtos_router
api.add_router("/produtos", produtos_router)


@api.get("/health", tags=["Health"])
def health_check(request):
    """Endpoint de verificação de saúde da API."""
    return {"status": "ok"}


urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/', api.urls),
]
```

### 8 — Testar a API! 🧪

Salve todos os arquivos. Se você está com o `docker compose up --watch`, o servidor já vai reiniciar automaticamente.

Agora acesse a **documentação Swagger** no navegador:

**[http://localhost:8000/api/docs](http://localhost:8000/api/docs)**

Você verá todas as rotas documentadas automaticamente:

| Método | Rota | Descrição |
| :--- | :--- | :--- |
| `GET` | `/api/produtos/` | Lista todos os produtos |
| `GET` | `/api/produtos/{id}` | Busca um produto pelo ID |
| `POST` | `/api/produtos/` | Cria um novo produto |
| `PUT` | `/api/produtos/{id}` | Atualiza um produto |
| `DELETE` | `/api/produtos/{id}` | Deleta um produto |
| `GET` | `/api/health` | Health check da API |

Clique em qualquer rota no Swagger, depois em **"Try it out"** para testar diretamente pelo navegador!

#### Testando via terminal (opcional):

```bash
# Criar um produto
curl -X POST http://localhost:8000/api/produtos/ \
  -H "Content-Type: application/json" \
  -d '{"nome": "Notebook", "descricao": "Notebook Gamer", "preco": 4999.99, "estoque": 10}'

# Listar todos os produtos
curl http://localhost:8000/api/produtos/

# Buscar produto por ID
curl http://localhost:8000/api/produtos/1

# Atualizar um produto
curl -X PUT http://localhost:8000/api/produtos/1 \
  -H "Content-Type: application/json" \
  -d '{"nome": "Notebook Pro", "descricao": "Notebook Gamer Atualizado", "preco": 5499.99, "estoque": 5}'

# Deletar um produto
curl -X DELETE http://localhost:8000/api/produtos/1
```

---

## 📄 Licença

Este template é de uso livre. Sinta-se à vontade para utilizá-lo como base para seus projetos.

