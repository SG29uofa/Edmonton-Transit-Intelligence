import pandas as pd
import geopandas as gpd

neighbourhood_population = pd.read_csv(
    r"../Data/Processed/neighbourhood_population.csv",
    dtype={"neighbourhood_id": str}
)

stop_service = pd.read_csv(
    r"../Data/Processed/stop_service_summary.csv",
    dtype={"stop_id": str}
)


#print(gpd.__version__)
#print(neighbourhood_population.shape)
#print(neighbourhood_population.columns)
neighbourhood_population["geometry"] = gpd.GeoSeries.from_wkt(
    neighbourhood_population["geometry"]
)

neighbourhood_gdf = gpd.GeoDataFrame(
    neighbourhood_population,
    geometry="geometry"
)
#print(neighbourhood_gdf.geom_type.value_counts())
#print(neighbourhood_gdf.total_bounds)
#print(neighbourhood_gdf.is_valid.value_counts())

neighbourhood_gdf = neighbourhood_gdf.set_crs("EPSG:4326")
#print(neighbourhood_gdf.crs)

neighbourhood_gdf.to_file(
    r"../Data/Processed/neighbourhood_population.geojson",
    driver="GeoJSON"
)

#print(stop_service.shape)
#print(stop_service.columns)

stop_gdf = gpd.GeoDataFrame(
    stop_service,
    geometry=gpd.points_from_xy(
        stop_service["stop_lon"],
        stop_service["stop_lat"]
    ),
    crs="EPSG:4326"
)

#print(stop_gdf.shape)
#print(stop_gdf.geom_type.value_counts())
#print(stop_gdf.crs)
#print(stop_gdf.is_valid.value_counts())

stop_neighbourhood = gpd.sjoin(
    stop_gdf,
    neighbourhood_gdf[["neighbourhood_id", "neighbourhood_name", "geometry"]],
    how="left",
    predicate="within"
)

#print(stop_neighbourhood.shape)
#print(stop_neighbourhood["neighbourhood_id"].isna().sum())
#print(stop_neighbourhood["neighbourhood_id"].notna().sum())
#print(stop_neighbourhood["stop_id"].duplicated().sum())

unmatched_stops = stop_neighbourhood[
    stop_neighbourhood["neighbourhood_id"].isna()
]

#print(unmatched_stops[["stop_id", "stop_name", "stop_lat", "stop_lon"]].to_string(index=False))

matched_stops = stop_neighbourhood[stop_neighbourhood["neighbourhood_id"].notna()].copy()

#print(matched_stops.shape)
#print(matched_stops["neighbourhood_id"].nunique())

neighbourhood_service = matched_stops.groupby("neighbourhood_id").agg(
    total_stops=("stop_id", "nunique"),
    weekday_service=("avg_weekday_boardings", "sum"),
    weekend_service=("avg_weekend_boardings", "sum")
).reset_index()

#print(neighbourhood_service.shape)
#print(neighbourhood_service.head(10))

neighbourhood_analysis = neighbourhood_gdf.merge(
    neighbourhood_service,
    on="neighbourhood_id",
    how="left"
)

neighbourhood_analysis["total_stops"] = neighbourhood_analysis["total_stops"].fillna(0).astype(int)

neighbourhood_analysis["weekday_service"] = neighbourhood_analysis["weekday_service"].fillna(0)

neighbourhood_analysis["weekend_service"] = neighbourhood_analysis["weekend_service"].fillna(0)

#print(neighbourhood_analysis.shape)
#print(neighbourhood_analysis["total_stops"].sum())
#print((neighbourhood_analysis["total_stops"] == 0).sum())
#print(neighbourhood_analysis["population"].isna().sum())

neighbourhood_analysis["stops_per_1000"] = (
    neighbourhood_analysis["total_stops"] /
    neighbourhood_analysis["population"] * 1000
).round(2)

neighbourhood_analysis["weekday_service_per_1000"] = (
    neighbourhood_analysis["weekday_service"] /
    neighbourhood_analysis["population"] * 1000
).round(2)

