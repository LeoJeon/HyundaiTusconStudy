# 分析結果導覽 / Results guide

**只想了解結果，先看下面三項即可。**

| 要看什麼 | 點這裡 | 如何閱讀 |
|---|---|---|
| 所有模型的成績 | [模型比較表](tables/test_score.csv) | RMSE、MAE、MAPE 越低越好 |
| 哪個模型誤差最小 | [誤差比較圖](figures/model_errors.png) | 長條越短越好 |
| 預測是否貼近實際 | [預測與實際銷量圖](figures/test_comparison.png) | 黑線為實際銷量 |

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
