# dbt — Urban Mobility MVP

**Corte documental:** 03-12-2026 (Lima). MVP V1 funcional y dashboard publicado; cierre de entrega pendiente. Evidencia: logs y capturas compartidos, no inspección directa del workspace ni del Git remoto. Los datos operativos cambian.

**Ubicaciones:** código en Databricks Workspace > Users > cuenta propietaria > Drafts > urban_mobility_data_engineering_project (rutas de código relativas a esta raíz); repositorio GitHub > meryveram05 > urban_mobility_data_engineering_project > main. Tablas en Databricks Unity Catalog > Catalog Explorer > urban_mobility_dev > schema > objeto. RAW en UC > urban_mobility_dev > landing > raw_files (`/Volumes/urban_mobility_dev/landing/raw_files`), respaldado por AWS S3 > Buckets > alumno-mvera-datos > urban-mobility > v1 > dev > raw. Jobs en Databricks > Jobs & Pipelines; BI en Databricks > Dashboards > Urban Mobility Intelligence — Chicago.

Proyecto activo: `dbt/urban_mobility_mvp` (Databricks Workspace Git Folder). Proyecto anterior `dbt/urban_mobility_dbt` es PoC.

| Capa | Objetos confirmados | Grano / responsabilidad |
|---|---|---|
| Bronze | raw_divvy_trips | viaje de lote, 13 STRING + source_file, source_period, ingested_at, batch_id |
| Bronze | raw_gbfs_station_information; raw_gbfs_station_status | estación por captura; 16/14 campos de fuente + 12 metadatos |
| Silver | trips; station_information; station_status | datos tipados, is_valid y controles |
| Silver | quarantine_trips; quarantine_station_information; quarantine_station_status | vistas de registros inválidos |
| Silver | connectivity_check | prueba de conectividad, no KPI |
| Gold | dim_date; dim_station | fecha; identidad/versión de estación, SCD2 |
| Gold | vw_station_identity_mapping | correspondencias candidatas |
| Gold | fct_trips; fct_station_snapshot | viaje; estación × captura |
| Semantic | vw_trip_demand; vw_hourly_trip_demand | demanda histórica agregada |
| Semantic | vw_station_availability; vw_latest_station_status | inventario por captura y detalle de última captura |
| Semantic | vw_data_quality; vw_station_mapping_coverage | calidad por fuente; cobertura por periodo/rol/estado |

18 modelos dbt: 7 Silver, 5 Gold, 6 Semantic. 33 tests: 11 Silver y 22 Gold; runs de validación separados con PASS=18, 27 y 6 (incluyen modelos, no solo tests). dbt 1.12.7, adapter databricks 1.13.1 observados. No asumir incremental dbt: logs muestran tablas y vistas, no estrategia MERGE incremental demostrada.

## Ejecución
Databricks > Jobs & Pipelines > urban-mobility-transform-mvp > dbt_transformations: directorio activo, Serverless CLI, Starter Warehouse 2XS, catalog urban_mobility_dev, schema silver. `dbt debug` valida conectividad; `dbt build --select path:models/silver` / gold / semantic valida por capa; `dbt build` ejecuta DAG completo según ref/source. Confirmar comando final del job. Macro generate_schema_name evita prefijo duplicado de schemas. No versionar profiles con tokens.

## Verificación
11 Silver +22 Gold tests aprobados por logs separados; 6 vistas Semantic creadas. No afirmar que todos los tests se ejecutaron en último run sin inspección del log. SCD2: vigencia observada; prueba sintética aislada pendiente.