neighbourhood_analysis["weekend_service_per_1000"] = (
    neighbourhood_analysis["weekend_service"] /
    neighbourhood_analysis["population"] * 1000
).round(2)

print(neighbourhood_analysis.shape)

print(neighbourhood_analysis[
    ["stops_per_1000", "weekday_service_per_1000",
     "weekend_service_per_1000"]
].describe())

no_stop_neighbourhoods = neighbourhood_analysis[
    (neighbourhood_analysis["total_stops"] == 0) &
    (neighbourhood_analysis["population"] > 0)
]

print(no_stop_neighbourhoods[
    ["display_name", "population", "ward"]
].to_string(index=False))

#print("Total neighbourhoods:", len(no_stop_neighbourhoods))
#print("Total population:", no_stop_neighbourhoods["population"].sum())

neighbourhood_projected = neighbourhood_analysis.to_crs("EPSG:26912")

stops_projected = stop_gdf.to_crs("EPSG:26912")

print(neighbourhood_projected.crs)
print(stops_projected.crs)
print(neighbourhood_projected.total_bounds)
print(stops_projected.total_bounds)

weekday_stops = stops_projected[
    stops_projected["avg_weekday_boardings"] > 0
].copy()

weekend_stops = stops_projected[
    stops_projected["avg_weekend_boardings"] > 0
].copy()

print("Weekday active stops:", len(weekday_stops))
print("Weekend active stops:", len(weekend_stops))

weekday_buffer_400 = weekday_stops.geometry.buffer(400).union_all()

weekday_buffer_800 = weekday_stops.geometry.buffer(800).union_all()

weekend_buffer_400 = weekend_stops.geometry.buffer(400).union_all()

weekend_buffer_800 = weekend_stops.geometry.buffer(800).union_all()

print(weekday_buffer_400.geom_type)
print(weekday_buffer_800.geom_type)
print(weekend_buffer_400.geom_type)
print(weekend_buffer_800.geom_type)

neighbourhood_projected["area_m2"] = neighbourhood_projected.geometry.area

neighbourhood_projected["weekday_400m_pct"] = (
    neighbourhood_projected.geometry.intersection(weekday_buffer_400).area /
    neighbourhood_projected["area_m2"] * 100
).round(2)

neighbourhood_projected["weekday_800m_pct"] = (
    neighbourhood_projected.geometry.intersection(weekday_buffer_800).area /
    neighbourhood_projected["area_m2"] * 100
).round(2)

neighbourhood_projected["weekend_400m_pct"] = (
    neighbourhood_projected.geometry.intersection(weekend_buffer_400).area /
    neighbourhood_projected["area_m2"] * 100
).round(2)

neighbourhood_projected["weekend_800m_pct"] = (
    neighbourhood_projected.geometry.intersection(weekend_buffer_800).area /
    neighbourhood_projected["area_m2"] * 100
).round(2)

print(neighbourhood_projected.shape)

print(neighbourhood_projected[
    ["weekday_400m_pct", "weekday_800m_pct",
     "weekend_400m_pct", "weekend_800m_pct"]
].describe())

print("Invalid weekday coverage:",
      (neighbourhood_projected["weekday_400m_pct"] >
       neighbourhood_projected["weekday_800m_pct"]).sum())

print("Invalid weekend coverage:",
      (neighbourhood_projected["weekend_400m_pct"] >
       neighbourhood_projected["weekend_800m_pct"]).sum())

print("Invalid neighbourhood area:",
      (neighbourhood_projected["area_m2"] <= 0).sum())

print("Invalid geometry:",
      (~neighbourhood_projected.geometry.is_valid).sum())

potential_gaps = neighbourhood_projected[
    (neighbourhood_projected["total_stops"] == 0) &
    (neighbourhood_projected["population"] > 0)
].copy()

potential_gaps = potential_gaps.sort_values("weekday_400m_pct")

print(potential_gaps[
    ["display_name", "population",
     "weekday_400m_pct", "weekday_800m_pct",
     "weekend_400m_pct", "weekend_800m_pct"]
].to_string(index=False))

