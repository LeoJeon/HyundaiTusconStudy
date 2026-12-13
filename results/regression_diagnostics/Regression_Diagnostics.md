# Tucson 迴歸結果、共線性與殘差診斷

本文件為先前 AI 交接檔的實際分析補充，取代「尚未提供係數／診斷」的舊狀態。這次使用本機 R 4.6.1 真正重新估計，不是模擬的 summary 或由 AI 推測係數。主程式、輸入快照與執行紀錄均在同一資料包。本次透過 Rscript 執行，未聲稱在 RStudio GUI 中執行；附程式可在 RStudio 重現。

## 一、先說結論

- 最後全樣本重估的 LaggedMarket：R² = 0.7557、Adjusted R² = 0.6603。
- LaggedMarketCPI：R² = 0.7607、Adjusted R² = 0.6590。加入 CPI 的未調整 R² 稍增，但調整後 R² 稍降。
- 在 CPI 模型中，CPI 係數約 −129.84，傳統 OLS p = 0.3645，沒有達到 5% 顯著；不代表 CPI 沒有任何預測價值，也不能解讀為負向因果效果。
- CPI 模型中 t 的 VIF = 63.59，cpi2 的 VIF = 66.86，兩者高度共線。未加 CPI 時 t 的 VIF = 6.19。
- 全樣本兩模型的 Breusch–Godfrey 一階自我相關檢定 p 值約 0.0063、0.0075，有殘差自我相關跡象。下方 summary(lm) 的標準誤、t、p、信賴區間與 F 檢定均為**傳統 OLS 輸出，未以 HAC 校正**，須審慎作統計推論。
- Breusch–Pagan 與 Shapiro–Wilk 在 5% 下未拒絕虛無假設；這不是已證明等變異或常態，也不能據此宣稱模型通過全部診斷。

## 二、估計範圍與測試預測分開

| 範圍標籤 | 原始資料期間 | 原始列數 | 因 lag12 刪去前 12 月後 | 用途 |
|---|---|---|---|---|
| final_all70 | 2021/01–2026/10 | 70 | 2022/01–2026/10，58 筆 | 最後重估係數與樣本內診斷；含測試期間資料 |
| pretest_first58 | 2021/01–2025/10 | 58 | 2022/01–2025/10，46 筆 | 測試期之前的係數與診斷快照 |

**全樣本係數不能用來聲稱產生了未見資料的測試預測。** 測試 CSV 是 2025/11–2026/10 的 12 次逐月擴展視窗預測，每個月用當時可得歷史資料重估。第一個測試月的估計樣本就是 pretest_first58；後續逐月增加。這次亦重新計算四模型的 48 個預測，與原 repo 儲存值逐筆比對，差異小於 0.000001 輛。

## 三、最終公式與變數定義

```r
# LaggedMarket
lm(tucson_sales ~ t + month + lag1 + lag12 + market2 + prod2, data = dat)
# LaggedMarketCPI
lm(tucson_sales ~ t + month + lag1 + lag12 + market2 + prod2 + cpi2, data = dat)
```

數學式（s 表示欲預測的月份；t_s 為時間指標）：

```text
Y_s = beta0 + beta_t * t_s
    + sum[month=2..12](gamma_month * I[calendar_month(s)=month])
    + beta1 * Y_(s-1) + beta12 * Y_(s-12)
    + beta_market * IndustrySales_(s-2)/1,000,000
    + beta_prod * Production_(s-2)
    + epsilon_s

LaggedMarketCPI adds: beta_cpi * CPI_(s-2)
```

| R 欄位 | 原始欄位／定義 | 單位與係數解讀 |
|---|---|---|
| tucson_sales | 當月 Tucson 美國銷量 Y_s | 輛 |
| t | 2021/01 = 1；2026/10 = 70 | 每增加 1 月，其他變數不變的條件差異；刪除落後值後沒有重新從 1 編號 |
| month | 月份因子，levels 1:12，January 作參考 | month2–month12 為相對 1 月的條件差異，單位輛；不是數值型月份趨勢 |
| lag1 | tucson_sales_(s−1) | 前月銷量，每增加 1 輛 |
| lag12 | tucson_sales_(s−12) | 去年同月銷量，每增加 1 輛 |
| market2 | us_industry_sales_(s−2) / 1e6 | 美國產業月銷量，百萬輛；係數代表每增加一百萬輛的條件差異 |
| prod2 | us_lv_production_saar_(s−2) | 百萬輛、依專案欄位標示為季調年率 SAAR；原始機構序列定義仍需核對 |
| cpi2 | cpi_(s−2) | CPI 指數點，依專案記載為 CPI-U all items SA；不是 cpi_yoy，也不是 CPI 年增率百分點 |

所有係數都是模型條件關聯，不是因果效果；來源與資料修訂仍遵循原交接檔限制。

## 四、模型整體統計

