# Atajos. Todo corre dentro de Docker.
.PHONY: up down logs test openapi lock add localidades docs-semilla

up:       ## Levanta MongoDB y la API (desarrollo, con recarga)
	docker compose up -d --build

down:     ## Detiene todo (conserva los datos)
	docker compose down

logs:
	docker compose logs -f api

test:     ## Pruebas contra un MongoDB real
	docker compose --profile test run --rm --build test

openapi:  ## Regenera docs/openapi.json y su versión 3.0.3 (la que importa el API Management)
	docker compose run --rm --no-deps -T api python -c "import json; from app.main import app; print(json.dumps(app.openapi(), ensure_ascii=False, indent=2))" > docs/openapi.json
	docker run --rm --user $(shell id -u):$(shell id -g) -v $(CURDIR):/w -w /w python:3.12-slim python -I scripts/openapi_30.py docs/openapi.json docs/openapi-3.0.3.json

UV = docker run --rm --user $(shell id -u):$(shell id -g) -e HOME=/tmp -e UV_CACHE_DIR=/tmp/uv-cache \
     -v $(CURDIR):/work -w /work ghcr.io/astral-sh/uv:python3.12-bookworm-slim uv

lock:     ## Re-resuelve y actualiza uv.lock
	$(UV) lock

add:      ## Agrega una dependencia: make add pkg=httpx  (dev: make add pkg="--dev pytest-cov")
	$(UV) add $(pkg)

localidades: ## Regenera app/data/localidades_bogota.geojson desde Datos Abiertos Bogotá
	$(UV) run --no-project --with "shapely>=2.1" python scripts/preparar_localidades.py

docs-semilla: ## Regenera docs/semilla.md y docs/geo/zonas_semilla_postgis.sql desde el código de la semilla
	docker compose run --rm --no-deps -T -v $(CURDIR)/scripts:/srv/scripts:ro api python -m scripts.generar_docs_semilla md > docs/semilla.md
	docker compose run --rm --no-deps -T -v $(CURDIR)/scripts:/srv/scripts:ro api python -m scripts.generar_docs_semilla sql > docs/geo/zonas_semilla_postgis.sql
