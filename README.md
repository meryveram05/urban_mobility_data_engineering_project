# Urban Mobility Intelligence — Chicago

Lakehouse ELT de movilidad urbana | MVP V1

**Corte documental:** 03-12-2026 (Lima). MVP V1 funcional y dashboard publicado; cierre de entrega pendiente. Evidencia: logs y capturas compartidos, no inspección directa del workspace ni del Git remoto. Los datos operativos cambian.

**Ubicaciones:** código en Databricks Workspace > Users > cuenta propietaria > Drafts > urban_mobility_data_engineering_project (rutas de código relativas a esta raíz); repositorio GitHub > meryveram05 > urban_mobility_data_engineering_project > main. Tablas en Databricks Unity Catalog > Catalog Explorer > urban_mobility_dev > schema > objeto. RAW en UC > urban_mobility_dev > landing > raw_files (`/Volumes/urban_mobility_dev/landing/raw_files`), respaldado por AWS S3 > Buckets > alumno-mvera-datos > urban-mobility > v1 > dev > raw. Jobs en Databricks > Jobs & Pipelines; BI en Databricks > Dashboards > Urban Mobility Intelligence — Chicago.
## Problema de negocio
Cliente simulado: operaciones Divvy Chicago. Analizar cuándo y quién viaja, inventario reportado y confiabilidad de la integración. No representa telemetría en tiempo real ni predice demanda insatisfecha.

## Arquitectura
![Flujo E2E](docs/02_FLUJO_E2E_V1_2026-12-03.png)

Python HTTP/ZIP/JSON → AWS S3 mediante UC External Volume → PySpark/Delta Bronze → dbt SQL Silver/Gold/Semantic → Databricks AI/BI. Lakeflow Jobs orquesta; Git Folder versiona.

## Fuentes
- Divvy: https://divvy-tripdata.s3.amazonaws.com/ (ZIP mensual; patrón `{YYYYMM}-divvy-tripdata.zip`). Backfill agosto–octubre 2026. Noviembre no disponible en prueba del 02-12.
- GBFS: https://gbfs.lyft.com/gbfs/1.1/chi/gbfs.json ; discovery dinámico, information diario/status horario. Sin histórico retroactivo inventado.

## Resultados
| Evidencia | Resultado |
|---|---|
| Divvy lotes 202608 / 202609 / 202610 | 868191 / 770562 / 768705; total 2407458 |
| Viajes por usuario, sin filtros | 1491889 miembros + 915569 ocasionales |
| Eléctricas / clásicas | 1809202 / 598256 |
| Fecha de viaje vs lote | 173 viajes en julio; conservarlos |
| GBFS Bronze primera reconciliación | information 6255 (3 capturas), status 35445 (17 capturas) |
| Calidad mostrada al cierre | 2459583 evaluados y válidos, 0 cuarentena; incluye 45870 status y 6255 information |
| Última captura operativa mostrada | 03-12-2026 00:05 UTC; 2085 estaciones, 6109 bicicletas, 2909 eléctricas, 14663 espacios |
| Frescura última captura | 1160 de 1–5 min, 22 de 5–60 min, 1 de 1–24 h, 902 >24 h (43.26%) |
| Estado operativo | 2081 totalmente operativas, 4 instaladas sin servicio |
| Retiro sin bicicletas | 40.17% mostrado; denominador por verificar |
| Gold primera validación | dim_date 94, dim_station 3864, fct_trips 2407458, fct_station_snapshot 35445 |
| SCD2 primera validación | 2085 identidades observadas, 2085 versiones, 0 cambios, máximo 1 versión |

**Advertencia de consistencia temporal:** el dashboard de calidad aún muestra 45870 status mientras operaciones ya muestra 00:05 UTC. Reconciliar Silver/Gold/semántica y refrescar el dashboard; 52125 sería una hipótesis si se agregaron tres capturas completas, no un resultado. El 100% se refiere exclusivamente a las reglas MVP, no a exactitud/frescura absoluta.

## Modelo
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

