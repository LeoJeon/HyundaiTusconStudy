# Execute original EDA calculations. Only corrplot display is substituted because package is unavailable.
args <- commandArgs(trailingOnly=FALSE)
script <- sub('^--file=', '', args[grepl('^--file=', args)])
if(length(script)) setwd(dirname(normalizePath(script)))
for (d in c('tables/details','forecasts','figures','models','diagnostics'))
  dir.create(file.path('results',d), recursive=TRUE, showWarnings=FALSE)
knitr::purl('eda/EDA.qmd',output='eda/EDA_extracted.R',documentation=0,quiet=TRUE)
z <- readLines('eda/EDA_extracted.R')
z <- z[z!='library(corrplot)']
writeLines(z,'eda/EDA_compatible.R')
# Keep the statistical calculations intact; substitute only the unavailable correlation-matrix plot.
COL2 <- function(palette,n) grDevices::colorRampPalette(c('#b2182b','white','#2166ac'))(n)
corrplot <- function(corr,...) {
  heatmap(corr,Rowv=NA,Colv=NA,scale='none',col=COL2('',200),
          margins=c(12,12),main='Correlation matrix (base R substitute)')
}
pdf('results/figures/EDA_plots.pdf',width=11,height=8)
setwd('eda')
source('EDA_compatible.R',echo=TRUE,print.eval=TRUE,max.deparse.length=10000)
setwd('..')
dev.off()
writeLines(c('EDA executed successfully.',
 'Original file untouched. corrplot library removed in derived copy; plot replaced with base heatmap.',
 'No changes to statistical calculations. See run_RStudio.log (when using run_in_rstudio.R) and EDA_plots.pdf.'),
 'results/diagnostics/EDA_reproduction_notes.txt')
