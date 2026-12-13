# 迴歸診斷 / Regression diagnostics

## 先看這三項 / Start here

| 內容 / Content | 入口 / Link |
|---|---|
| 全部係數、VIF、檢定與解讀 / Full results and interpretation | [完整報告](Regression_Diagnostics.md) |
| 簡報三線圖 / Three-line slide chart | [Actual / LaggedMarket / SeasonalNaive](figures/test_forecast_three_lines.png) |
| 12 個月實際與預測 / Monthly actual and predicted sales | [CSV](tables/test_actual_predictions_2025-11_2026-10.csv) |

![Actual vs forecasts](figures/test_forecast_three_lines.png)

## 中文重點

- `final_all70`：使用 2021/01–2026/10 的全部 70 月資料，扣除 lag12 後實際估計 58 筆。這是樣本內係數與診斷，包含測試月份。
- `pretest_first58`：只使用 2021/01–2025/10，實際估計 46 筆，供測試前模型解讀。
- 全樣本 LaggedMarket R² = 0.7557、Adjusted R² = 0.6603；LaggedMarketCPI 分別為 0.7607、0.6590。R² 不是預測準確率。
- CPI 的 OLS 係數 −129.84、p = 0.3645。加入 CPI 不代表顯著解釋力提升；不能當成 CPI 造成銷量下降的證據。
- CPI 模型時間趨勢和 CPI 的 VIF 分別約 63.59、66.86，表示其獨立效果難以穩定區分。
- 全樣本兩模型的一階 BG p 約 0.0063、0.0075，有殘差自我相關跡象。傳統 OLS 標準誤與 p 值未作 HAC 校正，推論須保留限制。
- BP 與 Shapiro 檢定未在 5% 下拒絕，不等於已證明全部假設成立。
- 預測 CSV 是 2025/11–2026/10 的逐月更新 one-month-ahead 預測，四個模型共 48 值已重新計算，與原儲存值的最大差異小於 1e-6 輛。

## English overview

- `final_all70` fits all 70 months through October 2026; lagged features leave 58 usable observations. It is an in-sample fit and includes the test dates.
- `pretest_first58` fits only through October 2025, leaving 46 usable observations.
- Adding CPI raises R² slightly (0.7557 to 0.7607), while adjusted R² falls slightly (0.6603 to 0.6590). These are fit statistics, not forecast accuracy.
- The full-sample CPI coefficient is -129.84 with conventional OLS p = 0.3645. It does not establish a causal effect.
- Trend and CPI VIFs of 63.59 and 66.86 indicate severe collinearity in the CPI specification.
- First-order Breusch–Godfrey p-values of 0.0063 and 0.0075 suggest residual serial correlation. OLS standard errors, t-tests, intervals and F-tests have not been HAC-adjusted.
- Non-rejection by BP or Shapiro–Wilk is not proof of homoskedasticity or normality.
- Four models' 48 rolling test forecasts were independently reproduced and matched the saved values within 1e-6 vehicles. The slide chart deliberately shows only Actual, LaggedMarket and SeasonalNaive.
- Monthly factors are reported using `car::vif` GVIF, degrees of freedom and adjusted GVIF; do not compare the raw 11-df month GVIF to a one-df VIF threshold.
- Durbin–Watson is provided as a statistic only because the models contain lagged dependent variables; BG tests are the primary serial-correlation checks. Ljung–Box p-values are nominal checks without dynamic-regression parameter adjustment.

## Tables and diagnostics

- [Coefficients / SE / t / p / 95% CI](tables/coefficients.csv)
- [R², adjusted R², F tests and N](tables/model_statistics.csv)
- [Term-level VIF / GVIF](tables/vif.csv)
- [Residual tests](tables/diagnostic_tests.csv)
- [Dated fitted values and residuals](tables/residuals.csv)
- [Native summary(lm) and car::vif output](summaries)
- [Residual-vs-fitted, Q-Q, time and ACF plots, PNG and vector PDF](figures)
- [Execution log](logs/execution.txt), [R session](logs/sessionInfo.txt), [input checksums](logs/input_checksums.csv)
- [Downloadable offline HTML report](Regression_Diagnostics.html)

## Reproduce

Required packages: `car`, `lmtest`, `ggplot2`, `forecast`. From the repository root in RStudio:

```r
source("results/regression_diagnostics/run_regression_diagnostics.R")
```

Or from a terminal at the repository root:

```sh
Rscript results/regression_diagnostics/run_regression_diagnostics.R
```

The script restores the original working directory on exit. It uses the input snapshots in this folder, rebuilds results here and verifies forecasts against saved project predictions. It does not alter the original 12-model pipeline. Inputs were copied from `eda/tucson_us_monthly.csv` and `results/tables/details/test.csv`; original institution releases and real-time vintages remain unverified. Analyses were run with Rscript; no new RStudio GUI execution is claimed. Developed with ChatGPT/Codex assistance.
