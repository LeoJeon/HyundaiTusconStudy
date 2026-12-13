# Run from this folder: Rscript run_models.R
# Packages: forecast, ggplot2, randomForest, knitr, base64enc; original EDA also uses tidyverse/car.
args <- commandArgs(trailingOnly=FALSE)
script <- sub('^--file=', '', args[grepl('^--file=', args)])
if(length(script)) setwd(dirname(normalizePath(script)))
library(forecast)
library(ggplot2)
if(!requireNamespace('randomForest',quietly=TRUE))
  stop('Install randomForest first: install.packages("randomForest")')
for (d in c('tables/details','forecasts','figures','models','diagnostics'))
  dir.create(file.path('results',d), recursive=TRUE, showWarnings=FALSE)
set.seed(20261213)
df <- read.csv('eda/tucson_us_monthly.csv')
df$date <- as.Date(df$date)
stopifnot(nrow(df)==70, !anyNA(df), !anyDuplicated(df$date),
          identical(df$date, seq(as.Date('2021-01-01'), by='month', length.out=70)))
df$t <- seq_len(nrow(df))
models <- c('Naive','SeasonalNaive','Drift','ETS','AutoARIMA','TrendSeason',
            'STL_ETS','SalesLags','LaggedMarket','RandomForest','LaggedMarketCPI','RandomForestCPI')
warnings_log <- character()
predict_model <- function(name, train, h=1) {
  y <- ts(train$tucson_sales, start=c(2021,1), frequency=12)
  if(name=='Naive') return(naive(y,h=h))
  if(name=='SeasonalNaive') return(snaive(y,h=h))
  if(name=='Drift') return(rwf(y,h=h,drift=TRUE))
  if(name=='ETS') return(forecast(ets(y),h=h))
  if(name=='AutoARIMA') return(forecast(auto.arima(y, seasonal=TRUE,
                           stepwise=FALSE, approximation=FALSE),h=h))
  if(name=='TrendSeason') return(forecast(tslm(y~trend+season),h=h))
  if(name=='STL_ETS') return(stlf(y,h=h,method='ets',s.window='periodic'))
  # All regressors are historical. Market data use a two-month lag to allow publication delay.
  n <- nrow(train)
  dat <- train
  dat$lag1 <- c(NA, head(dat$tucson_sales,-1))
  dat$lag12 <- c(rep(NA,12),head(dat$tucson_sales,-12))
  dat$market2 <- c(NA,NA,head(dat$us_industry_sales,-2))/1e6
  dat$prod2 <- c(NA,NA,head(dat$us_lv_production_saar,-2))
  dat$cpi2 <- c(NA,NA,head(dat$cpi,-2))
  dat$month <- factor(dat$month,levels=1:12)
  f <- if(name=='SalesLags') tucson_sales~t+month+lag1+lag12 else
    tucson_sales~t+month+lag1+lag12+market2+prod2
  if(name %in% c('LaggedMarketCPI','RandomForestCPI')) f <- update(f, .~.+cpi2)
  if(name %in% c('RandomForest','RandomForestCPI')) {
    # Same six predictors as LaggedMarket; no target-derived shares or current-month X.
    # Settings fixed before this extension's run, without test-based tuning.
    # Per-window seed also makes results independent of model evaluation order.
    set.seed(20261213L+n)
    fit <- randomForest::randomForest(f, data=dat[complete.cases(dat[,all.vars(f)]),],
                ntree=500, mtry=2, nodesize=5, maxnodes=8)
  } else {
    fit <- lm(f,data=dat)
  }
  ext_y <- train$tucson_sales
  # For multi-step market scenarios only, unknown market/production stay at last observation.
  market <- c(train$us_industry_sales,rep(tail(train$us_industry_sales,1),h))
  prod <- c(train$us_lv_production_saar,rep(tail(train$us_lv_production_saar,1),h))
  cpi <- c(train$cpi,rep(tail(train$cpi,1),h))
  future_dates <- seq(tail(train$date,1),by='month',length.out=h+1)[-1]
  pred <- numeric(h)
  for(k in seq_len(h)) {
    i <- n+k
    nd <- data.frame(t=i,month=factor(as.integer(format(future_dates[k],'%m')),levels=1:12),
             lag1=ext_y[i-1],lag12=ext_y[i-12],market2=market[i-2]/1e6,prod2=prod[i-2],cpi2=cpi[i-2])
    pred[k] <- as.numeric(predict(fit,nd))
    ext_y <- c(ext_y,pred[k])
  }
  list(mean=pred,model=fit)
}
safe_predict <- function(m,tr,h) {
  withCallingHandlers(predict_model(m,tr,h),warning=function(w){
    warnings_log <<- c(warnings_log,paste(m,nrow(tr),conditionMessage(w),sep=' | '))
    invokeRestart('muffleWarning')
  })
}
evaluate_origins <- function(origins, phase) {
  out <- list(); k <- 0
  for(o in origins) {
    cat(phase,'origin',o,'\n')
    for(m in models) {
      f <- safe_predict(m,df[1:o,],1)
      k <- k+1
      out[[k]] <- data.frame(phase=phase,model=m,origin=df$date[o],date=df$date[o+1],
                    actual=df$tucson_sales[o+1],prediction=as.numeric(f$mean)[1])
    }
  }
  do.call(rbind,out)
}
metrics <- function(p) {
  out <- do.call(rbind,lapply(split(p,p$model),function(z){
    e <- z$prediction-z$actual
    data.frame(model=z$model[1],n=nrow(z),RMSE=sqrt(mean(e^2)),MAE=mean(abs(e)),
               MAPE=100*mean(abs(e)/z$actual),Bias=mean(e))
  }))
  rownames(out)<-NULL
  out[order(out$RMSE),]
}
# Model choice is locked using only observations 1:58. No test-month values enter selection.
cv <- evaluate_origins(36:57,'validation')
cv_score <- metrics(cv)
winner <- cv_score$model[1]
writeLines(winner,'results/models/selected_model.txt')
test <- evaluate_origins(58:69,'test')
test_score <- metrics(test)
stopifnot(nrow(cv)==22*length(models),nrow(test)==12*length(models),
          all(is.finite(cv$prediction)),all(is.finite(test$prediction)),
          max(cv$date)<min(test$date))
