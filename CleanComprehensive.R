library(dplyr)
library(readxl)
library(ggplot2)
library(tidyr)
library(tidyverse)
library(dbplyr)
library(janitor)
library(forecast)
TusconUSMonthly <- read_rds("C:/Rtemp/Clean Hyundai Sheet/TusconUSMonthly.rds")
glimpse(TusconUSMonthly)
cor(TusconUSMonthly$Tuscon_Sales, TusconUSMonthly$cpi)
cor(TusconUSMonthly$Tuscon_Sales, TusconUSMonthly$cpi, method = "spearman")
cor.test(TusconUSMonthly$Tuscon_Sales, TusconUSMonthly$fed_funds_rate)

sig_test2 <- summary(lm(TusconUSMonthly$Tuscon_Sales ~ TusconUSMonthly$cpi + TusconUSMonthly$consumer_sentiment, TusconUSMonthly))
sig_test2


predictors <- TusconUSMonthly[, c("TusconUSMonthly$cpi", "TusconUSMonthly$fed_funds_rate", "TusconUSMonthly$tuscon_sales")]
predictors <- TusconUSMonthly[sapply(TusconUSMonthly, is.numeric)]

#testing for seasonality
Tuscon_ts <- ts(TusconUSMonthly$Tuscon_Sales, start = c(2021, 1), frequency = 12)
ggseasonplot(Tuscon_ts, year.labels = FALSE) 
ggsubseriesplot(Tuscon_ts)
ggAcf(Tuscon_ts, lag.max = 24)