low_coverage = neighbourhood_projected[
    (neighbourhood_projected["population"] > 0) &
    (neighbourhood_projected["weekday_800m_pct"] < 25)
].copy()

low_coverage = low_coverage.sort_values("population", ascending=False)

print(low_coverage[
    ["display_name", "population", "total_stops",
     "weekday_400m_pct", "weekday_800m_pct"]
].to_string(index=False))

print("Total neighbourhoods:", len(low_coverage))

print("Combined population:", low_coverage["population"].sum())

print("\n1. LOW COVERAGE NEIGHBOURHOODS")

print(low_coverage[
    ["display_name", "population", "total_stops",
     "weekday_400m_pct", "weekday_800m_pct",
     "weekend_400m_pct", "weekend_800m_pct"]
].to_string(index=False))


print("\n2. LOW COVERAGE NEIGHBOURHOODS WITH INTERNAL STOPS")

print(low_coverage[
    low_coverage["total_stops"] > 0
][
    ["display_name", "population", "total_stops",
     "weekday_400m_pct", "weekday_800m_pct"]
].to_string(index=False))


neighbourhood_projected["weekend_service_reduction_pct"] = (
    (neighbourhood_projected["weekday_service"] -
     neighbourhood_projected["weekend_service"]) /
    neighbourhood_projected["weekday_service"].replace(0, float("nan")) * 100
).round(2)

neighbourhood_projected["coverage_reduction_400m"] = (
    neighbourhood_projected["weekday_400m_pct"] -
    neighbourhood_projected["weekend_400m_pct"]
).round(2)

neighbourhood_projected["coverage_reduction_800m"] = (
    neighbourhood_projected["weekday_800m_pct"] -
    neighbourhood_projected["weekend_800m_pct"]
).round(2)


print("\n3. WEEKEND SERVICE REDUCTION STATISTICS")

print(neighbourhood_projected[
    ["weekend_service_reduction_pct",
     "coverage_reduction_400m",
     "coverage_reduction_800m"]
].describe())


populated_neighbourhoods = neighbourhood_projected[
    neighbourhood_projected["population"] > 0
].copy()


print("\n4. TOP 10 WEEKEND COVERAGE REDUCTIONS")

print(populated_neighbourhoods.sort_values(
    "coverage_reduction_400m", ascending=False
)[
    ["display_name", "population",
     "weekday_400m_pct", "weekend_400m_pct",
     "coverage_reduction_400m"]
].head(10).to_string(index=False))


print("\n5. BOTTOM 10 WEEKDAY SERVICE PER 1000 RESIDENTS")

print(populated_neighbourhoods.sort_values(
    "weekday_service_per_1000"
)[
    ["display_name", "population", "total_stops",
     "weekday_service_per_1000", "weekday_800m_pct"]
].head(10).to_string(index=False))


print("\n6. TOP 10 WEEKDAY SERVICE PER 1000 RESIDENTS")

print(populated_neighbourhoods.sort_values(
    "weekday_service_per_1000", ascending=False
)[
    ["display_name", "population", "total_stops",
     "weekday_service_per_1000", "weekday_800m_pct"]
].head(10).to_string(index=False))


print("\n7. COVERAGE THRESHOLD SENSITIVITY")

for threshold in [10, 25, 50, 75]:
    selected = populated_neighbourhoods[
        populated_neighbourhoods["weekday_800m_pct"] < threshold
    ]

    print("Threshold:", threshold)
    print("Neighbourhoods:", len(selected))
    print("Combined population:", selected["population"].sum())
    print()


ward_summary = populated_neighbourhoods.groupby("ward").agg(
    neighbourhoods=("neighbourhood_id", "count"),
    population=("population", "sum"),
    total_stops=("total_stops", "sum"),
    weekday_service=("weekday_service", "sum"),
    weekend_service=("weekend_service", "sum"),
    mean_weekday_400m=("weekday_400m_pct", "mean"),
    mean_weekday_800m=("weekday_800m_pct", "mean"),
    mean_weekend_400m=("weekend_400m_pct", "mean"),
    mean_weekend_800m=("weekend_800m_pct", "mean")
).reset_index()

