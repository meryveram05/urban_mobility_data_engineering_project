# 13 pilares E2E Databricks — aplicación V1

**Corte documental:** 03-12-2026 (Lima). MVP V1 funcional y dashboard publicado; cierre de entrega pendiente. Evidencia: logs y capturas compartidos, no inspección directa del workspace ni del Git remoto. Los datos operativos cambian.

**Ubicaciones:** código en Databricks Workspace > Users > cuenta propietaria > Drafts > urban_mobility_data_engineering_project (rutas de código relativas a esta raíz); repositorio GitHub > meryveram05 > urban_mobility_data_engineering_project > main. Tablas en Databricks Unity Catalog > Catalog Explorer > urban_mobility_dev > schema > objeto. RAW en UC > urban_mobility_dev > landing > raw_files (`/Volumes/urban_mobility_dev/landing/raw_files`), respaldado por AWS S3 > Buckets > alumno-mvera-datos > urban-mobility > v1 > dev > raw. Jobs en Databricks > Jobs & Pipelines; BI en Databricks > Dashboards > Urban Mobility Intelligence — Chicago.
Adaptación de los 13 nombres del material original y del documento 06_PILARES_E2E_DATABRICKS_V1_2026-12-01.pdf, no transcripción literal.

| Pilar | Aplicación concreta V1 | Evidencia y límite |
|---|---|---|
| 1. Arquitectura de datos | Lakehouse + Medallion + ELT | RAW → Bronze → Silver → Gold → Semantic → BI ejecutado |
| 2. Sistemas Distribuidos | Spark/PySpark y Serverless SQL | Job real 2m33s, Bronze 2.4M; sin benchmark ni Photon explícito |
| 3. DataOps | Git Folder, uv, dbt, Jobs | checkpoint 05560f3; CI, bundles, rollback pendientes |
| 4. Gobierno y Seguridad | UC DEV, External Volume, IAM, BI restringido | acceso probado; least privilege y grants por auditar, migración pendiente |
| 5. Diseño de Software | Settings, src layout, función ZIP, tests | modularización parcial; regresión __MACOSX y validador por refactorizar |
| 6. Storage | S3 originales, Delta tablas | SHA256, DESCRIBE DETAIL; OPTIMIZE/clustering no demostrados |
| 7. Integración / Ingesta | Python HTTP, ZIP/JSON, manifiestos, schedules | 3 meses, GBFS horario; Auto Loader/Connect/CDC no implementados ni necesarios en V1 |
| 8. Modelado de Datos | Kimball, dim_date, dim_station SCD2, dos facts | tests Gold PASS; sin transición SCD2 observada |
| 9. Procesamiento | SQL/dbt y PySpark Bronze | 18 modelos, casts, reglas y as-of; no afirmar MERGE dbt incremental |
| 10. Orquestación | Lakeflow Jobs único | cuatro jobs previstos/configurados, DAG D manual PASS y B scheduler probado; C/D automático por verificar |
| 11. Fiabilidad | manifests, hashes, replay, cuarentena y tests | 33 tests dbt PASS; 63 reglas declaradas no equivalen a 63 implementadas; recuperación parcial pendiente |
| 12. Observabilidad | logs, lineage visible en Jobs, conteos y freshness BI | 902 reportes antiguos; alertas/system tables/SLA no certificados |
| 13. Servicio y Consumo | SQL Warehouse 2XS, AI/BI, Vega-Lite | dashboard publicado 3 páginas; permisos externos/exportación y caché pendientes |

## Qué evitar
Clúster permanente, datos duplicados sin valor, permisos indiscriminados, sobrescritura histórica, joins con atributos futuros, sumar stocks entre instantes, exponer secretos, prometer SLA sin evidencia. Usar herramientas adicionales solo si aportan valor.

## Pendientes de aceptación / V2
- P0: reconciliar frescura y conteos de calidad, verificar filtros cruzados y acceso del jurado; comprobar run programado D y C; exportar PDF y `.lvdash.json` desde Databricks, verificar y respaldar; commit/push revisado.
- P0 académico: demostrar cambio SCD2 en datos sintéticos aislados (sin modificar tablas reales); medir Delta antes/después o justificar no optimizar; registrar resultados, no inventarlos.
- P0 continuidad: confirmar vencimiento AWS Student (previsto inicios de enero 2027), copiar RAW y manifests, validar hashes/conteos, permisos y reconfigurar Volume/Settings; alternativa Managed Volume. Mantener schedules bajo control durante cutover.
- V2: CI, bundles, pruebas regresión ZIP __MACOSX, política de correcciones de lotes y recovery de capturas parciales, auditoría grants/secretos, alertas, medición de costos, optimización de archivos pequeños, materialización BI si justificada.
- V3: SLAs, entornos separados, despliegue automatizado y observabilidad productiva. No confundir Free Edition con plataforma de producción.
