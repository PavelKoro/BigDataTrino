## Как запустить

```bash
docker compose up -d --wait
docker exec -it lab4-trino trino --file /etl/1_load_star.sql
docker exec -it lab4-trino trino --file /etl/2_build_marts.sql
docker exec -it lab4-trino trino --output-format ALIGNED --file /etl/3_check.sql
```

## Файлы

- `init/postgres/load.sql`, `init/clickhouse/load.sql` — загрузка CSV
- `trino/catalog/pg.properties`, `ch.properties` — каталоги Trino
- `etl/1_load_star.sql` — источники → звезда (`dwh`)
- `etl/2_build_marts.sql` — звезда → 6 витрин (`marts`)
- `etl/3_check.sql` — проверки