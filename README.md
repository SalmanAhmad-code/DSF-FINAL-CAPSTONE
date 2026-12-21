# Tap Flow Time Study

**Course:** DSC293 — Data Science  
**Project:** Tap Flow Time Study  
**Team:** Salman Ahmad and Qasim Shabir

## Project overview

This project studies the time required to fill a known container volume from a tap. It explores how fill time relates to the tap, time slot, requested volume, and approximate valve opening. The prediction target is `fill_seconds`.

The project includes exploratory data analysis (EDA), regression/tree model comparison, and an interactive R Shiny dashboard.

## Team members

| Member | Registration number | Main contributions |
|---|---|---|
| Salman Ahmad | FA23-BSE-098 | Project planning, collection of real pilot readings, preparation of the synthetic training dataset, R analysis script, EDA charts, model training and comparison, and presentation preparation. |
| Qasim Shabir | FA23-BSE-091 | README and project documentation, CONTRIBUTIONS file, R Shiny dashboard, and repository folder organization. |

See [CONTRIBUTIONS.md](CONTRIBUTIONS.md) for the contribution summary.

## Dataset description

Two datasets are used for different purposes:

- **Synthetic training data:** `data/tap_flow_synthetic.csv` contains 168 synthetic records prepared for model training and exploratory analysis.
- **Real pilot readings:** `data/tap_flow-real.xlsx` contains 12 manually collected pilot observations from a house, hostel, and university. These observations are used to evaluate predictions; they are not described as synthetic training records.

The real pilot readings were collected on 20 December 2026. The synthetic dataset is not a record of those real measurements.

### Variables

| Variable | Description |
|---|---|
| `tap_code` | Identifier for the tap |
| `slot` | Time slot (for example, Morning_Peak, Midday, Evening_Peak, Night) |
| `volume_L` | Container volume in litres |
| `fill_seconds` | Observed or generated time to fill the volume, in seconds |
| `valve_band` | Approximate valve opening band |

Valve bands mean: **Quarter** = valve opened about one quarter; **Half** = valve opened about half; **Full** = valve fully open.

## Analysis and model results

The analysis compares a mean baseline, Linear Regression, Decision Tree, and Random Forest. The supplied model comparison results are:

| Model | MAE (seconds) | RMSE (seconds) |
|---|---:|---:|
| Baseline (mean) | 11.83 | 22.34 |
| Linear Regression | **1.84** | **2.64** |
| Decision Tree | 8.67 | 20.35 |
| Random Forest | 8.98 | 20.14 |

Lower MAE and RMSE indicate lower prediction error. Linear Regression has the lowest reported errors on the 12 real pilot readings and is therefore used for the dashboard prediction panel. These values are the supplied results in `results/model_results.csv`; they are not presented as newly rerun results.

## Repository structure

```text
.
├── data/
│   ├── tap_flow_synthetic.csv
│   └── tap_flow-real.xlsx
├── dashboard/
│   └── app.R
├── results/
│   ├── model_results.csv
│   ├── chart1_fill_time_by_tap.png
│   ├── chart2_volume_vs_fill_time.png
│   └── chart3_fill_time_by_slot.png
├── reports/
│   └── README.md
├── src/
│   └── tap_flow_analysis.R
├── Docs/
└── CONTRIBUTIONS.md
```

## Run the analysis

Open the repository root as the R working directory and run:

```r
source("src/tap_flow_analysis.R")
```

The script reads the two files from `data/`, saves EDA charts to `results/`, and writes the model comparison CSV to `results/model_results.csv`.

Required R packages: `readxl`, `rpart`, and `randomForest`. The script installs missing packages when needed.

## Run the Shiny dashboard

From the repository root in R or RStudio:

```r
shiny::runApp("dashboard")
```

Required dashboard packages: `shiny`, `ggplot2`, and `readxl`.

The dashboard provides interactive tap/slot filters, summary KPI cards, EDA charts, the supplied model comparison table, and a Linear Regression prediction panel. Prediction inputs should be selected from the available training-data categories.

## Limitations

- The real evaluation sample contains only 12 pilot observations, so the reported performance should be interpreted cautiously.
- The training dataset is synthetic; model performance on these records does not establish performance across all real-world taps or conditions.
- Valve opening bands are approximate categories, not precision flow-rate measurements.
- Results may not generalize to taps, containers, or conditions not represented by the available data.
