include .env
export

export PROJECT_ROOT := ${shell pwd}

.PHONY: env-up env-down env-cleanup env-port-forward env-port-close migrate-create migrate-action infotex-run

env-up:
	@docker compose up -d infotex-postgres

env-down:
	@docker compose down infotex-postgres

env-cleanup:
	@read -p "Очистить все volume файлы окружения? Опасность потери данных. [y/N]: " ans; \
	if [ "$$ans" = "y" ]; then \
		docker compose down infotex-postgres port-forwarder && \
		rm -rf ${PROJECT_ROOT}/out/pgdata && \
		echo "Файлы окружения очищены."; \
	else \
		echo "Очистка окружения отменена."; \
	fi

env-port-forward:
	@docker compose up -d port-forwarder

env-port-close:
	@docker compose down port-forwarder

migrate-create:
	@if [ -z "$(seq)" ]; then \
		echo "Отсутствует необходимый параметр seq. Пример: make migrate-create seq=init"; \
		exit 1; \
	else \
		docker compose run --rm infotex-postgres-migrate \
		create \
		-ext sql \
		-dir //migrations \
		-seq $(seq); \
	fi

migrate-action:
	@if [ -z "$(action)" ]; then \
		echo "Отсутствует необходимый параметр action. Пример: make migrate-action action=up"; \
		exit 1; \
	fi
	@docker compose run --rm infotex-postgres-migrate \
		-path /migrations \
		-database postgres://${POSTGRES_USER}:${POSTGRES_PASSWORD}@infotex-postgres:5432/${POSTGRES_DB}?sslmode=disable \
		${action}

infotex-run:
	@export LOGGER_FOLDER=${PROJECT_ROOT}/out/logs && \
	export POSTGRES_HOST=localhost && \
	go mod tidy && \
	go run ${PROJECT_ROOT}/cmd/main.go
