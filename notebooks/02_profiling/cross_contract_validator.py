print("VALIDATOR VERSION: E.3.5")

# BLOQUE 1.5.7.E.3 — Cross-contract Validation

# ============================================================
# 1. PRECONDICIONES
# ============================================================

assert len(loaded_contracts) == 4, (
    "Run block 1.5.7.E.1 first."
)

assert len(internal_validation_results) == 4

assert all(
    result["status"] == "PASS"
    for result in internal_validation_results
), "Internal validation must pass."

assert not internal_validation_errors


# ============================================================
# 2. RECUPERAR CONTRATOS
# ============================================================

divvy = loaded_contracts["divvy_trip_history"]

station_info = loaded_contracts[
    "gbfs_station_information"
]

station_status = loaded_contracts[
    "gbfs_station_status"
]

identity_mapping = loaded_contracts[
    "station_identity_mapping"
]

source_contracts = {
    "divvy_trip_history": divvy,
    "gbfs_station_information": station_info,
    "gbfs_station_status": station_status
}

cross_validation_results = []


# ============================================================
# 3. FUNCIONES AUXILIARES
# ============================================================

def check(condition, description):

    status = "PASS" if condition else "FAIL"

    cross_validation_results.append({
        "check": description,
        "status": status
    })

    print(f"[{status}] {description}")


def get_known_columns(contract):

    columns = (
        contract["schema"]["columns"]
        + contract["metadata"]["columns"]
        + contract["derived_columns"]["columns"]
    )

    names = {
        column["name"]
        for column in columns
    }

    names.update(
        column["silver_name"]
        for column in columns
        if "silver_name" in column
    )

    return names


def get_metadata_signature(contract):

    return {
        column["name"]: (
            column["type"].upper(),
            column["nullable"]
        )
        for column in contract["metadata"]["columns"]
    }


known_columns_by_source = {
    name: get_known_columns(contract)
    for name, contract in source_contracts.items()
}


print("--- CROSS-CONTRACT VALIDATION ---")


# ============================================================
# 4. VALIDAR REFERENCIAS A CONTRATOS
# ============================================================

print("\n--- 4. CONTRACT REFERENCES ---")

declared_sources = identity_mapping["sources"]

check(
    set(declared_sources) == set(source_contracts),
    "Expected source contracts declared"
)

for source_name, reference in declared_sources.items():

    referenced_contract = source_contracts.get(
        source_name
    )

    check(
        referenced_contract is not None,
        f"{source_name}: contract loaded"
    )

    if referenced_contract is None:
        continue

    referenced_path = (
        project_root / reference["contract_path"]
    )

    expected_path = (
        contracts_dir / f"{source_name}.yml"
    )

    check(
        referenced_path.is_file()
        and referenced_path.resolve()
        == expected_path.resolve(),
        f"{source_name}: contract path"
    )

    check(
        referenced_contract["contract"]["name"]
        == source_name,
        f"{source_name}: contract name"
    )

    check(
        str(reference["contract_version"])
        == str(
            referenced_contract["contract"]["version"]
        ),
        f"{source_name}: contract version"
    )


# ============================================================
# 5. VALIDAR BUSINESS KEYS Y SNAPSHOT KEYS
# ============================================================

print("\n--- 5. BUSINESS AND SNAPSHOT KEYS ---")

for source_name, contract in source_contracts.items():

    source_columns = {
        column["name"]
        for column in contract["schema"]["columns"]
    }

    source_key = contract["source"]["business_key"]

    if isinstance(source_key, dict):
        source_key = source_key["columns"]

    if isinstance(source_key, str):
        source_key = [source_key]

    reference_key = declared_sources[
        source_name
    ]["business_key"]

    check(
        bool(source_key)
        and set(source_key).issubset(source_columns),
        f"{source_name}: business key columns"
    )

    check(
        set(source_key) == set(reference_key),
        f"{source_name}: business key consistency"
    )


for source_name in [
    "gbfs_station_information",
    "gbfs_station_status"
]:

    contract = source_contracts[source_name]

    snapshot_key = contract["source"]["snapshot_key"]

    check(
        set(snapshot_key) == {
            "station_id",
            "capture_id"
        }
        and len(snapshot_key) == 2,
        f"{source_name}: expected snapshot key"
    )

    check(
        set(snapshot_key).issubset(
            known_columns_by_source[source_name]
        ),
        f"{source_name}: snapshot key columns"
    )


# ============================================================
# 6. VALIDAR METADATA COMPARTIDA GBFS
# ============================================================