| Scope | Model | N | Parameters | Residual df | R² | Adjusted R² | Residual SE | F | F df1 | F df2 | F p |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| final_all70 | LaggedMarket | 58.0000 | 17.0000 | 41.0000 | 0.7557 | 0.6603 | 1,887.9942 | 7.9256 | 16.0000 | 41.0000 | 4.58e-08 |
| final_all70 | LaggedMarketCPI | 58.0000 | 18.0000 | 40.0000 | 0.7607 | 0.6590 | 1,891.6550 | 7.4801 | 17.0000 | 40.0000 | 9.19e-08 |
| pretest_first58 | LaggedMarket | 46.0000 | 17.0000 | 29.0000 | 0.6924 | 0.5227 | 2,036.6223 | 4.0794 | 16.0000 | 29.0000 | 0.000502 |
| pretest_first58 | LaggedMarketCPI | 46.0000 | 18.0000 | 28.0000 | 0.6944 | 0.5089 | 2,065.7201 | 3.7432 | 17.0000 | 28.0000 | 0.00099 |

F 檢定檢驗除截距以外的所有係數同為零，不是只檢驗產業銷量、產量或 CPI；整體顯著不代表每個宏觀變數顯著。月份因子貢獻 11 個參數。

## 五、全樣本重估：係數與原始 summary(lm)

### LaggedMarket

| Term | Coefficient | SE | t | p | 95% lower | 95% upper |
| --- | --- | --- | --- | --- | --- | --- |
| (Intercept) | 1,633.4262 | 6,781.2283 | 0.2409 | 0.8109 | -12,061.5422 | 15,328.3945 |
| t | 112.9727 | 36.8548 | 3.0653 | 0.0038 | 38.5429 | 187.4025 |
| month2 | 2,622.7326 | 1,658.6209 | 1.5813 | 0.1215 | -726.9204 | 5,972.3855 |
| month3 | 8,215.5173 | 1,656.4900 | 4.9596 | 1.28e-05 | 4,870.1680 | 11,560.8667 |
| month4 | 5,886.2580 | 1,401.1563 | 4.2010 | 0.00014 | 3,056.5654 | 8,715.9506 |
| month5 | 4,918.5301 | 1,589.0610 | 3.0952 | 0.0035 | 1,709.3562 | 8,127.7040 |
| month6 | 3,089.0744 | 1,368.6468 | 2.2570 | 0.0294 | 325.0360 | 5,853.1127 |
| month7 | 3,206.7834 | 1,417.8566 | 2.2617 | 0.0291 | 343.3640 | 6,070.2029 |
| month8 | 4,648.4300 | 1,365.0204 | 3.4054 | 0.0015 | 1,891.7153 | 7,405.1448 |
| month9 | 4,147.5373 | 1,280.8159 | 3.2382 | 0.0024 | 1,560.8771 | 6,734.1974 |
| month10 | 4,501.5676 | 1,385.5294 | 3.2490 | 0.0023 | 1,703.4342 | 7,299.7010 |
| month11 | 7,344.9363 | 1,438.1397 | 5.1072 | 7.94e-06 | 4,440.5541 | 10,249.3184 |
| month12 | 7,153.8105 | 1,463.6489 | 4.8877 | 1.61e-05 | 4,197.9115 | 10,109.7095 |
| lag1 | 0.0948 | 0.1574 | 0.6019 | 0.5506 | -0.2232 | 0.4127 |
| lag12 | -0.1427 | 0.1287 | -1.1089 | 0.2739 | -0.4027 | 0.1172 |
| market2 | 1,272.3377 | 4,223.6353 | 0.3012 | 0.7648 | -7,257.4669 | 9,802.1422 |
| prod2 | 571.9438 | 577.6814 | 0.9901 | 0.3279 | -594.7075 | 1,738.5951 |

原始輸出（含 car::vif）：

```text
Scope: final_all70
Raw rows: 70
Effective rows: 58
Effective dates: 2022-01-01 to 2026-10-01
tucson_sales ~ t + month + lag1 + lag12 + market2 + prod2

Call:
lm(formula = forms[[m]], data = z, na.action = na.omit)

Residuals:
       Min         1Q     Median         3Q        Max
-3374.4900  -886.9652    -9.1134  1068.4383  3563.4003

Coefficients:
                 Estimate    Std. Error  t value   Pr(>|t|)
(Intercept) 1633.42616457 6781.22829029  0.24087 0.81085274
t            112.97273426   36.85480648  3.06535 0.00383687 **
month2      2622.73259107 1658.62094178  1.58127 0.12150034
month3      8215.51733862 1656.48995816  4.95959 1.2772e-05 ***
month4      5886.25800053 1401.15631190  4.20100 0.00013979 ***
month5      4918.53009591 1589.06103470  3.09524 0.00353731 **
month6      3089.07437806 1368.64682811  2.25703 0.02939942 *
month7      3206.78342794 1417.85658971  2.26171 0.02908340 *
month8      4648.43003237 1365.02044890  3.40539 0.00148984 **
month9      4147.53727467 1280.81588935  3.23820 0.00238577 **
month10     4501.56757307 1385.52940871  3.24899 0.00231513 **
month11     7344.93625584 1438.13974334  5.10725 7.9382e-06 ***
month12     7153.81046249 1463.64894366  4.88765 1.6088e-05 ***
lag1           0.09475309    0.15743335  0.60186 0.55058016
lag12         -0.14273228    0.12871869 -1.10887 0.27394853
market2     1272.33767964 4223.63530960  0.30124 0.76475227
prod2        571.94380133  577.68140045  0.99007 0.32794822
---
Signif. codes:  0 ‘***’ 0.001 ‘**’ 0.01 ‘*’ 0.05 ‘.’ 0.1 ‘ ’ 1

Residual standard error: 1887.994 on 41 degrees of freedom
  (12 observations deleted due to missingness)
Multiple R-squared:  0.7556766,	Adjusted R-squared:  0.6603308
F-statistic: 7.925647 on 16 and 41 DF,  p-value: 4.575669e-08


car::vif output:
                GVIF Df GVIF^(1/(2*Df))
t        6.193848172  1     2.488744296
month   16.233947507 11     1.135061202
lag1     4.259022649  1     2.063739966
lag12    3.240485206  1     1.800134774
market2  5.575078493  1     2.361160412
prod2    1.665892483  1     1.290694574
```

