tuc <- read_rds("data/TucsonUS2026Sales.rds")
glimpse(tuc)
y <- ts(tuc$Tucson_Sales, start = c(2021, 1), frequency = 12)
lcpi <- ts(log(tuc$cpi), start = c(2021, 1), frequency = 12) 
autoplot(cbind(y, lcpi), facets = TRUE)

ndiffs(log(y))
nsdiffs(log(y))
#same test but using autoarima fucn 
tuc_fit <- auto.arima(y, lambda = 0, biasadj = TRUE) 
summary(tuc_fit)
checkresiduals(tuc_fit)

##notes 
#All of them were significant 

#sar1 = 0.40 shows seasonality, data is pretty seasonal 

#prediction intervals are large because sigma^2 sqrt(0.025), 16%

#residuals analysis: points linger around 0, 
  #large positive residual 0.4 shows erratic market behavior during 2021
  #neg. residuals show overforecast 

#Control Test ACF of residuals show most stay within blue lines,
  #-0.22 shows that there may be more optimizing that can be done

#Histogram shows decent normal distribution, left tail is from 2021 

#Q*'s p val shows 0.31, noise is indistinguishable with residuals 