print("\n--- 6. SHARED GBFS METADATA ---")

info_metadata = get_metadata_signature(
    station_info
)

status_metadata = get_metadata_signature(
    station_status
)

check(
    len(info_metadata) == 12,
    "Station Information: 12 metadata columns"
)

check(
    len(status_metadata) == 12,
    "Station Status: 12 metadata columns"
)

check(
    set(info_metadata) == set(status_metadata),
    "GBFS metadata column names match"
)

for column_name in sorted(
    set(info_metadata) | set(status_metadata)
):

    check(
        column_name in info_metadata
        and column_name in status_metadata
        and info_metadata[column_name]
        == status_metadata[column_name],
        f"Shared metadata: {column_name}"
    )


# ============================================================
# 7. VALIDAR REFERENCIAS DE INTEGRACION
# ============================================================

print("\n--- 7. INTEGRATION REFERENCES ---")

integration = identity_mapping["integration"]

cross_feed = integration["gbfs_cross_feed"]

left_source = cross_feed["left_source"]

right_source = cross_feed["right_source"]

check(
    left_source == "gbfs_station_status"
    and right_source == "gbfs_station_information",
    "GBFS join sources"
)

for join_key in cross_feed["join_keys"]:

    check(
        join_key["left_column"]
        in known_columns_by_source.get(
            left_source, set()
        ),
        "GBFS left join column exists"
    )

    check(
        join_key["right_column"]
        in known_columns_by_source.get(
            right_source, set()
        ),
        "GBFS right join column exists"
    )

    check(
        join_key["left_column"] == "station_id"
        and join_key["right_column"] == "station_id",
        "GBFS station_id join strategy"
    )


# Validar correspondencia Divvy-GBFS

primary_mapping = integration[
    "divvy_gbfs"
]["primary_mapping"]

for column_name in primary_mapping["divvy_columns"]:

    check(
        column_name
        in known_columns_by_source["divvy_trip_history"],
        f"Divvy mapping column: {column_name}"
    )

check(
    primary_mapping["gbfs_column"] == "short_name"
    and primary_mapping["gbfs_column"]
    in known_columns_by_source[
        "gbfs_station_information"
    ],
    "GBFS short_name mapping column"
)

check(
    primary_mapping["canonical_gbfs_identifier"]
    in known_columns_by_source[
        "gbfs_station_information"
    ],
    "Canonical GBFS identifier exists"
)


# ============================================================
# 8. VALIDAR REFERENCIAS DE REGLAS DQ
# ============================================================

print("\n--- 8. CROSS-SOURCE DQ REFERENCES ---")

cross_rules = identity_mapping[
    "data_quality"
]["rules"]

for rule in cross_rules:

    source_refs = rule["source_refs"]

    check(
        bool(source_refs)
        and set(source_refs).issubset(
            source_contracts
        )
        and len(source_refs) == len(set(source_refs)),
        f"{rule['id']}: source references"
    )


# ============================================================
# 9. VALIDAR REFERENCIAS DIMENSIONALES
# ============================================================

print("\n--- 9. DIMENSIONAL REFERENCES ---")

dimensional_model = identity_mapping[
    "dimensional_model"
]

dimension = dimensional_model["dimension"]

facts = dimensional_model["facts"]

dimension_columns = set(
    dimension["candidate_columns"]
)

check(
    dimension["surrogate_key"] in dimension_columns,
    "Dimension surrogate key declared"
)

check(
    dimension["durable_key"] in dimension_columns,
    "Dimension durable key declared"
)

check(
    dimension["surrogate_key"]
    != dimension["durable_key"],
    "Surrogate key differs from durable key"
)

check(
    {"valid_from", "valid_to", "is_current"}
    .issubset(dimension_columns),
    "SCD2 candidate temporal columns declared"
)


# Referencias de fct_trips

trip_fact = facts["fct_trips"]

check(
    trip_fact["business_key"] == ["ride_id"],
    "fct_trips business key"
)

trip_roles = trip_fact["station_dimension_roles"]

for role_name, role in trip_roles.items():

    check(
        role["source_identifier"]
        in known_columns_by_source["divvy_trip_history"],
        f"fct_trips {role_name}: source identifier"
    )

    check(
        role["temporal_reference"]
        in known_columns_by_source["divvy_trip_history"],
        f"fct_trips {role_name}: temporal reference"
    )

check(
    trip_roles["origin"]["foreign_key"]
    != trip_roles["destination"]["foreign_key"],
    "Distinct origin and destination foreign keys"
)


