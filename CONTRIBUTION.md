# Forecasting contribution

Contributor: Roger (commit email supplied by contributor: ben118765@gmail.com).
Base repository: LeoJeon/HyundaiTusconStudy, base revision 43020ce.
Branch: forecast/roger-model-comparison.

## Work performed

- Added nine forecasting candidates and expanding-window evaluation.
- Selected the model using 22 validation months before evaluating the final 12 months.
- Compared one-month forecasts with a separate fixed-origin 12-month scenario.
- Excluded contemporaneous target-derived market shares and unknown current-month external variables.
- Executed the original EDA calculations, using a plot-only compatibility replacement for corrplot.
- Added reproducible R scripts, metrics, raw predictions, charts and a Chinese HTML report.

## Evidence

Open `HyundaiTusconStudy.Rproj` in RStudio and run:

```r
source("run_in_rstudio.R")
```

`results/diagnostics/run_RStudio.log` records the real start/completion times, working directory and `RSTUDIO=1` context. `results/diagnostics/sessionInfo.txt` records the actual R environment. Prediction-level CSV files allow recomputing every reported error metric. Source checksums identify the input files.

The source and execution results are committed as separate changes because they represent implementation and actual execution. Dates are the actual dates of this work.

## Random forest extension

Added RandomForest as a tenth model using the same historical features as LaggedMarket. Fixed small-sample settings before the run; retained the same chronological validation/test periods. Executed in RStudio and updated the comparison report. See Git history for actual implementation and execution commits. The already-inspected test period is explicitly treated as exploratory for this extension.

## CPI extension

Added LaggedMarketCPI and RandomForestCPI, for 12 total candidates. Each adds only CPI level lagged two months to its matching model, preserving all other settings and evaluation dates. Future unknown CPI is held at the latest observed value, as with other external variables. CPI is not contemporaneous with the target and is not interpreted causally. Collinearity with trend, publication revisions, imputation and reuse of the already-inspected test period remain limitations. The forecast starts at October 2026; these are conditional forecasts, not current actuals.


## Regression diagnostics extension

Added conventional OLS coefficient tables, full native summaries, VIF/GVIF and residual diagnostics for LaggedMarket and LaggedMarketCPI at two explicit estimation scopes: all 70 raw months and the first 58 raw months before testing. Sales lag 12 leaves 58 and 46 usable observations respectively. Outputs distinguish in-sample estimation from rolling test forecasts, and flag collinearity and serial correlation rather than claiming all assumptions pass.

Executed with local Rscript. Independently reproduced all 48 saved rolling forecasts for LaggedMarket, LaggedMarketCPI, STL_ETS and SeasonalNaive within 1e-6 vehicles. Added a three-series slide chart, PNG/PDF residual plots, saved models, input snapshots and execution logs under results/regression_diagnostics. Existing prediction outputs and attribution remain intact.

## Data and EDA contribution

Contributor: Eddy.

### Work performed

- Collected Hyundai Tucson US monthly retail sales and US macro series from FRED, and built the 70-month dataset `data/tucson_us_monthly.csv` (Jan 2021 – Oct 2026).
- Aligned all series to monthly frequency, linearly interpolated CPI and unemployment for Oct 2025 (not published during the government shutdown) and flagged them in `imputed_2025_10`.
- Left out Hyundai total sales and market shares as predictors, because they are computed from Tucson sales and would leak the target.
- Wrote the EDA in `eda/EDA.qmd`: data quality checks, descriptive statistics, trend, distribution, STL seasonality, outliers and autocorrelation, raw and detrended correlations, multicollinearity and lagged correlations.
- Wrote the conclusion and operations recommendations, built the final slides.
