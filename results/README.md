# 分析結果導覽 / Results guide

[English version](#english-version) · [繁體中文](#繁體中文版)

## 繁體中文版

**只想了解結果，先看下面三項即可。**

| 要看什麼 | 點這裡 | 如何閱讀 |
|---|---|---|
| 所有模型的成績 | [模型比較表](tables/test_score.csv) | RMSE、MAE、MAPE 越低越好 |
| 哪個模型誤差最小 | [誤差比較圖](figures/model_errors.png) | 長條越短越好 |
| 預測是否貼近實際 | [預測與實際銷量圖](figures/test_comparison.png) | 黑線為實際銷量 |

**新增迴歸診斷：** [係數、VIF、殘差檢定與解讀](regression_diagnostics/README.md) · [三線簡報圖](regression_diagnostics/figures/test_forecast_three_lines.png) · [逐月預測 CSV](regression_diagnostics/tables/test_actual_predictions_2025-11_2026-10.csv)

完整說明：[下載中文 HTML 報告](../Tucson_Model_Report.html)；下載後以瀏覽器開啟。

## 重點結果

- 測試期（2025/11–2026/10）：市場迴歸＋落後 CPI 的 RMSE 最低，約 1,706 輛，MAPE 5.62%。
- 驗證期（2024/01–2025/10）：依 RMSE 選出 STL＋ETS。
- 加入 CPI 後的迴歸在測試期改善、驗證期變差，不能認定效果穩定。
- 隨機森林在目前資料與設定下沒有勝過迴歸。
- 測試期已被多次查看；新增模型比較屬探索性分析，需要新月份獨立驗證。

## 五類檔案

| 資料夾 | 內容 | 何時需要 |
|---|---|---|
| [tables](tables) | 驗證、測試、全年固定起點比較與 CPI 比較 | 寫報告、製作簡報 |
| [forecasts](forecasts) | 未來 12 個月預測數字 | 查看每月預測值 |
| [figures](figures) | 比較圖、預測圖、原始 EDA 圖表 | 放入簡報 |
| [models](models) | RDS 模型與模型資訊 | 在 R 中載入、繼續分析 |
| [diagnostics](diagnostics) | 執行日誌、套件版本、檢查結果 | 老師檢查可重現性 |

### 常用表格

- [CPI 加入前後比較](tables/CPI_comparison.csv)
- [驗證期成績](tables/cv_score.csv)
- [測試期成績](tables/test_score.csv)
- [一次預測全年成績](tables/fixed_score.csv)：與每月更新的任務不同，不能混為一談。
- [逐筆預測明細](tables/details)：重算誤差時才需要。

### 常用預測

- [驗證期選定模型的預測](forecasts/future_forecast.csv)
- [含 CPI 迴歸的預測](forecasts/LaggedMarketCPI_future.csv)

預測起點為 2026/10，涵蓋 2026/11–2027/10。外部變數未知時採最後觀察值不變的情境假設。預測不等於實際銷量。

## 在 RStudio 查看

```r
View(read.csv("results/tables/test_score.csv"))
View(read.csv("results/tables/CPI_comparison.csv"))
View(read.csv("results/forecasts/LaggedMarketCPI_future.csv"))
```

原始計算與 Git 歷史保留，整理只改變檔案位置與相關路徑。

---

## English version

**Start with these three items for a quick overview.**

| What to check | Open this file | How to read it |
|---|---|---|
| Performance of all 12 models | [Model comparison table](tables/test_score.csv) | Lower RMSE, MAE and MAPE are better |
| Which model has the smallest error | [Error comparison chart](figures/model_errors.png) | Shorter bars indicate lower test RMSE |
| How forecasts compare with actual sales | [Forecast vs. actual sales chart](figures/test_comparison.png) | The black line shows actual sales |

**New regression diagnostics:** [coefficients, VIF and residual checks](regression_diagnostics/README.md) · [three-line slide chart](regression_diagnostics/figures/test_forecast_three_lines.png) · [monthly forecast CSV](regression_diagnostics/tables/test_actual_predictions_2025-11_2026-10.csv)

Full details: [download the Chinese HTML report](../Tucson_Model_Report.html) and open it in a browser. The report itself is in Chinese; this guide provides the English overview.

### Main findings

- **Test period, November 2025–October 2026:** multiple regression with lagged CPI had the lowest RMSE, approximately **1,706 vehicles**, and a **MAPE of 5.62%**. MAPE measures average absolute percentage error, not an accuracy rate.
- **Validation period, January 2024–October 2025:** STL + ETS was selected using validation RMSE. It remains the validation-selected model.
- Adding CPI improved regression performance in the test period but worsened validation RMSE. Its predictive value was therefore not consistent across periods; this does not establish a causal effect of CPI on sales.
- Under the current data and settings, random forest did not outperform regression in the test period.
- All models missed the sharp sales decline in October 2026.
- Test results had already been inspected before the later model extensions. These comparisons are exploratory; new months are needed for independent verification.

### Five file categories

| Folder | Contents | When to use it |
|---|---|---|
| [tables](tables) | Validation, test, fixed-origin and CPI comparisons | Writing the report or preparing slides |
| [forecasts](forecasts) | Forecast sales for the next 12 months | Checking predicted monthly volumes |
| [figures](figures) | Comparison charts, forecast charts and original EDA plots | Preparing presentation visuals |
| [models](models) | Saved RDS models and model details | Loading models in R for further analysis |
| [diagnostics](diagnostics) | Execution logs, package versions and verification results | Checking reproducibility |

### Useful tables

- [Comparison with and without CPI](tables/CPI_comparison.csv): validation RMSE, test RMSE and test MAPE.
- [Validation scores](tables/cv_score.csv).
- [Test scores](tables/test_score.csv): forecasts are updated each month using only earlier observations.
- [Fixed-origin 12-month scores](tables/fixed_score.csv): all 12 months are forecast at once, without updating with actual sales. This is a different task from monthly updating.
- [Individual prediction records](tables/details): use these to recompute error metrics.

### Useful forecasts

- [Forecasts from the validation-selected model](forecasts/future_forecast.csv).
- [Forecasts from regression with CPI](forecasts/LaggedMarketCPI_future.csv).

The forecast origin is **October 2026**, covering **November 2026–October 2027**. For models using external variables, unknown future values are held at their latest observed levels. These are conditional scenarios, not observed sales. The source data do not include actual sales after October 2026.

### View the results in RStudio

Open `HyundaiTusconStudy.Rproj` and run:

```r
View(read.csv("results/tables/test_score.csv"))
View(read.csv("results/tables/CPI_comparison.csv"))
View(read.csv("results/forecasts/LaggedMarketCPI_future.csv"))
```

To reproduce the full analysis, follow [the setup instructions](../README_FORECAST.md), then run:

```r
source("run_in_rstudio.R")
```

The file reorganization preserved the original calculations and Git history. All 12 models were rerun and their predictions were verified against the pre-reorganization results.

[Back to top](#分析結果導覽--results-guide)
