# Hyundai Tucson US Sales Study

研究 Tucson 美國月銷量，使用 2021/01–2026/10 的 70 個月資料，比較 12 種預測模型。

## 快速查看

| 目的 | 入口 |
|---|---|
| 看結果、圖表與 CPI 比較 | **[分析結果導覽](results/README.md)** |
| 看迴歸係數、VIF 與殘差診斷 | [新診斷與簡報三線圖](results/regression_diagnostics/README.md) |
| 閱讀完整中文報告 | [HTML 報告](Tucson_Model_Report.html)（下載後以瀏覽器開啟） |
| 看原始探索分析 | [EDA.qmd](eda/EDA.qmd) |
| 了解模型與時間切分 | [方法與重跑說明](README_FORECAST.md) |
| 看貢獻與 AI 協助說明 | [貢獻紀錄](CONTRIBUTION.md) |

## 在 RStudio 重跑

開啟 `HyundaiTusconStudy.Rproj`，安裝方法說明中的套件，再執行：

```r
source("run_in_rstudio.R")
```

這會執行 EDA、12 種模型、報告與驗證。輸出已分類至 `results` 的五個資料夾。

## 程式入口

- `run_in_rstudio.R`：一鍵執行。
- `run_models.R`：模型訓練、回測及未來預測。
- `make_report.R`：建立 HTML 報告。
- `verify_results.R`：檢查誤差、日期與整理前後的一致性。
- `reproduce_eda.R`：執行原始 EDA，僅替換缺少套件的相關矩陣圖。

完整比較以時間順序評估；測試期被重複查看，因此擴充結果屬探索性分析。資料來源與歷史發布版本尚待逐項核對。
