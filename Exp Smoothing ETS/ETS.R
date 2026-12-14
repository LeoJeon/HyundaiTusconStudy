tuc <- read_rds("data/TucsonUS2026Sales.rds")

y <- ts(tuc$Tucson_Sales, start = c(2021, 1), frequency = 12)
trainperiod <- window(y, end = c(2025, 10))
testperiod <- window(y, start = c(2025, 11))

m_arima <- Arima(trainperiod, order = c(0,1,2), seasonal = c(1,0,0), lambda = 0, biasadj = TRUE)
m_ets <- ets(trainperiod, lambda = 0, biasadj = TRUE)
summary(m_ets)

forecasts <- list(
  snaive = snaive(trainperiod, h = 12),
  arima = forecast(m_arima, h = 12),
  ets = forecast(m_ets, h = 12),
  stlf = stlf(trainperiod, lambda = 0, biasadj = TRUE, h = 12))

map_dfr(forecasts, ~ as_tibble_row(accuracy(.x, testperiod)["Test set", c("RMSE", "MAE", "MAPE", "MASE")]),
        .id = "model")

autoplot(forecasts$arima) + autolayer(forecasts$ets$mean, series = "ETS") + autolayer(testperiod, series = "Actual")

#result of summary
#arima does show the lowest error numbers out of all the other tests run in this batch 
  #naive
  #ets exp. smoothing 
  #stlf