### LaggedMarketCPI

| Term | Coefficient | SE | t | p | 95% lower | 95% upper |
| --- | --- | --- | --- | --- | --- | --- |
| (Intercept) | 33,987.2596 | 35,918.6474 | 0.9462 | 0.3497 | -38,607.0348 | 106,581.5539 |
| t | 216.0823 | 118.3138 | 1.8263 | 0.0753 | -23.0389 | 455.2035 |
| month2 | 2,728.1667 | 1,665.8070 | 1.6377 | 0.1093 | -638.5548 | 6,094.8881 |
| month3 | 8,673.4859 | 1,733.1648 | 5.0044 | 1.17e-05 | 5,170.6291 | 12,176.3426 |
| month4 | 6,078.8450 | 1,419.4849 | 4.2824 | 0.000113 | 3,209.9590 | 8,947.7309 |
| month5 | 5,084.4878 | 1,602.3881 | 3.1731 | 0.0029 | 1,845.9406 | 8,323.0350 |
| month6 | 3,252.9519 | 1,382.8886 | 2.3523 | 0.0237 | 458.0298 | 6,047.8741 |
| month7 | 3,405.5608 | 1,437.0378 | 2.3698 | 0.0227 | 501.1992 | 6,309.9224 |
| month8 | 4,907.6341 | 1,396.5524 | 3.5141 | 0.0011 | 2,085.0965 | 7,730.1717 |
| month9 | 4,353.3772 | 1,302.7701 | 3.3416 | 0.0018 | 1,720.3805 | 6,986.3738 |
| month10 | 4,677.2765 | 1,401.3685 | 3.3376 | 0.0018 | 1,845.0051 | 7,509.5480 |
| month11 | 7,601.6267 | 1,467.8481 | 5.1788 | 6.69e-06 | 4,634.9950 | 10,568.2584 |
| month12 | 7,482.9110 | 1,509.7339 | 4.9564 | 1.36e-05 | 4,431.6249 | 10,534.1970 |
| lag1 | 0.1241 | 0.1609 | 0.7709 | 0.4453 | -0.2012 | 0.4493 |
| lag12 | -0.1580 | 0.1300 | -1.2153 | 0.2314 | -0.4209 | 0.1048 |
| market2 | 1,820.9845 | 4,273.8819 | 0.4261 | 0.6723 | -6,816.8531 | 10,458.8221 |
| prod2 | 819.4637 | 638.6079 | 1.2832 | 0.2068 | -471.2110 | 2,110.1385 |
| cpi2 | -129.8436 | 141.5476 | -0.9173 | 0.3645 | -415.9218 | 156.2347 |

原始輸出（含 car::vif）：

```text
Scope: final_all70
Raw rows: 70
Effective rows: 58
Effective dates: 2022-01-01 to 2026-10-01
tucson_sales ~ t + month + lag1 + lag12 + market2 + prod2 + cpi2

Call:
lm(formula = forms[[m]], data = z, na.action = na.omit)

Residuals:
       Min         1Q     Median         3Q        Max
-3993.3331  -863.6559   -58.7723  1150.1522  3381.5042

Coefficients:
                 Estimate    Std. Error  t value   Pr(>|t|)
(Intercept) 33987.2595645 35918.6474318  0.94623 0.34971323
t             216.0823328   118.3138462  1.82635 0.07526804 .
month2       2728.1666524  1665.8069556  1.63774 0.10931907
month3       8673.4858639  1733.1648040  5.00442 1.1674e-05 ***
month4       6078.8449552  1419.4848752  4.28243 0.00011251 ***
month5       5084.4878165  1602.3881277  3.17307 0.00289744 **
month6       3252.9519205  1382.8886169  2.35229 0.02366704 *
month7       3405.5608005  1437.0377550  2.36985 0.02270725 *
month8       4907.6340759  1396.5523606  3.51411 0.00111182 **
month9       4353.3771718  1302.7701182  3.34163 0.00181440 **
month10      4677.2765069  1401.3685324  3.33765 0.00183481 **
month11      7601.6267007  1467.8481336  5.17876 6.6874e-06 ***
month12      7482.9109623  1509.7339092  4.95644 1.3602e-05 ***
lag1            0.1240672     0.1609431  0.77088 0.44531017
lag12          -0.1580459     0.1300442 -1.21532 0.23136723
market2      1820.9844952  4273.8819315  0.42607 0.67233895
prod2         819.4637495   638.6079090  1.28320 0.20680593
cpi2         -129.8435647   141.5475559 -0.91731 0.36447613
---
Signif. codes:  0 ‘***’ 0.001 ‘**’ 0.01 ‘*’ 0.05 ‘.’ 0.1 ‘ ’ 1

Residual standard error: 1891.655 on 40 degrees of freedom
  (12 observations deleted due to missingness)
Multiple R-squared:  0.7607104,	Adjusted R-squared:  0.6590124
F-statistic: 7.480087 on 17 and 40 DF,  p-value: 9.194836e-08


car::vif output:
                GVIF Df GVIF^(1/(2*Df))
t       63.585909430  1     7.974077340
month   18.303732065 11     1.141269381
lag1     4.433826324  1     2.105665293
lag12    3.294780959  1     1.815153150
market2  5.686442598  1     2.384626302
prod2    2.027945321  1     1.424059451
cpi2    66.861628723  1     8.176896032
```