fixed <- do.call(rbind,lapply(models,function(m){
  f <- safe_predict(m,df[1:58,],12)
  data.frame(model=m,date=df$date[59:70],actual=df$tucson_sales[59:70],
             prediction=as.numeric(f$mean))
}))
fixed_score <- metrics(fixed)
stopifnot(nrow(fixed)==12*length(models),all(is.finite(fixed$prediction)))
for(nm in c('cv','cv_score','test','test_score','fixed','fixed_score'))
  write.csv(get(nm),file.path('results',if(nm %in% c('cv','test','fixed')) 'tables/details' else 'tables',paste0(nm,'.csv')),row.names=FALSE)
final_fit <- safe_predict(winner,df,12)
future <- data.frame(date=seq(tail(df$date,1),by='month',length.out=13)[-1],
                     prediction=as.numeric(final_fit$mean))
if(!is.null(final_fit$lower)) {
  future$lower80<-as.numeric(final_fit$lower[,1]);future$upper80<-as.numeric(final_fit$upper[,1])
  future$lower95<-as.numeric(final_fit$lower[,2]);future$upper95<-as.numeric(final_fit$upper[,2])
}
write.csv(future,'results/forecasts/future_forecast.csv',row.names=FALSE)
saveRDS(final_fit,'results/models/selected_model.rds')
rf_fit <- safe_predict('RandomForest',df,12)
saveRDS(rf_fit$model,'results/models/random_forest_model.rds')
write.csv(data.frame(date=future$date,prediction=as.numeric(rf_fit$mean)),
          'results/forecasts/random_forest_future.csv',row.names=FALSE)
capture.output(rf_fit$model,file='results/models/random_forest_details.txt')
for(m in c('LaggedMarketCPI','RandomForestCPI')) {
  cf <- safe_predict(m,df,12)
  saveRDS(cf$model,paste0('results/models/',m,'_model.rds'))
  write.csv(data.frame(date=future$date,prediction=as.numeric(cf$mean)),
            paste0('results/forecasts/',m,'_future.csv'),row.names=FALSE)
}
writeLines(unique(warnings_log),'results/diagnostics/warnings.txt')
capture.output(sessionInfo(),file='results/diagnostics/sessionInfo.txt')
capture.output(final_fit$model,file='results/models/model_details.txt')
print(cv_score); print(test_score); print(fixed_score); print(future)
theme_set(theme_minimal(base_size=12))
p <- ggplot(test,aes(date,prediction,colour=model))+geom_line()+
  geom_line(data=df[59:70,],aes(date,tucson_sales),inherit.aes=FALSE,linewidth=1.1,colour='black')+
  labs(title='One-month-ahead test forecasts',subtitle='Black = actual; every model uses the same information cutoff',y='Vehicles',x=NULL)
ggsave('results/figures/test_comparison.png',p,width=11,height=6,dpi=150)
p <- ggplot(test_score,aes(reorder(model,RMSE),RMSE))+geom_col(fill='#167d9a')+
  coord_flip()+labs(title='Test RMSE (lower is better)',x=NULL,y='Vehicles')
ggsave('results/figures/model_errors.png',p,width=9,height=5,dpi=150)
p <- ggplot(df,aes(date,tucson_sales))+geom_line(colour='#334155')+
  geom_line(data=future,aes(date,prediction),colour='#d65f26',linewidth=1)+
  labs(title=paste('12-month forecast:',winner),subtitle='Forecast origin: October 2026; no November/December actuals in supplied data',x=NULL,y='Vehicles')
if('lower95'%in%names(future)) p<-p+geom_ribbon(data=future,aes(x=date,y=NULL,ymin=lower95,ymax=upper95),inherit.aes=FALSE,fill='#d65f26',alpha=.15)
ggsave('results/figures/future_forecast.png',p,width=10,height=5,dpi=150)
cat('SELECTED:',winner,'\n')
