# Plan maestro — Urban Mobility Intelligence V1

**Corte documental:** 03-12-2026 (Lima). MVP V1 funcional y dashboard publicado; cierre de entrega pendiente. Evidencia: logs y capturas compartidos, no inspección directa del workspace ni del Git remoto. Los datos operativos cambian.

**Ubicaciones:** código en Databricks Workspace > Users > cuenta propietaria > Drafts > urban_mobility_data_engineering_project (rutas de código relativas a esta raíz); repositorio GitHub > meryveram05 > urban_mobility_data_engineering_project > main. Tablas en Databricks Unity Catalog > Catalog Explorer > urban_mobility_dev > schema > objeto. RAW en UC > urban_mobility_dev > landing > raw_files (`/Volumes/urban_mobility_dev/landing/raw_files`), respaldado por AWS S3 > Buckets > alumno-mvera-datos > urban-mobility > v1 > dev > raw. Jobs en Databricks > Jobs & Pipelines; BI en Databricks > Dashboards > Urban Mobility Intelligence — Chicago.
## Negocio, alcance y decisiones
Cliente simulado Divvy Chicago. Demanda histórica, disponibilidad observada, integración y calidad. Arquitectura Medallion/ELT SQL-first Python-assisted, solo Lakeflow Jobs. V1 entrega funcional; V2 portfolio profesional; V3 production-grade. No afirmar causalidad, rebalanceo real ni inventario continuo.

## Fases y aceptación
| Fase | Estado | Evidencia / criterio restante |
|---|---|---|
| F0 Viabilidad | Validado básico | HTTP, S3/UC, PoC A→B |
| F1 Profiling y contratos | Cerrado piloto | octubre, GBFS 2084 por feed, 4 YAML, 63 reglas, 82/82 documentales |
| F2 Plataforma | MVP validado | UC DEV 5 schemas, Settings, Git, runtime Jobs; seguridad y migración pendientes |
| F3 Ingesta RAW | MVP implementado | ZIP/CSV/JSON y manifest SHA256, backfill e incremental, GBFS automático observado |
| F4 Bronze | Validado | Delta, reconciliación y replay; error Errno126 recuperado al reintentar |
| F5 Silver | Validado ejecución | 7 modelos, 11 tests PASS, vistas cuarentena |
| F6 Gold | Validado ejecución; SCD2 parcial | 5 modelos, 22 tests PASS; cambio real/sintético pendiente |
| F7 Semantic | Validado creación | 6 vistas, business validation |
| F8 Jobs y optimización | Parcial | DAG manual PASS, schedule D configurado; run programado y optimización pendientes |
| F9 BI | Publicado; validación parcial | 3 páginas, 7 datasets; reconciliar calidad vs captura y filtros |
| F10 Documentación y entrega | En cierre | documentos de corte, exportaciones, Git, demo y CI |

## Fuentes y granularidad
Divvy ZIP mensual, un viaje; GBFS discovery v1.1, information diario y status horario, una estación por captura. Usar `capture_id` y timestamps UTC; no inventar snapshots. Fechas de viaje locales reportadas, zona/DST definitiva pendiente.

## Controles y decisiones de diseño
- RAW original ZIP/JSON, CSV extraído, manifest al final, SHA256 y conteos. Capturas incompletas no deben consumirse.
- Bronze Divvy reemplaza únicamente el periodo con `replaceWhere` usando lote completo; skip por batch/count. GBFS skip por captura; no equivale a exactly-once ni detecta revisiones de igual conteo.
- Silver tipado y reglas críticas, no eliminar viajes por ausencia contextual de estación. Gold conserva claves/identidades desconocidas.
- Status LEFT JOIN a information observada no posterior, por station_id; evitar atributos futuros. Divvy short_name candidato, no identidad histórica confirmada. SCD2 vigencia observada, claves durable y sustituta.
- Métricas de stock semi-aditivas: no sumar entre capturas ni sumar eléctricas al total. Cobertura por referencia de origen/destino, no por viajes.

## Evidencia de volumen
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

## Jobs
| Job (Databricks > Jobs & Pipelines) | Frecuencia UTC | Evidencia |
|---|---|---|
| urban-mobility-gbfs-information | diario 06:00 | manual exitoso, ID 510979797814476; captura adicional en Bronze |
| urban-mobility-gbfs-status | cada hora :05 | ID 516095859556160; 15 runs programados y 1 manual exitosos visibles el 02-12 |
| urban-mobility-divvy-monthly | sondeo diario 07:00 | incremental notebook: 3 SKIPPED, noviembre NOT_AVAILABLE; confirmar run programado y configuración efectiva |
| urban-mobility-transform-mvp | 00:20, 06:20, 12:20, 18:20 | ID 200530906184367; run manual 260493027847289, 2m33s, tres tasks exitosas; scheduler configurado, run automático por verificar |

DAG D: `bronze_divvy` y `bronze_gbfs` en paralelo → `dbt_transformations` (depende de ambas). Confirmar comando final del task (`dbt build` sin selector para todo el proyecto, recomendado) en configuración exportada. Ingestas independientes por reloj, no dependencias cross-job garantizadas. Serverless notebooks, dbt CLI Serverless y Serverless Starter Warehouse 2XS. No Airflow ni GitHub Actions como scheduler. Frecuencias nominales sujetas a cuotas; 30 runs/día previstos si los cuatro schedules están activos (24+1+1+4).

## Pendientes de aceptación / V2
- P0: reconciliar frescura y conteos de calidad, verificar filtros cruzados y acceso del jurado; comprobar run programado D y C; exportar PDF y `.lvdash.json` desde Databricks, verificar y respaldar; commit/push revisado.
- P0 académico: demostrar cambio SCD2 en datos sintéticos aislados (sin modificar tablas reales); medir Delta antes/después o justificar no optimizar; registrar resultados, no inventarlos.
- P0 continuidad: confirmar vencimiento AWS Student (previsto inicios de enero 2027), copiar RAW y manifests, validar hashes/conteos, permisos y reconfigurar Volume/Settings; alternativa Managed Volume. Mantener schedules bajo control durante cutover.
- V2: CI, bundles, pruebas regresión ZIP __MACOSX, política de correcciones de lotes y recovery de capturas parciales, auditoría grants/secretos, alertas, medición de costos, optimización de archivos pequeños, materialización BI si justificada.
- V3: SLAs, entornos separados, despliegue automatizado y observabilidad productiva. No confundir Free Edition con plataforma de producción.

## Defensa (10 min)
1 min problema; 2 arquitectura; 4 demo pipeline, calidad y SCD2 (declarar limitación si no demostrada); 2 dashboard; 1 conclusiones.

Base documental: 01_PLAN_MAESTRO_V1_2026-12-01.md y logs/capturas del 02–03/12. No sustituye los contratos originales.
