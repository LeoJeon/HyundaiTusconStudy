library(dplyr)
library(readxl)
library(ggplot2)
library(tidyr)
library(tidyverse)
library(dbplyr)
library(janitor)
library(forecast)
TucsonUSMonthly <- read_rds("C:/Rtemp/Clean Hyundai Sheet/TucsonUS2026Sales.rds")

cor(TucsonUSMonthly$Tucson_Sales, TucsonUSMonthly$cpi)
cor(TucsonUSMonthly$Tucson_Sales, TucsonUSMonthly$cpi, method = "spearman")
cor.test(TucsonUSMonthly$Tucson_Sales, TucsonUSMonthly$fed_funds_rate)

sig_test2 <- summary(lm(TucsonUSMonthly$Tucson_Sales ~ TucsonUSMonthly$cpi + TucsonUSMonthly$consumer_sentiment, TucsonUSMonthly))
sig_test2

#testing for seasonality
Tucson_ts <- ts(TucsonUSMonthly$Tucson_Sales, start = c(2021, 1), frequency = 12)
ggseasonplot(Tucson_ts, year.labels = FALSE) 
ggsubseriesplot(Tucson_ts)
ggAcf(Tucson_ts, lag.max = 24)
