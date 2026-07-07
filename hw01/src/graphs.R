# install.packages("ggplot2")
# install.packages("dplyr")
# install.packages("crayon")

library(ggplot2)
library(dplyr)

# Path
rootPath <- "../results" # Path to results
programs <- list.dirs(path = rootPath, recursive = FALSE, full.names = TRUE)
outputFolder <- "../results/graphs" # Path where to put graphs
dir.create(outputFolder, showWarnings = FALSE)

# Init
allData <- data.frame()

# Read from csvs and adding program and dataset columns
for (programPath in programs) {
  programName <- basename(programPath)
  datasets <- list.files(path = programPath, pattern = "*.csv", full.names = TRUE)
  
  for (file in datasets) {
    data <- read.csv(file, header = TRUE)
    datasetName <- gsub(".csv", "", basename(file))
    data$Program <- programName
    data$Dataset <- datasetName
    allData <- rbind(allData, data)
  }
}

# Datasets name
datasets <- unique(allData$Dataset)

for (dataset in datasets) {
  datasetData <- allData %>% filter(Dataset == dataset)
  
  # Histogram pro průměrnou úspěšnost
  f_hist <- ggplot(datasetData, aes(x = Avg.success.rate, fill = Program)) +
    geom_histogram(bins = 30, alpha = 0.6, position = "identity") +
    theme_bw() +
    labs(title = paste("Histogram - Průměrná úspěšnost pro", dataset),
         x = "Průměrná úspěšnost (%)", y = "Počet instancí")
  
  # ECDF pro průměrný počet iterací
  f_ecdf_steps <- ggplot(datasetData, aes(x = Avg.steps, color = Program)) +
    stat_ecdf(geom = "step") +
    theme_bw() +
    labs(title = paste("ECDF - Průměrný počet iterací pro", dataset),
         x = "Počet iterací", y = "Pravděpodobnost")
  
  # ECDF pro vážený počet iterací
  f_ecdf_fined <- ggplot(datasetData, aes(x = Avg.fined, color = Program)) +
    stat_ecdf(geom = "step") +
    theme_bw()
    labs(title = paste("ECDF - Vážený počet iterací pro", dataset),
         x = "Počet iterací", y = "Pravděpodobnost")
  
  # Show graphs
  ggsave(filename = file.path(outputFolder, paste0("hist_avg_success_", dataset, ".png")), plot = f_hist, width = 8, height = 6)
  ggsave(filename = file.path(outputFolder, paste0("ecdf_avg_steps_", dataset, ".png")), plot = f_ecdf_steps, width = 8, height = 6)
  ggsave(filename = file.path(outputFolder, paste0("ecdf_avg_fined_", dataset, ".png")), plot = f_ecdf_fined, width = 8, height = 6)
}

# Histogram pro průměrnou úspěšnost
f_hist_all <- ggplot(allData, aes(x = Avg.success.rate, fill = Program)) +
  geom_histogram(bins = 30, alpha = 0.6, position = "identity") +
  theme_bw() +
  labs(title = paste("Histogram - Průměrná úspěšnost přes všechny datasety"),
       x = "Průměrná úspěšnost (%)", y = "Počet instancí")

# ECDF pro průměrný počet iterací
f_ecdf_steps_all <- ggplot(allData, aes(x = Avg.steps, color = Program)) +
  stat_ecdf(geom = "step") +
  theme_bw() +
  labs(title = paste("ECDF - Průměrný počet iterací přes všechny datasety"),
       x = "Počet iterací", y = "Pravděpodobnost")

# ECDF pro vážený počet iterací
f_ecdf_fined_all <- ggplot(allData, aes(x = Avg.fined, color = Program)) +
  stat_ecdf(geom = "step") +
  theme_bw() +
  labs(title = paste("ECDF - Vážený počet iterací přes všechny datasety"),
       x = "Počet iterací", y = "Pravděpodobnost")

# Show graphs
ggsave(filename = file.path(outputFolder, "hist_avg_success_all.png"), plot = f_hist_all, width = 10, height = 8)
ggsave(filename = file.path(outputFolder, "ecdf_avg_steps_all.png"), plot = f_ecdf_steps_all, width = 10, height = 8)
ggsave(filename = file.path(outputFolder, "ecdf_avg_fined_all.png"), plot = f_ecdf_fined_all, width = 10, height = 8)