## 六、測試前估計：係數與原始 summary(lm)

### LaggedMarket

| Term | Coefficient | SE | t | p | 95% lower | 95% upper |
| --- | --- | --- | --- | --- | --- | --- |
| (Intercept) | 1,519.5125 | 8,280.3644 | 0.1835 | 0.8557 | -15,415.7342 | 18,454.7591 |
| t | 88.3183 | 55.3326 | 1.5961 | 0.1213 | -24.8495 | 201.4861 |
| month2 | 2,124.5881 | 2,043.9344 | 1.0395 | 0.3072 | -2,055.7271 | 6,304.9034 |
| month3 | 7,632.5343 | 1,907.1943 | 4.0020 | 0.000398 | 3,731.8840 | 11,533.1846 |
| month4 | 5,297.9052 | 1,649.2424 | 3.2123 | 0.0032 | 1,924.8257 | 8,670.9847 |
| month5 | 4,022.8695 | 2,092.1420 | 1.9228 | 0.0644 | -256.0413 | 8,301.7803 |
| month6 | 2,461.0957 | 1,735.4338 | 1.4181 | 0.1668 | -1,088.2649 | 6,010.4563 |
| month7 | 2,749.3069 | 1,739.4095 | 1.5806 | 0.1248 | -808.1850 | 6,306.7988 |
| month8 | 4,238.0462 | 1,640.8214 | 2.5829 | 0.0151 | 882.1896 | 7,593.9027 |
| month9 | 3,152.4829 | 1,554.8109 | 2.0276 | 0.0519 | -27.4624 | 6,332.4282 |
| month10 | 4,748.1135 | 1,670.7491 | 2.8419 | 0.0081 | 1,331.0478 | 8,165.1791 |
| month11 | 6,592.3208 | 1,728.2657 | 3.8144 | 0.000661 | 3,057.6205 | 10,127.0211 |
| month12 | 6,525.8790 | 1,792.2138 | 3.6412 | 0.0010 | 2,860.3902 | 10,191.3678 |
| lag1 | 0.1225 | 0.1862 | 0.6581 | 0.5157 | -0.2582 | 0.5033 |
| lag12 | -0.1068 | 0.1541 | -0.6926 | 0.4941 | -0.4220 | 0.2085 |
| market2 | 3,671.7380 | 5,900.9135 | 0.6222 | 0.5387 | -8,396.9852 | 15,740.4612 |
| prod2 | 312.2528 | 682.6422 | 0.4574 | 0.6508 | -1,083.9073 | 1,708.4129 |

原始輸出（含 car::vif）：

```text
Scope: pretest_first58
Raw rows: 58
Effective rows: 46
Effective dates: 2022-01-01 to 2025-10-01
tucson_sales ~ t + month + lag1 + lag12 + market2 + prod2

Call:
lm(formula = forms[[m]], data = z, na.action = na.omit)

Residuals:
       Min         1Q     Median         3Q        Max
-3283.2931 -1013.7528   -19.2443  1100.1090  3049.3545

Coefficients:
                Estimate   Std. Error  t value   Pr(>|t|)
(Intercept) 1519.5124598 8280.3643844  0.18351 0.85567656
t             88.3183231   55.3325530  1.59614 0.12129959
month2      2124.5881428 2043.9344335  1.03946 0.30718016
month3      7632.5343056 1907.1943109  4.00197 0.00039793 ***
month4      5297.9051921 1649.2424332  3.21233 0.00321551 **
month5      4022.8695083 2092.1419840  1.92285 0.06436940 .
month6      2461.0956655 1735.4337752  1.41814 0.16680571
month7      2749.3069093 1739.4095228  1.58060 0.12481682
month8      4238.0461504 1640.8213726  2.58288 0.01510986 *
month9      3152.4829034 1554.8109014  2.02757 0.05188190 .
month10     4748.1134706 1670.7491256  2.84191 0.00812537 **
month11     6592.3208137 1728.2657171  3.81441 0.00066059 ***
month12     6525.8790079 1792.2137927  3.64124 0.00104949 **
lag1           0.1225170    0.1861663  0.65811 0.51566117
lag12         -0.1067583    0.1541367 -0.69262 0.49405701
market2     3671.7379985 5900.9134740  0.62223 0.53865122
prod2        312.2527902  682.6422101  0.45742 0.65077919
---
Signif. codes:  0 ‘***’ 0.001 ‘**’ 0.01 ‘*’ 0.05 ‘.’ 0.1 ‘ ’ 1

Residual standard error: 2036.622 on 29 degrees of freedom
  (12 observations deleted due to missingness)
Multiple R-squared:  0.6923753,	Adjusted R-squared:  0.5226514
F-statistic:  4.07942 on 16 and 29 DF,  p-value: 0.0005024625


car::vif output:
                GVIF Df GVIF^(1/(2*Df))
t        5.984493562  1     2.446322457
month   16.216507462 11     1.135005746
lag1     3.021864025  1     1.738350950
lag12    2.689016045  1     1.639821955
market2  7.868808729  1     2.805139699
prod2    1.701878193  1     1.304560536
```

