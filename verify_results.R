# Independent artifact checks; does not train models or use test results to tune them.
local({
  raw <- read.csv('eda/tucson_us_monthly.csv')
  sizes <- c(cv=22L,test=12L,fixed=12L)
  notes <- character()
  for(phase in names(sizes)) {
    p <- read.csv(paste0('results/tables/details/',phase,'.csv'))
    s <- read.csv(paste0('results/tables/',phase,'_score.csv'))
    stopifnot(nrow(p)==sizes[[phase]]*12L, length(unique(p$model))==12L,
              all(table(p$model)==sizes[[phase]]), !anyDuplicated(p[c('model','date')]),
              all(is.finite(p$prediction)),
              all(p$actual==raw$tucson_sales[match(p$date,raw$date)]))
    for(m in s$model) {
      z <- p[p$model==m,]; e <- z$prediction-z$actual
      expected <- c(sqrt(mean(e^2)),mean(abs(e)),100*mean(abs(e)/z$actual),mean(e))
      reported <- unlist(s[s$model==m,c('RMSE','MAE','MAPE','Bias')],use.names=FALSE)
      stopifnot(max(abs(expected-reported))<1e-7)
    }
    # Regression check: all predictions of the original twelve models must remain unchanged.
    old <- read.csv(text=system2('git',c('show',paste0('3e75792:results/',phase,'.csv')),
                                stdout=TRUE))
    joined <- merge(old,p,by=c('model','date'),suffixes=c('_old','_new'))
    stopifnot(nrow(joined)==nrow(old),
              max(abs(joined$prediction_old-joined$prediction_new))<1e-7)
    notes <- c(notes,paste('PASS:',phase,'counts, dates, finite values, metric recomputation, original-twelve predictions unchanged.'))
  }
  cv <- read.csv('results/tables/details/cv.csv'); te <- read.csv('results/tables/details/test.csv')
  stopifnot(max(cv$date)<min(te$date),all(cv$origin<cv$date),all(te$origin<te$date))
  notes <- c(notes,'PASS: validation/test periods do not overlap; origins precede target dates.')
  forest <- readRDS('results/models/random_forest_model.rds')
  stopifnot(inherits(forest,'randomForest'),forest$ntree==500,forest$mtry==2)
  notes <- c(notes,'PASS: saved forest has expected type, tree count and mtry.')
  writeLines(notes,'results/diagnostics/verification.txt'); cat(paste(notes,collapse='\n'),'\n')
})
