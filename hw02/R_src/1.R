library(ggplot2)

data <- read.csv("//wsl.localhost/Ubuntu/home/aneta/repos/kop/hw02/results/wuf50-218-M_wuf50-0199/wuf50-0199.csv")

optimal_cost <- 22278

ggplot(data, aes(x = step)) +
  geom_line(aes(y = weight, color = "Cost"), size = 0.75) +   
  geom_line(aes(y = optimal_cost, color = "Optimal Cost"), size = 0.75) +
  geom_line(aes(y = best_cost, color = "Best Cost"), size = 0.75) +
  labs(
    x = "Step",
    y = "Cost"
  ) +
  scale_color_manual(
    values = c("Cost" = "blue", "Optimal Cost" = "green", "Best Cost" = "red")
  ) +
  theme_minimal() +
theme(legend.position = c(0.8, 0.2),
      legend.background = element_rect(fill = "white"))