### LaggedMarketCPI

| Term | Coefficient | SE | t | p | 95% lower | 95% upper |
| --- | --- | --- | --- | --- | --- | --- |
| (Intercept) | 19,290.1174 | 41,755.2718 | 0.4620 | 0.6477 | -66,241.6795 | 104,821.9143 |
| t | 146.3070 | 144.7899 | 1.0105 | 0.3209 | -150.2816 | 442.8957 |
| month2 | 2,272.6050 | 2,100.9431 | 1.0817 | 0.2886 | -2,030.9818 | 6,576.1918 |
| month3 | 7,884.9611 | 2,019.8098 | 3.9038 | 0.000544 | 3,747.5684 | 12,022.3538 |
| month4 | 5,414.7464 | 1,694.2849 | 3.1959 | 0.0034 | 1,944.1610 | 8,885.3317 |
| month5 | 4,173.1742 | 2,150.0479 | 1.9410 | 0.0624 | -230.9992 | 8,577.3477 |
| month6 | 2,579.7956 | 1,781.3046 | 1.4483 | 0.1587 | -1,069.0415 | 6,228.6326 |
| month7 | 2,900.5622 | 1,798.2817 | 1.6130 | 0.1180 | -783.0509 | 6,584.1753 |
| month8 | 4,436.1255 | 1,725.5813 | 2.5708 | 0.0158 | 901.4325 | 7,970.8186 |
| month9 | 3,322.2982 | 1,624.7391 | 2.0448 | 0.0504 | -5.8289 | 6,650.4254 |
| month10 | 4,893.4647 | 1,727.3271 | 2.8330 | 0.0085 | 1,355.1956 | 8,431.7338 |
| month11 | 6,784.1639 | 1,807.7153 | 3.7529 | 0.000812 | 3,081.2269 | 10,487.1009 |
| month12 | 6,738.8957 | 1,882.7784 | 3.5792 | 0.0013 | 2,882.1989 | 10,595.5925 |
| lag1 | 0.1468 | 0.1969 | 0.7455 | 0.4622 | -0.2566 | 0.5503 |
| lag12 | -0.1117 | 0.1568 | -0.7128 | 0.4819 | -0.4328 | 0.2094 |
| market2 | 3,668.1675 | 5,985.2272 | 0.6129 | 0.5449 | -8,592.0147 | 15,928.3497 |
| prod2 | 474.9029 | 787.1218 | 0.6033 | 0.5511 | -1,137.4430 | 2,087.2488 |
| cpi2 | -71.8134 | 165.2900 | -0.4345 | 0.6673 | -410.3945 | 266.7678 |

原始輸出（含 car::vif）：

```text
Scope: pretest_first58
Raw rows: 58
Effective rows: 46
Effective dates: 2022-01-01 to 2025-10-01
tucson_sales ~ t + month + lag1 + lag12 + market2 + prod2 + cpi2

Call:
lm(formula = forms[[m]], data = z, na.action = na.omit)

Residuals:
       Min         1Q     Median         3Q        Max
-3600.6810  -988.5508  -150.6300  1194.6303  3235.7667

Coefficients:
                 Estimate    Std. Error  t value   Pr(>|t|)
(Intercept) 19290.1174285 41755.2717660  0.46198 0.64766494
t             146.3070087   144.7898894  1.01048 0.32091924
month2       2272.6049629  2100.9430784  1.08171 0.28861126
month3       7884.9610955  2019.8097514  3.90381 0.00054352 ***
month4       5414.7463918  1694.2849316  3.19589 0.00344073 **
month5       4173.1742441  2150.0478941  1.94097 0.06238970 .
month6       2579.7955503  1781.3046104  1.44826 0.15865018
month7       2900.5622138  1798.2817159  1.61296 0.11796817
month8       4436.1255491  1725.5813154  2.57080 0.01575201 *
month9       3322.2982378  1624.7390733  2.04482 0.05037581 .
month10      4893.4647239  1727.3270758  2.83297 0.00845454 **
month11      6784.1638690  1807.7153260  3.75289 0.00081177 ***
month12      6738.8956665  1882.7784391  3.57923 0.00128213 **
lag1            0.1468304     0.1969440  0.74554 0.46215623
lag12          -0.1117385     0.1567586 -0.71281 0.48186428
market2      3668.1675238  5985.2272353  0.61287 0.54490837
prod2         474.9029211   787.1217814  0.60334 0.55113842
cpi2          -71.8133671   165.2899759 -0.43447 0.66727787
---
Signif. codes:  0 ‘***’ 0.001 ‘**’ 0.01 ‘*’ 0.05 ‘.’ 0.1 ‘ ’ 1

Residual standard error: 2065.72 on 28 degrees of freedom
  (12 observations deleted due to missingness)
Multiple R-squared:  0.6944353,	Adjusted R-squared:  0.5089139
F-statistic: 3.743154 on 17 and 28 DF,  p-value: 0.0009896154


car::vif output:
                GVIF Df GVIF^(1/(2*Df))
t       39.830933476  1     6.311175285
month   18.501815314 11     1.141827903
lag1     3.287277278  1     1.813085017
lag12    2.703471462  1     1.644223665
market2  7.868823564  1     2.805142343
prod2    2.199399297  1     1.483037187
cpi2    41.545384284  1     6.445570904
```

