# Reproduce: Rscript run_regression_diagnostics.R
# From the repository in RStudio: source('results/regression_diagnostics/run_regression_diagnostics.R').
# Uses copied project inputs. Does not rerun/overwrite the original forecasting pipeline.
local({
old_wd <- getwd()
on.exit(setwd(old_wd), add=TRUE)
# Prefer source()'s actual file over a caller's --file argument.
source_path <- tryCatch(sys.frame(1)$ofile, error=function(e) NULL)
args <- commandArgs(trailingOnly=FALSE)
script_path <- sub('^--file=', '', args[grepl('^--file=', args)])
if(length(source_path)) setwd(dirname(normalizePath(source_path))) else
  if(length(script_path)) setwd(dirname(normalizePath(script_path)))

for(p in c('car','lmtest','ggplot2','forecast'))
  if(!requireNamespace(p,quietly=TRUE)) stop('Missing package: ',p)
library(ggplot2)
options(contrasts=c('contr.treatment','contr.poly'), digits=10)
for(d in c('tables','summaries','figures','models','logs')) dir.create(d,showWarnings=FALSE)
logcon <- file('logs/execution.txt','wt'); sink(logcon,split=TRUE)
log_active <- TRUE
on.exit(if(log_active) {sink(); close(logcon)}, add=TRUE)
cat('Started: ',format(Sys.time(),tz='Asia/Taipei'),' Asia/Taipei\n',sep='')
cat('RStudio context:',Sys.getenv('RSTUDIO'),'; R:',R.version.string,'\n')
df <- read.csv('input/tucson_us_monthly.csv'); df$date <- as.Date(df$date)
stopifnot(nrow(df)==70, !anyNA(df), !anyDuplicated(df$date))
features <- function(z) {
  z$t <- seq_len(nrow(z)); z$lag1<-c(NA,head(z$tucson_sales,-1))
  z$lag12<-c(rep(NA,12),head(z$tucson_sales,-12))
  z$market2<-c(NA,NA,head(z$us_industry_sales,-2))/1e6
  z$prod2<-c(NA,NA,head(z$us_lv_production_saar,-2))
  z$cpi2<-c(NA,NA,head(z$cpi,-2))
  z$month<-factor(z$month,levels=1:12);z
}
dat <- features(df)
forms<-list(LaggedMarket=tucson_sales~t+month+lag1+lag12+market2+prod2,
 LaggedMarketCPI=tucson_sales~t+month+lag1+lag12+market2+prod2+cpi2)
allcoef<-allstats<-allvif<-alltests<-allres<-list(); fits<-list(); idx<-0
save_plot <- function(p,name,w=10,h=6) {
  ggsave(paste0('figures/',name,'.png'),p,width=w,height=h,dpi=240,bg='white')
  ggsave(paste0('figures/',name,'.pdf'),p,width=w,height=h,device=grDevices::pdf)
}
theme_set(theme_minimal(base_size=14)+theme(plot.title=element_text(face='bold',size=18),
  plot.subtitle=element_text(size=11),legend.position='bottom',panel.grid.minor=element_blank()))
for(scope in c('final_all70','pretest_first58')) {
 n<-if(scope=='final_all70')70 else 58
 z<-dat[1:n,]
 for(m in names(forms)) {
  idx<-idx+1;fit<-lm(forms[[m]],data=z,na.action=na.omit); fits[[paste(scope,m,sep='_')]]<-fit
  sm<-summary(fit);tag<-paste(scope,m,sep='_');saveRDS(fit,paste0('models/',tag,'.rds'))
  capture.output({cat('Scope:',scope,'\nRaw rows:',n,'\nEffective rows:',nobs(fit),'\n')
    cat('Effective dates:',as.character(z$date[complete.cases(z[,all.vars(forms[[m]])])][1]),'to',as.character(tail(z$date,1)),'\n')
    print(formula(fit));print(sm);cat('\ncar::vif output:\n');print(car::vif(fit))},file=paste0('summaries/',tag,'_summary.txt'))
  co<-as.data.frame(coef(sm));names(co)<-c('estimate','std_error','t_value','p_value')
  co<-data.frame(scope=scope,model=m,term=rownames(co),co,row.names=NULL)
  ci<-confint(fit);co$conf_low_95<-ci[,1];co$conf_high_95<-ci[,2];allcoef[[idx]]<-co
  fs<-sm$fstatistic
  st<-data.frame(scope=scope,model=m,raw_rows=n,n=nobs(fit),parameters=fit$rank,
    df_residual=df.residual(fit),r_squared=sm$r.squared,adjusted_r_squared=sm$adj.r.squared,
    residual_std_error=sm$sigma,F_statistic=unname(fs[1]),F_df1=unname(fs[2]),F_df2=unname(fs[3]),
    F_p_value=pf(fs[1],fs[2],fs[3],lower.tail=FALSE),formula=paste(deparse(formula(fit)),collapse=' '))
  allstats[[idx]]<-st
  v<-car::vif(fit)
  if(is.matrix(v)) {
    vv<-data.frame(term=rownames(v),GVIF=v[,1],df=v[,2],GVIF_adjusted=v[,3],
      VIF_comparable=v[,1]^(1/v[,2]),row.names=NULL)
  }else vv<-data.frame(term=names(v),GVIF=as.numeric(v),df=1,GVIF_adjusted=sqrt(v),VIF_comparable=as.numeric(v))
  vv<-data.frame(scope=scope,model=m,vv);allvif[[idx]]<-vv
  # Supplement: individual model-matrix column VIFs (11 month dummies vs January).
  X<-model.matrix(fit)[,-1,drop=FALSE]
  dv<-sapply(seq_len(ncol(X)),function(j) 1/(1-summary(lm(X[,j]~X[,-j,drop=FALSE]))$r.squared))
  write.csv(data.frame(column=colnames(X),VIF=as.numeric(dv)),paste0('tables/',tag,'_column_vif.csv'),row.names=FALSE)
  rr<-data.frame(scope=scope,model=m,date=z$date[as.integer(rownames(model.frame(fit)))],
    fitted=fitted(fit),residual=residuals(fit),standardized_residual=rstandard(fit))
  allres[[idx]]<-rr
  tsout<-list()
  add_test<-function(name,x,note='') data.frame(scope=scope,model=m,test=name,
    statistic=unname(x$statistic),df=if(length(x$parameter))paste(x$parameter,collapse=', ')else NA,
    p_value=x$p.value,note=note)
  tsout[[1]]<-add_test('Breusch-Godfrey order 1',lmtest::bgtest(fit,order=1),
    'LM test for serial correlation allowing lagged dependent variables; asymptotic p-value.')
  tsout[[2]]<-add_test('Breusch-Godfrey order 6',lmtest::bgtest(fit,order=6),
    'Exploratory asymptotic test; limited sample and residual degrees of freedom.')
  tsout[[3]]<-add_test('Ljung-Box lag 6',Box.test(residuals(fit),lag=6,type='Ljung-Box',fitdf=0),
    'Nominal residual check only: fitdf=0 does not correct for fitted dynamic regression.')
  tsout[[4]]<-add_test('Ljung-Box lag 12',Box.test(residuals(fit),lag=12,type='Ljung-Box',fitdf=0),
    'Nominal residual check only: fitdf=0 does not correct for fitted dynamic regression.')
  tsout[[5]]<-add_test('Studentized Breusch-Pagan (Koenker)',lmtest::bptest(fit,studentize=TRUE),
    'Variance regressors are all original RHS terms; asymptotic p-value.')
  tsout[[6]]<-add_test('Shapiro-Wilk',shapiro.test(residuals(fit)),
    'Normality check on fitted residuals; interpret jointly with Q-Q plot and dependence.')
  e<-residuals(fit);dw<-sum(diff(e)^2)/sum(e^2)
  tsout[[7]]<-data.frame(scope=scope,model=m,test='Durbin-Watson statistic only',statistic=dw,
    df=NA,p_value=NA,note='No conventional DW p-value: model contains lagged dependent variables. Prefer BG tests.')
  alltests[[idx]]<-do.call(rbind,tsout)
  sub<-paste0(if(scope=='final_all70')'Final fit: Jan 2022-Oct 2026'else'Pre-test fit: Jan 2022-Oct 2025',
    '; n = ',nobs(fit),'; month reference = January')
  p<-ggplot(rr,aes(fitted,residual))+geom_hline(yintercept=0,linetype=2,colour='#64748B')+
    geom_point(colour='#2454A6',size=2)+geom_smooth(method='loess',formula=y~x,se=FALSE,colour='#C76D2B')+
    labs(title=paste(m,': residuals vs fitted'),subtitle=sub,x='Fitted monthly sales (vehicles)',y='Residual (vehicles)')
  save_plot(p,paste0(tag,'_residuals_vs_fitted'))
  p<-ggplot(rr,aes(sample=standardized_residual))+stat_qq(colour='#2454A6')+
    stat_qq_line(colour='#C76D2B')+labs(title=paste(m,': normal Q-Q plot'),subtitle=sub,
      x='Theoretical standard normal quantiles',y='Standardized residual quantiles')
  save_plot(p,paste0(tag,'_qq'))
  p<-ggplot(rr,aes(date,residual))+geom_hline(yintercept=0,linetype=2,colour='#64748B')+
    geom_line(colour='#2454A6')+geom_point(colour='#2454A6')+
    labs(title=paste(m,': residuals over time'),subtitle=sub,x='Month',y='Residual (vehicles)')
  save_plot(p,paste0(tag,'_residual_time'))
  ac<-acf(e,plot=FALSE,lag.max=min(24,length(e)-1)); ad<-data.frame(lag=as.numeric(ac$lag)[-1],acf=as.numeric(ac$acf)[-1])
  cutoff<-qnorm(.975)/sqrt(length(e))
  p<-ggplot(ad,aes(lag,acf))+geom_hline(yintercept=0)+geom_segment(aes(xend=lag,yend=0),colour='#2454A6',linewidth=.8)+
    geom_hline(yintercept=c(-cutoff,cutoff),linetype=2,colour='#C76D2B')+
    scale_x_continuous(breaks=seq(0,24,3))+labs(title=paste(m,': residual ACF'),subtitle=paste(sub,'; bands: approximate +/-1.96/sqrt(n)'),
      x='Lag (months)',y='Residual autocorrelation')
  save_plot(p,paste0(tag,'_acf'))
 }
}
for(pair in list(c('coefficients','allcoef'),c('model_statistics','allstats'),c('vif','allvif'),c('diagnostic_tests','alltests'),c('residuals','allres')))
 write.csv(do.call(rbind,get(pair[2])),paste0('tables/',pair[1],'.csv'),row.names=FALSE,na='')
# Independently recreate the four requested/matching forecasts and compare to saved output.
saved<-read.csv('input/test_predictions_original.csv');saved$date<-as.Date(saved$date)
wanted<-c('LaggedMarket','LaggedMarketCPI','STL_ETS','SeasonalNaive')
wide<-data.frame(date=df$date[59:70],actual=df$tucson_sales[59:70])
for(m in wanted) {
 vals<-numeric(12)
 for(k in 1:12) {
  o<-57+k
  if(m %in% names(forms)) vals[k]<-predict(lm(forms[[m]],data=dat[1:o,]),newdata=dat[o+1,,drop=FALSE])
  else if(m=='STL_ETS') vals[k]<-as.numeric(forecast::stlf(ts(df$tucson_sales[1:o],start=c(2021,1),frequency=12),h=1,method='ets',s.window='periodic')$mean)
  else vals[k]<-df$tucson_sales[o+1-12]
 }
 ss<-saved[saved$model==m,];ss<-ss[order(ss$date),]
 delta<-max(abs(vals-ss$prediction));stopifnot(nrow(ss)==12,identical(ss$date,wide$date),delta<1e-6)
 wide[[m]]<-vals;cat('Verified forecast reproduction:',m,'max absolute difference:',delta,'\n')
}
write.csv(wide,'tables/test_actual_predictions_2025-11_2026-10.csv',row.names=FALSE)
long<-rbind(data.frame(date=wide$date,series='Actual',value=wide$actual),
 data.frame(date=wide$date,series='LaggedMarket',value=wide$LaggedMarket),
 data.frame(date=wide$date,series='SeasonalNaive',value=wide$SeasonalNaive))
long$series<-factor(long$series,levels=c('Actual','LaggedMarket','SeasonalNaive'))
p<-ggplot(long,aes(date,value,colour=series,linetype=series,linewidth=series))+
 geom_line()+geom_point(size=2)+scale_colour_manual(values=c(Actual='#17243A',LaggedMarket='#2454A6',SeasonalNaive='#C76D2B'))+
 scale_linetype_manual(values=c(Actual='solid',LaggedMarket='solid',SeasonalNaive='dashed'))+
 scale_linewidth_manual(values=c(Actual=1.1,LaggedMarket=.9,SeasonalNaive=.8),guide='none')+
 scale_x_date(date_breaks='2 months',date_labels='%Y-%m')+scale_y_continuous(labels=function(x)format(x,big.mark=',',scientific=FALSE))+
 labs(title='Tucson US sales: actual vs one-month-ahead forecasts',
  subtitle='Nov 2025-Oct 2026 | Expanding training window; updated monthly',
  x='Forecast month',y='Monthly sales (vehicles)',colour=NULL,linetype=NULL,
  caption='SeasonalNaive = same month last year. Source: HyundaiTusconStudy saved test forecasts, independently reproduced.')
save_plot(p,'test_forecast_three_lines',12,6.8)
# Fixed-estimation snapshot comparison, NOT held-out forecasting scores.
cat('\nFull fit statistics:\n');print(do.call(rbind,allstats))
cat('\nTests:\n');print(do.call(rbind,alltests))
capture.output(sessionInfo(),file='logs/sessionInfo.txt')
write.csv(data.frame(file=c('input/tucson_us_monthly.csv','input/test_predictions_original.csv'),
 md5=unname(tools::md5sum(c('input/tucson_us_monthly.csv','input/test_predictions_original.csv')))),
 'logs/input_checksums.csv',row.names=FALSE)
cat('Completed: ',format(Sys.time(),tz='Asia/Taipei'),' Asia/Taipei\n',sep='')
sink();close(logcon)
log_active <- FALSE
# Remove print-method padding at line ends without altering reported values.
for(file in list.files(c('summaries','logs'), pattern='\\.txt$', full.names=TRUE)) {
  lines <- readLines(file, warn=FALSE)
  writeLines(sub('[ \t]+$', '', lines), file)
}
})
