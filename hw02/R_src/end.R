library(ggplot2)
library(dplyr)

# Seznam datasetů
datasets <- c("wuf20-71", "wuf20-91", "wruf36-157", "wuf50-218", "wuf75-325", "wuf100-430")

# Cesta ke složce s daty
data_path <- "//wsl.localhost/Ubuntu/home/aneta/repos/kop/hw02/results/blackbox/all/"

# Barvy pro varianty
colors <- c("M" = "red", "N" = "pink", "Q" = "navy", "R" = "blue")

# Iterace přes datasety
for (dataset in datasets) {
  # Načtení dat
  file_path <- paste0(data_path, dataset, ".csv")
  data <- read.csv(file_path)
  
  # Histogram úspěšnosti
  p1 <- ggplot(data, aes(x = avg_succ, fill = variant)) +
    geom_histogram(binwidth = 0.1, position = "dodge") +
    labs(x = "Průměrná úspěšnost", y = "Počet instancí", fill = "Varianta") +
    theme_bw() +
    scale_fill_manual(values = colors)
  
  # Histogram počtu splněných klauzulí
  p2 <- ggplot(data, aes(x = avg_sat_clauses, fill = variant)) +
    geom_histogram(binwidth = 5, position = "dodge") +
    labs(x = "Počet splněných klauzulí", y = "Počet instancí", fill = "Varianta") +
    theme_bw() +
    scale_fill_manual(values = colors)
  
  data_filtered <- data %>%
    filter(variant %in% c("M", "N"))
  
  # Vykreslení grafu
  p3 <- ggplot(data_filtered, aes(x = avg_relative_error, fill = variant)) +
    geom_histogram(binwidth = 0.1, position = "dodge") +
    labs(x = "Průměrná relativní chyba", y = "Počet instancí", fill = "Varianta") +
    theme_bw() +
    scale_fill_manual(values = c("M" = "red", "N" = "pink"))
    
  
  # Uložení grafů do souborů
  ggsave(paste0("hist_succ_", dataset, ".png"), p1, width = 6, height = 4)
  ggsave(paste0("hist_clauses_", dataset, ".png"), p2, width = 6, height = 4)
  ggsave(paste0("hist_err_", dataset, ".png"), p3, width = 6, height = 4)
}
