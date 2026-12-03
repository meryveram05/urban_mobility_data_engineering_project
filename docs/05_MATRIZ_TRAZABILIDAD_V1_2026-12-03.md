# Matriz de trazabilidad — V1

**Corte documental:** 03-12-2026 (Lima). MVP V1 funcional y dashboard publicado; cierre de entrega pendiente. Evidencia: logs y capturas compartidos, no inspección directa del workspace ni del Git remoto. Los datos operativos cambian.

**Ubicaciones:** código en Databricks Workspace > Users > cuenta propietaria > Drafts > urban_mobility_data_engineering_project (rutas de código relativas a esta raíz); repositorio GitHub > meryveram05 > urban_mobility_data_engineering_project > main. Tablas en Databricks Unity Catalog > Catalog Explorer > urban_mobility_dev > schema > objeto. RAW en UC > urban_mobility_dev > landing > raw_files (`/Volumes/urban_mobility_dev/landing/raw_files`), respaldado por AWS S3 > Buckets > alumno-mvera-datos > urban-mobility > v1 > dev > raw. Jobs en Databricks > Jobs & Pipelines; BI en Databricks > Dashboards > Urban Mobility Intelligence — Chicago.
| ID / requisito | Evidencia de aceptación | Ubicación relativa o plataforma | Estado |
|---|---|---|---|
| F0 HTTP / storage | HTTP 200, marker y hash | notebooks/00_discovery; UC Volume | Validado PoC |
| F1 profiling Divvy | 768705 × 13; unicidad piloto | notebooks/02_profiling/01_profile_divvy | Validado piloto |
| F1 GBFS | 2084 por feed; 902 reportes antiguos | notebooks/02_profiling/02_profile_gbfs | Validado piloto |
| F1 contratos | 4 YAML, 63 reglas: 7 FAIL, 20 QUARANTINE, 25 WARN, 11 MONITOR; 82/82 controles cruzados | docs/contracts; cross_contract_validator.py | Documental |
| F2 configuración | Settings, UC DEV, readiness HTTP meses | notebooks/01_setup; src/urban_mobility/config.py | Validado MVP |
| F3 GBFS | manifest, hashes; Job B scheduler exitoso | notebooks/03_ingestion/01_ingest_gbfs; Jobs | Validado MVP |
| F3 Divvy | 3 lotes 2407458; incremental SKIPPED ×3, noviembre 404 | notebooks/03_ingestion/02_ingest_divvy | Validado notebook; schedule pendiente evidencia |
| F3 ZIP | 6 tests previos al fix __MACOSX | tests/unit/test_divvy.py | Regresión pendiente |
| F4 Bronze Divvy | 2407458, replay SKIPPED ×3, Delta 3 files/74205660 bytes | UC > bronze > raw_divvy_trips | Validado |
| F4 Bronze GBFS | 6255 info +35445 status, recuperación 7 skip/10 nuevas | UC > bronze > raw_gbfs_* | Validado |
| F5 Silver | 11 tests PASS, 4 tablas y 3 vistas | dbt/urban_mobility_mvp/models/silver | Validado |
| F6 Gold | 22 tests PASS, 4 tablas y 1 vista | dbt/urban_mobility_mvp/models/gold | Validado |
| F6 SCD2 | intervalos y current version PASS; 2085 identidades sin cambio | UC > gold > dim_station | Lógica validada; transición pendiente |
| F7 semántica | 6 vistas creadas, business validation SUCCESS | UC > semantic | Validado creación |
| F8 DAG | run 260493027847289, 3 tasks PASS, 2m33s | Jobs > urban-mobility-transform-mvp | Validado manual |
| F8 schedule D | cron 0 20 0,6,12,18 * * ? UTC | mismo Job | Configurado; ejecución automática por verificar |
| F8 optimización | DESCRIBE DETAIL Bronze, sin benchmark | UC > bronze | Parcial |
| F9 BI | tres páginas publicadas, 7 datasets; filtro temporal recuperado | Dashboards > Urban Mobility Intelligence — Chicago | Publicado; QA parcial |
| F9 reconciliación | calidad 2459583, nueva captura 00:05 UTC | página 03 vs página 02 | Diferencia temporal por investigar |
| F10 Git | checkpoint 05560f3, no push final demostrado | GitHub > repo > main | Parcial |
| F10 exportaciones | PDF/JSON/video | docs/deliverables; dashboards | Pendiente |
| Continuidad AWS | vencimiento aproximado enero | AWS S3 / UC | Pendiente crítico |

## Nueve requisitos del tutor
| Requisito | Estado de aceptación |
|---|---|
| Bronze | Validado |
| Silver | Validado |
| Gold | Validado |
| SCD2 | Implementado, falta demostrar transición |
| Calidad | 33 tests aprobados en ejecuciones de validación; cobertura limitada |
| Orquestación | DAG manual y schedule B probados; otros runs pendientes |
| Optimización | Evidencia base; medición/justificación pendiente |
| Dashboard | Publicado, QA final pendiente |
| Documentación | Actualización preparada; entrega y push pendientes |

## Reconciliación de corte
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

## Pendientes de aceptación / V2
- P0: reconciliar frescura y conteos de calidad, verificar filtros cruzados y acceso del jurado; comprobar run programado D y C; exportar PDF y `.lvdash.json` desde Databricks, verificar y respaldar; commit/push revisado.
- P0 académico: demostrar cambio SCD2 en datos sintéticos aislados (sin modificar tablas reales); medir Delta antes/después o justificar no optimizar; registrar resultados, no inventarlos.
- P0 continuidad: confirmar vencimiento AWS Student (previsto inicios de enero 2027), copiar RAW y manifests, validar hashes/conteos, permisos y reconfigurar Volume/Settings; alternativa Managed Volume. Mantener schedules bajo control durante cutover.
- V2: CI, bundles, pruebas regresión ZIP __MACOSX, política de correcciones de lotes y recovery de capturas parciales, auditoría grants/secretos, alertas, medición de costos, optimización de archivos pequeños, materialización BI si justificada.
- V3: SLAs, entornos separados, despliegue automatizado y observabilidad productiva. No confundir Free Edition con plataforma de producción.