# Referencias de fct_station_snapshot

snapshot_fact = facts["fct_station_snapshot"]

check(
    set(snapshot_fact["business_key"])
    == set(station_status["source"]["snapshot_key"]),
    "Snapshot fact grain consistency"
)

check(
    snapshot_fact["foreign_key"]
    == dimension["surrogate_key"],
    "Snapshot foreign key references station key"
)

check(
    snapshot_fact["temporal_reference"]
    in known_columns_by_source["gbfs_station_status"],
    "Snapshot temporal reference"
)


# ============================================================
# 10. RECONCILIAR EVIDENCIAS DOCUMENTADAS
# ============================================================

print("\n--- 10. PROFILING EVIDENCE RECONCILIATION ---")

evidence = identity_mapping["profiling_evidence"]

referential = evidence[
    "gbfs_referential_integrity"
]

mapping = evidence["identifier_mapping"]

trip_coverage = evidence["trip_mapping_coverage"]

identities = evidence[
    "conceptual_identity_universe"
]


# 10.1 Capturas GBFS

check(
    station_info["profiling_evidence"]["total_rows"]
    == referential["information_record_count"],
    "Station Information record count"
)

check(
    station_status["profiling_evidence"]["total_rows"]
    == referential["status_record_count"],
    "Station Status record count"
)

check(
    referential["matched_station_count"]
    + referential["information_only_count"]
    == referential["information_record_count"],
    "Station Information reconciliation"
)

check(
    referential["matched_station_count"]
    + referential["status_only_count"]
    == referential["status_record_count"],
    "Station Status reconciliation"
)


# 10.2 Referencias de estaciones

check(
    mapping["matched_endpoints"]
    + mapping["unmatched_endpoints"]
    == mapping["eligible_endpoints"],
    "Eligible endpoints reconciliation"
)

check(
    mapping["eligible_endpoints"]
    + mapping["missing_id_endpoints"]
    == mapping["total_endpoints"],
    "Total endpoints reconciliation"
)

check(
    mapping["total_endpoints"]
    == trip_coverage["total_trips"] * 2,
    "Two station references per trip"
)

check(
    trip_coverage["total_trips"]
    == divvy["profiling_evidence"]["total_rows"],
    "Divvy total trips consistency"
)


# 10.3 Cobertura de viajes

trip_categories = [
    "both_matched",
    "start_only_matched",
    "end_only_matched",
    "neither_matched"
]

check(
    sum(
        trip_coverage[category]["trip_count"]
        for category in trip_categories
    ) == trip_coverage["total_trips"],
    "Trip mapping categories reconciliation"
)

check(
    2 * trip_coverage["both_matched"]["trip_count"]
    + trip_coverage["start_only_matched"]["trip_count"]
    + trip_coverage["end_only_matched"]["trip_count"]
    == mapping["matched_endpoints"],
    "Matched endpoints from trip categories"
)


# 10.4 Identidades candidatas

check(
    identities["divvy_only"]
    + identities["shared_candidate_identities"]
    == mapping["divvy_distinct_ids"],
    "Divvy candidate identity reconciliation"
)

check(
    identities["gbfs_only"]
    + identities["shared_candidate_identities"]
    == mapping["gbfs_station_count"],
    "GBFS candidate identity reconciliation"
)

check(
    identities["divvy_only"]
    + identities["shared_candidate_identities"]
    + identities["gbfs_only"]
    == identities["candidate_identity_count"],
    "Conceptual identity universe reconciliation"
)


# ============================================================
# 11. RESUMEN FINAL
# ============================================================

cross_validation_errors = [
    result
    for result in cross_validation_results
    if result["status"] == "FAIL"
]

passed_cross_checks = sum(
    result["status"] == "PASS"
    for result in cross_validation_results
)

print("\n--- CROSS-CONTRACT VALIDATION SUMMARY ---")

print(
    f"Checks executed: "
    f"{len(cross_validation_results)}"
)

print(f"Checks passed: {passed_cross_checks}")

print(
    f"Checks failed: {len(cross_validation_errors)}"
)

if cross_validation_errors:
    print("Failed checks:")
    for error in cross_validation_errors:
        print(f"- {error['check']}")

    print("\n--- VALIDATION ERRORS ---")

    for error in cross_validation_errors:
        print(f"- {error['check']}")

    print("\nCROSS-CONTRACT CHECKS: FAILED")

else:

    print("\nCROSS-CONTRACT CHECKS: PASSED")


assert not cross_validation_errors, (
    "Cross-contract validation failed."
)