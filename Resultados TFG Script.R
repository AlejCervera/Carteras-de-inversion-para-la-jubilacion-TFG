###############################################################
# TFG - COMPARACIÓN DE PLANES DE PENSIONES / CARTERAS
# Autor: 
# Objetivo:
# Comparar una cartera clásica 60/40 vs cartera alternativa
# mediante análisis histórico y simulación Monte Carlo
###############################################################

###############################################################
# BLOQUE 0. PARÁMETROS EDITABLES
###############################################################

# -------- Archivo ----------
file_path <- "./Datos/DATA_TFG.csv"

# -------- Pesos cartera clásica ----------
weights_classic <- c(
  SP500 = 0.60,
  Bonds = 0.40
)

# -------- Pesos cartera alternativa ----------
weights_alternative <- c(
  MSCI = 0.50,
  REITs = 0.20,
  Commodities = 0.30
)

# -------- Tasa libre de riesgo ----------
# Si no tienes Euribor 3M diario, usa valor fijo anual
risk_free_annual <- 0.02   # 2%

# -------- Monte Carlo ----------
n_simulations <- 10000
investment_horizon_years <- 20
initial_capital <- 100000
annual_contribution <- 5000
shortfall_threshold <- 400000

# -------- Reproducibilidad ----------
set.seed(123)

###############################################################
# BLOQUE 1. LIBRERÍAS
###############################################################

required_packages <- c(
  "tidyverse",
  "readr",
  "dplyr",
  "tidyr",
  "lubridate",
  "xts",
  "zoo",
  "PerformanceAnalytics",
  "MASS",
  "ggplot2",
  "moments",
  "reshape2",
  "scales"
)

installed <- rownames(installed.packages())

for(pkg in required_packages){
  if(!(pkg %in% installed)){
    install.packages(pkg)
  }
  library(pkg, character.only = TRUE)
}

###############################################################
# BLOQUE 2. IMPORTACIÓN Y LIMPIEZA DE DATOS
###############################################################

# Formato esperado:
# Date | SP500 | Bonds | MSCI_World | REITs | Commodities

prices_raw <- read_csv(file_path)

# Conversión de fecha
prices_raw <- prices_raw %>%
  mutate(Date = as.Date(Date)) %>%
  arrange(Date)

# Comprobar duplicados
duplicates <- prices_raw %>%
  filter(duplicated(Date))

if(nrow(duplicates) > 0){
  warning("Existen fechas duplicadas. Se conservará la primera observación.")
  
  prices_raw <- prices_raw %>%
    distinct(Date, .keep_all = TRUE)
}

# Eliminar filas completamente vacías
prices_clean <- prices_raw %>%
  filter(if_any(-Date, ~ !is.na(.)))

# Mantener únicamente fechas comunes entre todos los activos
prices_clean <- prices_clean %>%
  drop_na()

# Verificación básica
if(nrow(prices_clean) == 0){
  stop("No quedan observaciones tras limpieza. Revisa el CSV.")
}

prices_clean <- prices_clean[,-1]

# Convertir a xts
prices_xts <- xts(
  prices_clean %>% dplyr::select(-Date),
  order.by = prices_clean$Date
)

print("Datos cargados correctamente")
print(head(prices_xts))

###############################################################
# BLOQUE 3. CÁLCULO DE RENDIMIENTOS
###############################################################

# Rendimientos logarítmicos:
# r_t = ln(P_t / P_t-1)

returns_xts <- diff(log(prices_xts))

# Eliminar primera fila NA
returns_xts <- na.omit(returns_xts)

colnames(returns_xts)

print("Rendimientos calculados correctamente")

###############################################################
# BLOQUE 4. CONSTRUCCIÓN DE CARTERAS
###############################################################

create_portfolio_returns <- function(returns_data, weights){
  
  missing_assets <- setdiff(names(weights), colnames(returns_data))
  
  if(length(missing_assets) > 0){
    stop(paste("Faltan activos:", paste(missing_assets, collapse = ", ")))
  }
  
  selected_returns <- returns_data[, names(weights)]
  
  portfolio_returns <- Return.portfolio(
    R = selected_returns,
    weights = weights,
    rebalance_on = NA
  )
  
  return(portfolio_returns)
}

# Cartera clásica
classic_returns <- create_portfolio_returns(
  returns_xts,
  weights_classic
)

