PSQL = docker compose exec -T db psql -U shop -d shop -v ON_ERROR_STOP=1

.PHONY: up down reset psql test report

up:
	docker compose up -d

down:
	docker compose down

# wipe the volume and rebuild everything from sql/
reset:
	docker compose down -v
	docker compose up -d

psql:
	docker compose exec db psql -U shop -d shop

test:
	$(PSQL) < tests/test_rules.sql

# make report Q=queries/03_cohort_retention.sql
report:
	$(PSQL) < $(Q)