ward_summary["stops_per_1000"] = (
    ward_summary["total_stops"] /
    ward_summary["population"] * 1000
).round(2)

ward_summary["weekday_service_per_1000"] = (
    ward_summary["weekday_service"] /
    ward_summary["population"] * 1000
).round(2)

ward_summary["weekend_service_per_1000"] = (
    ward_summary["weekend_service"] /
    ward_summary["population"] * 1000
).round(2)

ward_summary = ward_summary.round(2)


print("\n8. WARD LEVEL SUMMARY")

print(ward_summary.sort_values(
    "mean_weekday_800m"
).to_string(index=False))


correlation = populated_neighbourhoods[
    ["population", "total_stops", "weekday_service",
     "stops_per_1000", "weekday_service_per_1000",
     "weekday_400m_pct", "weekday_800m_pct"]
].corr().round(3)


print("\n9. CORRELATION MATRIX")

print(correlation.to_string())


print("\n10. FINAL DATA QUALITY VALIDATION")

print("Dataset shape:", neighbourhood_projected.shape)

print("Duplicate neighbourhood IDs:",
      neighbourhood_projected["neighbourhood_id"].duplicated().sum())

print("Total population:",
      neighbourhood_projected["population"].sum())

print("Total stops:",
      neighbourhood_projected["total_stops"].sum())

print("Missing population:",
      neighbourhood_projected["population"].isna().sum())

print("Invalid geometry:",
      (~neighbourhood_projected.geometry.is_valid).sum())

print("Invalid neighbourhood area:",
      (neighbourhood_projected["area_m2"] <= 0).sum())

coverage_columns = [
    "weekday_400m_pct", "weekday_800m_pct",
    "weekend_400m_pct", "weekend_800m_pct"
]

print("Missing coverage values:",
      neighbourhood_projected[coverage_columns].isna().sum().sum())

print("Coverage values outside 0 to 100:",
      ((neighbourhood_projected[coverage_columns] < 0) |
       (neighbourhood_projected[coverage_columns] > 100)).sum().sum())

print("Invalid weekday coverage:",
      (neighbourhood_projected["weekday_400m_pct"] >
       neighbourhood_projected["weekday_800m_pct"]).sum())

print("Invalid weekend coverage:",
      (neighbourhood_projected["weekend_400m_pct"] >
       neighbourhood_projected["weekend_800m_pct"]).sum())

print("Weekday service reconciliation difference:",
      round(neighbourhood_projected["weekday_service"].sum() -
            matched_stops["avg_weekday_boardings"].sum(), 2))

print("Weekend service reconciliation difference:",
      round(neighbourhood_projected["weekend_service"].sum() -
            matched_stops["avg_weekend_boardings"].sum(), 2))

print("Ward population reconciliation difference:",
      ward_summary["population"].sum() -
      neighbourhood_projected["population"].sum())


neighbourhood_final = neighbourhood_projected.to_crs("EPSG:4326")

neighbourhood_final.to_file(
    r"../Data/Processed/neighbourhood_transit_analysis.geojson",
    driver="GeoJSON"
)

neighbourhood_final.drop(columns=["geometry"]).to_csv(
    r"../Data/Processed/neighbourhood_transit_analysis.csv",
    index=False
)

ward_summary.to_csv(
    r"../Data/Processed/ward_transit_summary.csv",
    index=False
)

low_coverage_final = neighbourhood_final[
    (neighbourhood_final["population"] > 0) &
    (neighbourhood_final["weekday_800m_pct"] < 25)
].sort_values("population", ascending=False)

low_coverage_final.drop(columns=["geometry"]).to_csv(
    r"../Data/Processed/low_coverage_neighbourhoods.csv",
    index=False
)

print("\n11. FINAL EXPORT SUMMARY")

print("Neighbourhood dataset:", neighbourhood_final.shape)
print("Ward summary:", ward_summary.shape)
print("Low coverage neighbourhoods:", low_coverage_final.shape)

print("\nALL FINAL DATASETS EXPORTED SUCCESSFULLY")