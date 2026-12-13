# Open HyundaiTusconStudy.Rproj first, then source this file in RStudio.
# Executes actual analyses; records execution context and stops on failure.
local({
  for (d in c('tables/details','forecasts','figures','models','diagnostics'))
    dir.create(file.path('results',d), recursive=TRUE, showWarnings=FALSE)
  log_name <- if(Sys.getenv("RSTUDIO")=="1") "run_RStudio.log" else "run_Rscript.log"
  log_file <- file(file.path("results/diagnostics",log_name), open = "wt")
  sink(log_file, split = TRUE)
  on.exit({sink(); close(log_file)}, add = TRUE)
  cat("Started:", format(Sys.time(), tz = "Asia/Taipei"), "Asia/Taipei\n")
  cat("Working directory:", getwd(), "\n")
  cat("RStudio:", Sys.getenv("RSTUDIO"), "\n")
  cat("Developed with ChatGPT/Codex assistance.\n")
  source("reproduce_eda.R", local = .GlobalEnv)
  source("run_models.R", local = .GlobalEnv)
  source("make_report.R", local = .GlobalEnv)
  source("verify_results.R", local = .GlobalEnv)
  cat("Completed successfully:", format(Sys.time(), tz = "Asia/Taipei"), "Asia/Taipei\n")
})