## 七、car::vif 共線性結果

模型含多自由度月份因子，因此 car::vif 原生回傳 GVIF、Df 與 GVIF^(1/(2*Df))。不能直接把 month 的原始 GVIF 與一自由度變數的 VIF 套同一門檻。

表中 Adj GVIF = GVIF^(1/(2*Df))；VIF-equivalent = GVIF^(1/Df)，是一種尺度調整展示，**不是 car 原生單一係數 VIF**。對 Df=1 的變數，GVIF 就是一般 VIF。另附每一欄月份 dummy 的個別 VIF CSV；因編碼參考組會影響個別 dummy 指標，主文優先用因子整體 GVIF。

| Scope | Model | Term | GVIF | Df | Adj GVIF | VIF-equivalent |
| --- | --- | --- | --- | --- | --- | --- |
| final_all70 | LaggedMarket | t | 6.1938 | 1.0000 | 2.4887 | 6.1938 |
| final_all70 | LaggedMarket | month | 16.2339 | 11.0000 | 1.1351 | 1.2884 |
| final_all70 | LaggedMarket | lag1 | 4.2590 | 1.0000 | 2.0637 | 4.2590 |
| final_all70 | LaggedMarket | lag12 | 3.2405 | 1.0000 | 1.8001 | 3.2405 |
| final_all70 | LaggedMarket | market2 | 5.5751 | 1.0000 | 2.3612 | 5.5751 |
| final_all70 | LaggedMarket | prod2 | 1.6659 | 1.0000 | 1.2907 | 1.6659 |
| final_all70 | LaggedMarketCPI | t | 63.5859 | 1.0000 | 7.9741 | 63.5859 |
| final_all70 | LaggedMarketCPI | month | 18.3037 | 11.0000 | 1.1413 | 1.3025 |
| final_all70 | LaggedMarketCPI | lag1 | 4.4338 | 1.0000 | 2.1057 | 4.4338 |
| final_all70 | LaggedMarketCPI | lag12 | 3.2948 | 1.0000 | 1.8152 | 3.2948 |
| final_all70 | LaggedMarketCPI | market2 | 5.6864 | 1.0000 | 2.3846 | 5.6864 |
| final_all70 | LaggedMarketCPI | prod2 | 2.0279 | 1.0000 | 1.4241 | 2.0279 |
| final_all70 | LaggedMarketCPI | cpi2 | 66.8616 | 1.0000 | 8.1769 | 66.8616 |
| pretest_first58 | LaggedMarket | t | 5.9845 | 1.0000 | 2.4463 | 5.9845 |
| pretest_first58 | LaggedMarket | month | 16.2165 | 11.0000 | 1.1350 | 1.2882 |
| pretest_first58 | LaggedMarket | lag1 | 3.0219 | 1.0000 | 1.7384 | 3.0219 |
| pretest_first58 | LaggedMarket | lag12 | 2.6890 | 1.0000 | 1.6398 | 2.6890 |
| pretest_first58 | LaggedMarket | market2 | 7.8688 | 1.0000 | 2.8051 | 7.8688 |
| pretest_first58 | LaggedMarket | prod2 | 1.7019 | 1.0000 | 1.3046 | 1.7019 |
| pretest_first58 | LaggedMarketCPI | t | 39.8309 | 1.0000 | 6.3112 | 39.8309 |
| pretest_first58 | LaggedMarketCPI | month | 18.5018 | 11.0000 | 1.1418 | 1.3038 |
| pretest_first58 | LaggedMarketCPI | lag1 | 3.2873 | 1.0000 | 1.8131 | 3.2873 |
| pretest_first58 | LaggedMarketCPI | lag12 | 2.7035 | 1.0000 | 1.6442 | 2.7035 |
| pretest_first58 | LaggedMarketCPI | market2 | 7.8688 | 1.0000 | 2.8051 | 7.8688 |
| pretest_first58 | LaggedMarketCPI | prod2 | 2.1994 | 1.0000 | 1.4830 | 2.1994 |
| pretest_first58 | LaggedMarketCPI | cpi2 | 41.5454 | 1.0000 | 6.4456 | 41.5454 |