## Orquestación
| Job (Databricks > Jobs & Pipelines) | Frecuencia UTC | Evidencia |
|---|---|---|
| urban-mobility-gbfs-information | diario 06:00 | manual exitoso, ID 510979797814476; captura adicional en Bronze |
| urban-mobility-gbfs-status | cada hora :05 | ID 516095859556160; 15 runs programados y 1 manual exitosos visibles el 02-12 |
| urban-mobility-divvy-monthly | sondeo diario 07:00 | incremental notebook: 3 SKIPPED, noviembre NOT_AVAILABLE; confirmar run programado y configuración efectiva |
| urban-mobility-transform-mvp | 00:20, 06:20, 12:20, 18:20 | ID 200530906184367; run manual 260493027847289, 2m33s, tres tasks exitosas; scheduler configurado, run automático por verificar |

DAG D: `bronze_divvy` y `bronze_gbfs` en paralelo → `dbt_transformations` (depende de ambas). Confirmar comando final del task (`dbt build` sin selector para todo el proyecto, recomendado) en configuración exportada. Ingestas independientes por reloj, no dependencias cross-job garantizadas. Serverless notebooks, dbt CLI Serverless y Serverless Starter Warehouse 2XS. No Airflow ni GitHub Actions como scheduler. Frecuencias nominales sujetas a cuotas; 30 runs/día previstos si los cuatro schedules están activos (24+1+1+4).

## Reproducción (orden)
1. Configurar UC, External Location, credencial y Volume; usar Settings, `pyproject.toml` y `uv.lock` del repositorio. No guardar tokens en Git.
2. Ejecutar `notebooks/01_setup/01_setup_unity_catalog.ipynb` según necesidad y readiness; no recrear recursos existentes.
3. Ejecutar `notebooks/03_ingestion/01_ingest_gbfs.ipynb` y `02_ingest_divvy.ipynb`; backfill 202608–202610, luego incremental.
4. Ejecutar `notebooks/04_bronze/01_bronze_divvy.ipynb` y `02_bronze_gbfs.ipynb`.
5. Configurar task dbt con directorio `dbt/urban_mobility_mvp`, catálogo urban_mobility_dev, schema silver, warehouse Serverless. Ejecutar `dbt build`; verificar 33 tests.
6. Configurar Jobs con frecuencias documentadas; verificar runs, luego importar definición BI cuando se exporte.

## Producto BI
Tres páginas en español: demanda histórica (filtros fecha/usuario/bicicleta), operaciones (mapa, KPIs, series y tabla de atención), calidad (reglas MVP, cobertura y frescura). Siete datasets, seis vistas semánticas, Custom Viz Vega-Lite en gráficos seleccionados. Publicado con permisos restringidos; enlace externo no verificado. PDF/JSON/video pendientes.

## Documentación
- [Plan maestro](docs/01_PLAN_MAESTRO_V1_2026-12-03.md)
- [Scaffold](docs/04_SCAFFOLD_V1_2026-12-03.md)
- [Matriz](docs/05_MATRIZ_TRAZABILIDAD_V1_2026-12-03.md)
- [13 pilares](docs/06_PILARES_E2E_DATABRICKS_V1_2026-12-03.md)

## Pendientes de aceptación / V2
- P0: reconciliar frescura y conteos de calidad, verificar filtros cruzados y acceso del jurado; comprobar run programado D y C; exportar PDF y `.lvdash.json` desde Databricks, verificar y respaldar; commit/push revisado.
- P0 académico: demostrar cambio SCD2 en datos sintéticos aislados (sin modificar tablas reales); medir Delta antes/después o justificar no optimizar; registrar resultados, no inventarlos.
- P0 continuidad: confirmar vencimiento AWS Student (previsto inicios de enero 2027), copiar RAW y manifests, validar hashes/conteos, permisos y reconfigurar Volume/Settings; alternativa Managed Volume. Mantener schedules bajo control durante cutover.
- V2: CI, bundles, pruebas regresión ZIP __MACOSX, política de correcciones de lotes y recovery de capturas parciales, auditoría grants/secretos, alertas, medición de costos, optimización de archivos pequeños, materialización BI si justificada.
- V3: SLAs, entornos separados, despliegue automatizado y observabilidad productiva. No confundir Free Edition con plataforma de producción.