# Cartera alternativa
alternative_returns <- create_portfolio_returns(
  returns_xts,
  weights_alternative
)

portfolio_returns <- merge(
  classic_returns,
  alternative_returns
)

colnames(portfolio_returns) <- c(
  "Classic_60_40",
  "Alternative_50_20_30"
)

###############################################################
# BLOQUE 5. FUNCIONES DE MÉTRICAS
###############################################################

trading_days <- 252
daily_rf <- risk_free_annual / trading_days

calculate_recovery_days <- function(return_series){
  
  wealth <- cumprod(1 + return_series)
  peak <- cummax(wealth)
  drawdown <- wealth / peak - 1
  
  mdd_index <- which.min(drawdown)
  
  if(length(mdd_index) == 0) return(NA)
  
  previous_peak <- peak[mdd_index]
  
  recovery_index <- which(
    wealth[(mdd_index+1):length(wealth)] >= previous_peak
  )[1]
  
  if(is.na(recovery_index)){
    return(NA)
  } else {
    return(recovery_index)
  }
}

calculate_metrics <- function(returns){
  
  returns_vector <- as.numeric(returns)
  
  cumulative_return <- prod(1 + returns_vector) - 1
  
  n_years <- length(returns_vector)/trading_days
  
  cagr <- (prod(1 + returns_vector))^(1/n_years) - 1
  
  vol_annual <- sd(returns_vector) * sqrt(trading_days)
  
  sharpe <- (
    mean(returns_vector) - daily_rf
  ) / sd(returns_vector) * sqrt(trading_days)
  
  downside_returns <- returns_vector[returns_vector < daily_rf]
  
  sortino <- (
    mean(returns_vector) - daily_rf
  ) / sd(downside_returns) * sqrt(trading_days)
  
  max_dd <- maxDrawdown(returns)
  
  recovery_days <- calculate_recovery_days(returns_vector)
  
  var95 <- quantile(returns_vector, 0.05)
  
  cvar95 <- mean(
    returns_vector[returns_vector <= var95]
  )
  
  mean_daily <- mean(returns_vector)
  mean_annual <- mean_daily * trading_days
  
  sd_daily <- sd(returns_vector)
  
  skewness_val <- moments::skewness(returns_vector)
  kurtosis_val <- moments::kurtosis(returns_vector)
  
  return(data.frame(
    Cumulative_Return = cumulative_return,
    CAGR = cagr,
    Annual_Volatility = vol_annual,
    Sharpe_Ratio = sharpe,
    Sortino_Ratio = sortino,
    Max_Drawdown = max_dd,
    Recovery_Days = recovery_days,
    VaR_95 = var95,
    CVaR_95 = cvar95,
    Mean_Daily = mean_daily,
    Mean_Annual = mean_annual,
    SD_Daily = sd_daily,
    Skewness = skewness_val,
    Kurtosis = kurtosis_val
  ))
}

classic_metrics <- calculate_metrics(classic_returns)
alternative_metrics <- calculate_metrics(alternative_returns)

###############################################################
# BLOQUE 6. TABLA RESUMEN
###############################################################

summary_table <- bind_rows(
  Classic_60_40 = classic_metrics,
  Alternative_50_20_30 = alternative_metrics,
  .id = "Portfolio"
)

print(summary_table)

###############################################################
# BLOQUE 7. MATRICES DE CORRELACIÓN Y COVARIANZA
###############################################################

asset_returns_df <- as.data.frame(returns_xts)

cor_matrix <- cor(asset_returns_df)

cov_matrix <- cov(asset_returns_df)

print(cor_matrix)
print(cov_matrix)

# Heatmap correlación
cor_melt <- melt(cor_matrix)

ggplot(cor_melt, aes(Var1, Var2, fill = value)) +
  geom_tile() +
  scale_fill_gradient2() +
  theme_minimal() +
  labs(
    title = "Matriz de correlaciones",
    fill = "Corr"
  )

###############################################################
# BLOQUE 8. MONTE CARLO
###############################################################