## 八、殘差檢定

- Breusch–Godfrey：虛無假設為到指定階數沒有殘差序列相關，適合在含落後依變數的模型中補充診斷。一階為主要自我相關檢查，六階為探索性補充；p 值採漸近近似。
- Ljung–Box：提供 lag 6、12，fitdf = 0；它沒有針對此動態回歸校正已估參數，因此是名目殘差檢查，不能覆蓋 BG 的結果。
- Durbin–Watson：提供統計量，但不提供一般 DW p 值，因模型含 lag1、lag12 的依變數。不能單用 DW 接近 2 就宣布殘差獨立。
- Breusch–Pagan：lmtest::bptest(studentize=TRUE)，為 studentized BP / Koenker 版本，虛無假設是條件變異數不隨指定解釋變數改變。
- Shapiro–Wilk：虛無假設是常態；樣本小、依賴與已配適殘差都影響解讀，搭配 Q-Q 圖。
- 這些是多個探索性診斷，未作多重檢定校正；未拒絕不等同證明假設成立。

| Scope | Model | Test | Statistic | df | p |
| --- | --- | --- | --- | --- | --- |
| final_all70 | LaggedMarket | Breusch-Godfrey order 1 | 7.4492 | 1.0000 | 0.0063 |
| final_all70 | LaggedMarket | Breusch-Godfrey order 6 | 13.2808 | 6.0000 | 0.0388 |
| final_all70 | LaggedMarket | Ljung-Box lag 6 | 7.3581 | 6.0000 | 0.2890 |
| final_all70 | LaggedMarket | Ljung-Box lag 12 | 18.6190 | 12.0000 | 0.0981 |
| final_all70 | LaggedMarket | Studentized Breusch-Pagan (Koenker) | 19.7658 | 16.0000 | 0.2310 |
| final_all70 | LaggedMarket | Shapiro-Wilk | 0.9839 |  | 0.6354 |
| final_all70 | LaggedMarket | Durbin-Watson statistic only | 1.6798 |  |  |
| final_all70 | LaggedMarketCPI | Breusch-Godfrey order 1 | 7.1546 | 1.0000 | 0.0075 |
| final_all70 | LaggedMarketCPI | Breusch-Godfrey order 6 | 13.9328 | 6.0000 | 0.0304 |
| final_all70 | LaggedMarketCPI | Ljung-Box lag 6 | 8.8674 | 6.0000 | 0.1812 |
| final_all70 | LaggedMarketCPI | Ljung-Box lag 12 | 19.3909 | 12.0000 | 0.0795 |
| final_all70 | LaggedMarketCPI | Studentized Breusch-Pagan (Koenker) | 24.5790 | 17.0000 | 0.1045 |
| final_all70 | LaggedMarketCPI | Shapiro-Wilk | 0.9867 |  | 0.7741 |
| final_all70 | LaggedMarketCPI | Durbin-Watson statistic only | 1.6798 |  |  |
| pretest_first58 | LaggedMarket | Breusch-Godfrey order 1 | 3.1827 | 1.0000 | 0.0744 |
| pretest_first58 | LaggedMarket | Breusch-Godfrey order 6 | 9.5878 | 6.0000 | 0.1431 |
| pretest_first58 | LaggedMarket | Ljung-Box lag 6 | 6.6671 | 6.0000 | 0.3527 |
| pretest_first58 | LaggedMarket | Ljung-Box lag 12 | 17.2917 | 12.0000 | 0.1389 |
| pretest_first58 | LaggedMarket | Studentized Breusch-Pagan (Koenker) | 17.1684 | 16.0000 | 0.3748 |
| pretest_first58 | LaggedMarket | Shapiro-Wilk | 0.9755 |  | 0.4357 |
| pretest_first58 | LaggedMarket | Durbin-Watson statistic only | 1.7196 |  |  |
| pretest_first58 | LaggedMarketCPI | Breusch-Godfrey order 1 | 4.1359 | 1.0000 | 0.0420 |
| pretest_first58 | LaggedMarketCPI | Breusch-Godfrey order 6 | 11.2831 | 6.0000 | 0.0800 |
| pretest_first58 | LaggedMarketCPI | Ljung-Box lag 6 | 7.5548 | 6.0000 | 0.2726 |
| pretest_first58 | LaggedMarketCPI | Ljung-Box lag 12 | 17.4548 | 12.0000 | 0.1333 |
| pretest_first58 | LaggedMarketCPI | Studentized Breusch-Pagan (Koenker) | 20.6040 | 17.0000 | 0.2445 |
| pretest_first58 | LaggedMarketCPI | Shapiro-Wilk | 0.9837 |  | 0.7574 |
| pretest_first58 | LaggedMarketCPI | Durbin-Watson statistic only | 1.7171 |  |  |

## 九、簡報用三線預測圖與 CSV

![Actual, LaggedMarket and SeasonalNaive](figures/test_forecast_three_lines.png)

