# Bike-Share Demand Planning | MySQL

**Business question:** When should a bike-share operator test extra staffing or availability checks?

This project analyzes hourly Capital Bikeshare counts to compare working days with non-working days, separate registered and casual riders, and see how demand differed in wet weather.

![Hourly demand on working and non-working days](docs/preview.png)

## Key findings

| Finding | What to test |
| --- | --- |
| Working-day demand peaked at **17:00**, averaging **525.3 trips per observed hour**. | Test a readiness check before the evening commute. |
| On non-working days, including holidays, the peak was **13:00**, at **372.7 trips per observed hour**. Casual riders made up a larger share of that peak. | Test midday coverage separately instead of copying the commute schedule. |
| Matched wet hours had **44.8% lower average demand on working days** and **48.9% lower on non-working days**. | Include weather in planning, but validate on recent data before changing coverage. |

## Run in MySQL Workbench

Use MySQL Server **8.0.19+**. Workbench alone does not run a database.

1. Run [01_schema_mysql.sql](sql/01_schema_mysql.sql) to create a separate `bikeshare_portfolio` practice schema.
2. Run [03_load_mysql.generated.sql](outputs/03_load_mysql.generated.sql) to load the included historical data. Rerunning the same load won't duplicate rows.
3. Select the `bikeshare_portfolio` schema and run [02_analysis.sql](sql/02_analysis.sql) one section at a time.
4. Compare your results with the [CSV exports](outputs/). The data quality query should return **17,379 observed hours**, **3,292,679 trips**, and **zero** rows where the rider counts don't add up.

The analysis queries were verified in SQLite. The MySQL-specific schema and loader are included but were not run on a MySQL server during preparation.

## SQL skills demonstrated

- **Data quality:** Check the observation grain and reconcile registered plus casual rentals against total rentals.
- **Aggregation:** Compare average demand per observed hour, rather than summing hours with unequal observation counts.
- **CTEs and window functions:** Rank peak hours by day type and calculate a historical 90th-percentile demand benchmark.
- **Matched comparisons:** Compare wet and clear observations within the same year-month, hour, and day type; require at least three clear observations per comparison group.

## Limits

One row represents one observed systemwide date and hour, not an individual rental or station. Missing hours are not treated as zero. The 2011–2012 data cannot identify station shortages or establish that weather caused lower demand. Validate with current station inventory and availability before changing operations.

## Dataset

[UCI Bike Sharing dataset](https://archive.ics.uci.edu/dataset/275/bike-sharing-dataset), Hadi Fanaee-T (2013), [DOI 10.24432/C5W894](https://doi.org/10.24432/C5W894), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The original [hour.csv](data/hour.csv) and full [data attribution](DATA-SOURCES.md) are included.
