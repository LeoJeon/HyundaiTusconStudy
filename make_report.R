args <- commandArgs(trailingOnly=FALSE)
script <- sub('^--file=', '', args[grepl('^--file=', args)])
if(length(script)) setwd(dirname(normalizePath(script)))
for (d in c('tables/details','forecasts','figures','models','diagnostics'))
  dir.create(file.path('results',d), recursive=TRUE, showWarnings=FALSE)
cv<-read.csv('results/tables/cv_score.csv'); te<-read.csv('results/tables/test_score.csv')
fx<-read.csv('results/tables/fixed_score.csv'); future<-read.csv('results/forecasts/future_forecast.csv')
w<-readLines('results/models/selected_model.txt')
cpi_comparison <- merge(cv[cv$model %in% c('LaggedMarket','RandomForest','LaggedMarketCPI','RandomForestCPI'),c('model','RMSE')],te[te$model %in% c('LaggedMarket','RandomForest','LaggedMarketCPI','RandomForestCPI'),c('model','RMSE','MAPE')],by='model',suffixes=c('_validation','_test'))
write.csv(cpi_comparison,'results/tables/CPI_comparison.csv',row.names=FALSE)
ws<-te[te$model==w,]; bs<-te[te$model=='SeasonalNaive',]
improvement<-100*(1-ws$RMSE/bs$RMSE)
table_html<-function(d){
  for(k in which(vapply(d,is.numeric,logical(1))))d[[k]]<-round(d[[k]],2)
  knitr::kable(d,format='html',row.names=FALSE)
}
img<-function(path)paste0('<img alt="Forecast comparison chart" src="data:image/png;base64,',base64enc::base64encode(path),'">')
h<-c('<!doctype html><html lang="zh-Hant"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1"><title>Tucson 預測模型比較</title>',
'<style>body{font-family:system-ui,sans-serif;max-width:1080px;margin:48px auto;padding:0 24px;color:#243349;line-height:1.8}h1,h2{color:#125e75}table{border-collapse:collapse;width:100%;margin:24px 0;font-variant-numeric:tabular-nums}th,td{padding:9px 12px;border-bottom:1px solid #d8e1e8;text-align:right}th:first-child,td:first-child{text-align:left}img{max-width:100%}.lead{background:#edf6f8;padding:20px;border-left:5px solid #167d9a}.note{color:#526277}code{background:#f1f5f9;padding:3px 6px}a{color:#126e89}</style>',
'<h1>Hyundai Tucson 美國銷量：預測模型比較</h1><p>執行日期：2026 年 12 月 13 日｜實際以 R 執行｜資料截止：2026 年 10 月</p>',
sprintf('<div class="lead"><strong>建議使用 %s 作為每月更新的一個月預測模型。</strong>它在測試期的 RMSE 為 %.0f 輛、MAE 為 %.0f 輛、MAPE 為 %.2f%%，相較去年同月基準的 RMSE %s %.1f%%。模型是在驗證期選定，測試資料未用來改選。</div>',w,ws$RMSE,ws$MAE,ws$MAPE,if(improvement>=0)'降低' else '提高',abs(improvement)),
'<h2>1. 執行範圍與資料檢查</h2><p>取得並執行原專案 EDA.qmd 的 R 區塊，並新增十二種模型比較。70 筆資料涵蓋 2021-01 至 2026-10，19 個原始欄位，月份連續、無重複、沒有 NA。原檔保留不變；因環境缺少 corrplot，衍生執行版只移除該套件載入，並以 base R 熱圖替代相關矩陣圖。所有統計計算保留。未宣稱執行含作者 Windows 絕對路徑的 CleanComprehensive.R。</p>',
'<p>重現的重要結果：平均月銷量約 16,796 輛；CPI 原始相關為 0.703，去除線性時間趨勢後為 0.091；美國汽車總銷量對應為 0.707 與 0.673。這支持控制時間趨勢，但不證明因果。原文件以銷量常態性推論不必取對數並不充分，是否轉換仍應依誤差與預測表現判斷。</p>',
'<h2>2. 如何公平比較</h2><ul><li>初始訓練：2021-01 至 2023-12，共 36 個月。</li><li>驗證：逐月擴大訓練資料，預測 2024-01 至 2025-10，共 22 次；依 RMSE 選定模型。</li><li>測試：2025-11 至 2026-10，共 12 次一個月預測。每月結束後才將該月實際銷量加入下次訓練。</li><li>另外執行固定起點的十二個月測試：只使用 2025-10 以前資料，一次預測接下來十二個月。</li><li>不使用隨機切分、當月市占率或尚未知的當月市場銷量。所有模型使用相同資訊截止點。</li></ul>',
'<p>RMSE：較重視大誤差，單位為輛，作為主要選模指標。MAE：平均絕對誤差（輛）。MAPE：平均絕對百分比誤差，不是準確率。Bias：預測減實際，正值代表平均高估。</p>',
'<h2>3. 十二種模型</h2>',
table_html(data.frame(Model=c('Naive','SeasonalNaive','Drift','ETS','AutoARIMA','TrendSeason','STL_ETS','SalesLags','LaggedMarket','RandomForest','LaggedMarketCPI','RandomForestCPI'),
Description=c('下月等於本月','下月等於去年同月','依歷史平均增量延伸','自動指數平滑','自動季節性 ARIMA，以訓練窗 AICc 選階數','線性趨勢＋月份效果','STL 分解季節性後，以 ETS 預測','趨勢＋月份＋銷量落後 1、12 月','SalesLags 加入落後 2 月的市場銷量、生產量','隨機森林：使用與 LaggedMarket 相同的六個預測變數','市場迴歸再加入落後兩個月 CPI','隨機森林再加入落後兩個月 CPI'))),
'<p>隨機森林固定使用 500 棵樹、每次分裂抽取 2 個變數、nodesize=5、maxnodes=8，以限制小樣本的模型複雜度；種子為 20261213＋訓練月份數。特徵為時間、月份、銷量落後 1／12 月、市場銷量與生產量落後 2 月；第一個訓練窗扣除落後值後僅 24 筆可用資料。設定未依這次測試結果調整，不保證是最佳超參數。</p>',
'<p>CPI 擴充：在市場迴歸與隨機森林各加入一項落後兩個月的 CPI 水準值，保留原本設定與時間切分。這裡檢驗 CPI 的額外預測價值，不能視為因果分析。多步預測遇到未知 CPI 時，固定在最後觀察值，屬於條件情境。CPI 與時間趨勢高度相關，迴歸係數可能不穩定。</p>',
'<h2>4. 驗證期：用於選模</h2>',table_html(cv),
'<h2>5. 測試期：每月更新，預測下個月</h2>',table_html(te),
sprintf('<p>驗證期預先選定：<strong>%s</strong>。測試期事後 RMSE 最低：<strong>%s</strong>。若兩者不同，保留原本選擇，避免用測試集反覆選模。這個小測試期只能提供初步證據。</p>',w,te$model[1]),
img('results/figures/model_errors.png'),img('results/figures/test_comparison.png'),
'<h3>隨機森林與原模型的直接比較</h3>',
table_html(te[te$model %in% c('RandomForest','LaggedMarket','STL_ETS','SeasonalNaive'),]),
sprintf('<p>RandomForest 在十二種模型的測試 RMSE 排名為第 %d，RMSE %.0f 輛，MAPE %.2f%%。是否選用仍以驗證期比較為依據。隨機森林可以擬合非線性，但不擅長延伸歷史範圍外的成長趨勢；本次比較不推定其一定優於簡單模型。</p>',match('RandomForest',te$model),te$RMSE[te$model=='RandomForest'],te$MAPE[te$model=='RandomForest']),
'<h3>加入 CPI 前後的比較</h3>',
table_html(merge(cv[cv$model %in% c('LaggedMarket','RandomForest','LaggedMarketCPI','RandomForestCPI'),c('model','RMSE')],te[te$model %in% c('LaggedMarket','RandomForest','LaggedMarketCPI','RandomForestCPI'),c('model','RMSE','MAPE')],by='model',suffixes=c('_validation','_test'))),
'<p>應先看驗證期 RMSE 是否下降，再以測試期觀察是否一致；這次 CPI 擴充之前已檢視過測試結果，因此仍為探索性比較，沒有為了測試成績重新調參。</p>',
'<h2>6. 一次預測十二個月：另一種任務</h2>',table_html(fx),
sprintf('<p>固定起點十二個月測試的事後最低 RMSE 模型為 %s。這個排序不可當成獨立驗證的長期選模結果；若要以年度規劃為目標，應另在訓練期內依十二個月預測步長做選模。LaggedMarket 與 RandomForest 的未知外部變數在這項測試中固定為訓練期最後數值，是情境假設。</p>',fx$model[1]),
'<h2>7. 最新資料重新建模後的預測</h2><p>用所選模型及全部 70 個月重建，預測 2026-11 至 2027-10。這是以 2026-10 為起點；執行時 2026-11 雖已經過，但檔案沒有該月實際值。區間（若模型提供）是模型假設下的 80% 與 95% 預測區間，未含資料來源與制度變化的不確定性。</p>',table_html(future),img('results/figures/future_forecast.png'),
'<h2>8. 限制與下一步</h2><ul><li>這次驗證了檔案計算，尚未逐項核對 Hyundai、FRED 等原始發布數據；2025-10 補值的來源與方法也需要組員確認。</li><li>樣本只有約六年，測試期只有十二個月；排名不代表其他時期或其他預測步長一定勝出。</li><li>外部變數即使用兩個月落後，仍可能有修訂值與發布延遲；沒有歷史資料版本，無法保證完全符合當時可取得資訊。</li><li>先前 EDA 已看過完整期間，且加入隨機森林前已查看過原九種模型的測試結果；雖然此次未以測試結果調參，仍屬重用測試期的探索性延伸。新的獨立證據需要新增月份或另一份未見資料。</li><li>較合理的下一步是補入 2026-11 最新銷量並持續記錄真正未見月份的預測誤差，再考慮價格、促銷、庫存與競品資料。</li></ul>',
'<h2>9. 如何重跑與交給組員</h2><p>解壓縮完整分析包，在 RStudio 開啟 HyundaiTusconStudy.Rproj，先安裝 README_FORECAST 列出的套件，再執行 <code>source("run_models.R")</code>。建立報告執行 <code>source("make_report.R")</code>。也可在終端執行 <code>Rscript run_models.R</code>。原始預測、誤差表、模型 RDS、執行紀錄與環境版本均保留在 results/。本次貢獻的版本紀錄請見 Git 分支提交歷史。</p>',
'<p class="note">資料與原始 EDA：<a href="https://github.com/LeoJeon/HyundaiTusconStudy">LeoJeon/HyundaiTusconStudy</a>。模型擴充與本報告為本次新增分析；應先檢查原專案授權再對外散布原始檔案。</p></html>')
writeLines(h,'Tucson_Model_Report.html',useBytes=TRUE)
write.csv(data.frame(file=names(tools::md5sum(c('eda/EDA.qmd','eda/tucson_us_monthly.csv'))),
           md5=unname(tools::md5sum(c('eda/EDA.qmd','eda/tucson_us_monthly.csv')))),
          'results/diagnostics/source_checksums.csv',row.names=FALSE)