預測圖只有三條線：Actual、LaggedMarket、SeasonalNaive。標題、x/y 軸標題、時間範圍、資料來源與圖例完整，另附向量 PDF。去年同月基準的定義為 SeasonalNaive = Y_(s−12)。

測試期 CSV 同時含 date、actual、LaggedMarket、LaggedMarketCPI、STL_ETS、SeasonalNaive，保留完整數字精度，期間 2025/11–2026/10。STL_ETS 在 CSV 中，但依指定不畫進三線圖。

```csv
"date","actual","LaggedMarket","LaggedMarketCPI","STL_ETS","SeasonalNaive"
2025-11-01,23762,21867.33762319,22119.2282095826,21982.3730945269,20178
2025-12-01,22193,22032.4767501055,22213.8544705805,23529.7895083914,20172
2026-01-01,14428,15905.849418496,15781.3852954873,16958.8236798107,15025
2026-02-01,17277,17499.0328868139,17382.0202158631,17543.0920374565,16317
2026-03-01,23722,21452.9525260452,21527.2837461561,21912.6414231693,23631
2026-04-01,22024,21226.277884189,21470.4989618589,21931.4578105422,22054
2026-05-01,20581,20851.4526983684,20801.7019350848,21923.9249490324,19905
2026-06-01,19581,19360.2579217278,19219.1543620759,19132.3268285554,16378
2026-07-01,19714,19870.3814200842,19761.1994361417,18811.8668366693,16406
2026-08-01,21197,21047.89086221,21231.8186101198,20042.6874688222,17954
2026-09-01,23164,20271.1633141499,20472.133412437,19555.6874499561,17569
2026-10-01,17808,22017.1377512677,22030.2990061075,22634.8110863417,23036
```

## 十、四類診斷圖

每個範圍、每個模型均輸出 4 張 PNG 與對應向量 PDF，共 16 個圖型、32 個圖檔。下列是全樣本重估版本；測試前版本也在 figures 內。ACF 圖的橘色界線為近似 ±1.96/√n，非完整回歸校正界線。殘差對配適值的橘線為描述性的 LOESS，不是新的預測模型。

![LaggedMarket residuals_vs_fitted](figures/final_all70_LaggedMarket_residuals_vs_fitted.png)

![LaggedMarket qq](figures/final_all70_LaggedMarket_qq.png)

![LaggedMarket residual_time](figures/final_all70_LaggedMarket_residual_time.png)

![LaggedMarket acf](figures/final_all70_LaggedMarket_acf.png)

![LaggedMarketCPI residuals_vs_fitted](figures/final_all70_LaggedMarketCPI_residuals_vs_fitted.png)

![LaggedMarketCPI qq](figures/final_all70_LaggedMarketCPI_qq.png)

![LaggedMarketCPI residual_time](figures/final_all70_LaggedMarketCPI_residual_time.png)

![LaggedMarketCPI acf](figures/final_all70_LaggedMarketCPI_acf.png)

## 十一、檔案導航與重現

- `Regression_Diagnostics.md`：本文件，可直接交給其他 AI 讀取，含全部數字與原始 summary。
- `Regression_Diagnostics.html`：本文件的離線閱讀版，已內嵌主圖與 8 張全樣本診斷圖。
- `tables/coefficients.csv`：兩範圍、兩模型每一係數的 estimate、SE、t、p 與 95% CI。
- `tables/model_statistics.csv`：R²、Adjusted R²、F 檢定、估計筆數與參數數。
- `tables/vif.csv`：car::vif 的 term-level 輸出與解讀用調整尺度。
- `tables/*_column_vif.csv`：模型矩陣每一欄（含個別月份 dummy）VIF。
- `tables/diagnostic_tests.csv`：檢定統計量、p、適用性備註。
- `tables/residuals.csv`：日期、配適值、殘差、標準化殘差。
- `tables/test_actual_predictions_2025-11_2026-10.csv`：指定測試預測。
- `summaries/`：完整原生 summary(lm) 及 car::vif 輸出。
- `figures/`：有完整標題與座標的 PNG、PDF；`test_forecast_three_lines` 是主簡報圖。
- `models/`：四個實際 lm 物件。
- `input/`：本次使用的原始專案處理後 CSV 與既有測試預測快照。
- `logs/`：執行時間、R 環境與輸入 MD5。

在這個資料夾以終端機執行：

```sh
Rscript run_regression_diagnostics.R
```

或 RStudio 將工作目錄設為解壓後資料夾，再執行：

```r
source('run_regression_diagnostics.R')
```

所需套件：car、lmtest、ggplot2、forecast。重新執行會重建診斷輸出，不會更動原 repo 的預測管線。報告為本次執行的說明快照；R 程式可重建數值、模型、檢定與圖表。

來源：[GitHub 專案](https://github.com/LeoJeon/HyundaiTusconStudy)、`run_models.R`、`eda/tucson_us_monthly.csv`、`results/tables/details/test.csv`。此資料夾新增迴歸診斷與簡報圖；原有 12 模型預測及評分檔保留。實際提交與上傳狀態以 Git 歷史為準。