simulate_portfolio_mc <- function(
    asset_returns,
    weights,
    n_sims,
    years,
    initial_capital,
    annual_contribution,
    shortfall_threshold
){
  
  # 🔴 CLAVE: seleccionar solo activos de la cartera
  asset_returns <- asset_returns[, names(weights)]
  
  # Validación
  if(ncol(asset_returns) != length(weights)){
    stop("Dimensiones incompatibles entre activos y pesos")
  }
  
  mu <- colMeans(asset_returns)
  sigma <- cov(asset_returns)
  
  n_days <- years * trading_days
  
  final_values <- numeric(n_sims)
  all_paths <- matrix(NA, nrow = n_days, ncol = n_sims)
  
  for(i in 1:n_sims){
    
    simulated_returns <- MASS::mvrnorm(
      n = n_days,
      mu = mu,
      Sigma = sigma
    )
    
    # Asegurar nombres
    colnames(simulated_returns) <- names(weights)
    
    # 🔴 Ahora sí encaja
    simulated_portfolio <- simulated_returns %*% weights
    
    wealth <- numeric(n_days)
    wealth[1] <- initial_capital
    
    for(t in 2:n_days){
      
      wealth[t] <- wealth[t-1] * exp(simulated_portfolio[t])
      
      if(t %% trading_days == 0){
        wealth[t] <- wealth[t] + annual_contribution
      }
    }
    
    final_values[i] <- wealth[n_days]
    all_paths[, i] <- wealth
  }
  
  return(list(
    mean_final = mean(final_values),
    median_final = median(final_values),
    p5 = quantile(final_values, 0.05),
    p25 = quantile(final_values, 0.25),
    p75 = quantile(final_values, 0.75),
    p95 = quantile(final_values, 0.95),
    shortfall_prob = mean(final_values < shortfall_threshold),
    final_values = final_values,
    paths = all_paths
  ))
}

mc_classic <- simulate_portfolio_mc(
  asset_returns_df,
  weights_classic,
  n_simulations,
  investment_horizon_years,
  initial_capital,
  annual_contribution,
  shortfall_threshold
)

mc_alternative <- simulate_portfolio_mc(
  asset_returns_df,
  weights_alternative,
  n_simulations,
  investment_horizon_years,
  initial_capital,
  annual_contribution,
  shortfall_threshold
)

print(mc_classic)
print(mc_alternative)

###############################################################
# BLOQUE 9. GRÁFICOS
###############################################################

# Evolución acumulada histórica
cum_returns <- data.frame(
  Date = index(portfolio_returns),
  Classic = cumprod(1 + coredata(classic_returns)),
  Alternative = cumprod(1 + coredata(alternative_returns))
)

cum_returns_long <- pivot_longer(
  cum_returns,
  cols = -Date,
  names_to = "Portfolio",
  values_to = "Value"
)

ggplot(cum_returns_long,
       aes(Date, Value, color = Portfolio)) +
  geom_line(size = 1) +
  theme_minimal() +
  labs(
    title = "Evolución histórica acumulada"
  )

# Drawdowns
chart.Drawdown(portfolio_returns)

# Distribución Monte Carlo
mc_df <- data.frame(
  Classic = mc_classic$final_values,
  Alternative = mc_alternative$final_values
)

mc_long <- pivot_longer(
  mc_df,
  cols = everything(),
  names_to = "Portfolio",
  values_to = "FinalValue"
)

ggplot(mc_long,
       aes(FinalValue, fill = Portfolio)) +
  geom_density(alpha = 0.4) +
  theme_minimal() +
  labs(
    title = "Distribución de capital final"
  )

# Trayectorias simuladas
sample_paths <- data.frame(
  Day = 1:nrow(mc_classic$paths),
  mc_classic$paths[,1:50]
)

sample_long <- pivot_longer(
  sample_paths,
  cols = -Day
)

ggplot(sample_long,
       aes(Day, value, group = name)) +
  geom_line(alpha = 0.3) +
  theme_minimal() +
  labs(
    title = "Trayectorias simuladas - Cartera clásica"
  )

###############################################################
# BLOQUE 10. EXPORTACIÓN DE RESULTADOS
###############################################################

write_csv(
  summary_table,
  "summary_metrics.csv"
)

write_csv(
  data.frame(
    Classic = mc_classic$final_values,
    Alternative = mc_alternative$final_values
  ),
  "monte_carlo_results.csv"
)

ggsave(
  "historical_performance.png",
  width = 10,
  height = 6
)

print("Exportación completada correctamente.")
