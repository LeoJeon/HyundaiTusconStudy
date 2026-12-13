# Hyundai Tucson forecast comparison

Forecasting extension for the original HyundaiTusconStudy repository.
Source: https://github.com/LeoJeon/HyundaiTusconStudy
Downloaded 2026-12-13: eda/EDA.qmd and eda/tucson_us_monthly.csv.

## Run

Open this folder in RStudio. Install required packages once:

```r
install.packages(c("forecast", "ggplot2", "knitr", "base64enc", "randomForest"))
source("run_models.R")
```

Or run `Rscript run_models.R`. R 4.6.1 and forecast 9.0.2 were used.
Original EDA additionally needs tidyverse, corrplot, car, scales and knitr. The reproduction wrapper substitutes only the unavailable corrplot display with a base R heatmap.

## Evaluation design

- 70 monthly observations, January 2021–October 2026.
- Initial training: 36 months. Expanding-window validation predicts January 2024–October 2025 (22 one-step forecasts).
- Lock the model using validation RMSE before inspecting test scores.
- Expanding-window test predicts November 2025–October 2026 (12 one-step forecasts). Earlier test observations become training data only after their month occurs. This simulates monthly updating.
- Separate fixed-origin test: train through October 2025 once, predict all next 12 months without updates. This is a different forecasting task, reported separately.
- No random split; no contemporaneous sales shares or industry totals; preprocessing and fitting occur within each origin.
- SalesLags: trend, calendar month, sales lags 1 and 12. LaggedMarket adds industry sales and production lagged two months. Multi-step LaggedMarket assumes unknown external variables stay at last known value.
- Ten candidate models; no test-driven tuning. AutoARIMA/ETS select internal structures on each training window only.
- Final selected model is refit on all 70 observations and forecasts November 2026–October 2027. As of the run date, November 2026 has elapsed but its actual is absent; this remains an October-origin forecast.

## Limits

Data provenance and historical publication vintages have not been independently verified. Two-month macro lags reduce publication-delay risk but do not remove revisions or guarantee real-time availability. Full-sample EDA predates this exercise, so this is retrospective evaluation, not a prospectively registered experiment. Twelve test observations do not establish a universally best model. Model intervals, where present, do not include data-quality or structural-break uncertainty. Preserve negative interval bounds if any rather than claiming bounded intervals.

All raw predictions, metrics, final model, warnings, session information and charts are in results/. Original EDA text remains unchanged; see reproduction notes for any compatibility adaptations.

## Contribution record

Developed with ChatGPT/Codex assistance at the contributor’s request. RStudio runs and generated output are recorded separately from code changes. Commit dates reflect actual work; no historical activity was reconstructed.

Open HyundaiTusconStudy.Rproj, then run `source("run_in_rstudio.R")` to reproduce the EDA, model comparison, and HTML report in RStudio.

## Random forest extension

RandomForest uses the same six predictors as LaggedMarket: trend, calendar month, sales lags 1 and 12, industry sales and production lagged two months. Settings are fixed at ntree=500, mtry=2, nodesize=5, maxnodes=8, with seed 20261213 + training-window length. No test-based hyperparameter search was used. The initial 36-month window leaves only 24 usable rows after lagging.

Multi-step forecasts recursively use predicted sales; unknown external values stay at their last observed levels. The refitted forest and its 12-month forecasts are saved separately in results/. No prediction intervals are claimed for the forest.

The original nine-model test results were already inspected before this extension, so the new comparison is exploratory reuse of the test period, not an untouched confirmatory holdout. Extra months are needed for independent verification.

## CPI extension

Added LaggedMarketCPI and RandomForestCPI, for 12 total candidates. Each adds only CPI level lagged two months to its matching model, preserving all other settings and evaluation dates. Future unknown CPI is held at the latest observed value, as with other external variables. CPI is not contemporaneous with the target and is not interpreted causally. Collinearity with trend, publication revisions, imputation and reuse of the already-inspected test period remain limitations. The forecast starts at October 2026; these are conditional forecasts, not current actuals.
