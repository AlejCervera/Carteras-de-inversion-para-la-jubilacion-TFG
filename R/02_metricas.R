# =============================================================================
# 02. Métricas y ratios (análisis histórico)
# Todas las funciones trabajan sobre rendimientos LOGARÍTMICOS diarios.
# =============================================================================

# --- Tasa libre de riesgo diaria alineada a las fechas de los rendimientos ----
construir_rf_diaria <- function(fechas, params) {
  if (params$usar_euribor && file.exists(params$csv_euribor)) {
    eu <- leer_tabla(params$csv_euribor) %>%
      dplyr::mutate(Date = as.Date(Date)) %>%
      dplyr::filter(!is.na(Date)) %>%
      dplyr::arrange(Date) %>%
      dplyr::distinct(Date, .keep_all = TRUE)

    # Serie en % -> tasa anual decimal -> diaria: (1 + rf)^(1/252) - 1
    rf_xts <- xts::xts(eu$Euribor3M / 100, order.by = eu$Date)
    rf_xts <- zoo::na.locf(merge(rf_xts, xts::xts(, fechas)))[fechas]
    rf_xts[is.na(rf_xts)] <- params$rf_fija_anual # relleno al inicio
    rf_diaria <- (1 + rf_xts)^(1 / params$dias_habiles_anyo) - 1
  } else {
    if (params$usar_euribor)
      message("Serie de Euríbor no encontrada: uso tasa fija = ",
              scales::percent(params$rf_fija_anual))
    rf_diaria <- xts::xts(
      rep((1 + params$rf_fija_anual)^(1 / params$dias_habiles_anyo) - 1,
          length(fechas)),
      order.by = fechas
    )
  }
  colnames(rf_diaria) <- "rf"
  rf_diaria
}

# --- Métricas básicas ---------------------------------------------------------
media_diaria <- function(r) mean(r, na.rm = TRUE)
sd_diaria    <- function(r) sd(r, na.rm = TRUE)

media_anualizada <- function(r, dpa = 252) media_diaria(r) * dpa

# Asume rendimientos i.i.d.
volatilidad_anualizada <- function(r, dpa = 252) sd_diaria(r) * sqrt(dpa)

rent_acumulada <- function(r) prod(exp(r), na.rm = TRUE) - 1

cagr <- function(r, dpa = 252) {
  anyos <- sum(!is.na(r)) / dpa
  (1 + rent_acumulada(r))^(1 / anyos) - 1
}

sharpe_ratio <- function(r, rf, dpa = 252) {
  r_excess <- r - rf
  mean(r_excess, na.rm = TRUE) / sd(r_excess, na.rm = TRUE) * sqrt(dpa)
}

# Desviación a la baja respecto a la rf, dividiendo por el total de observaciones
sortino_ratio <- function(r, rf, dpa = 252) {
  r_excess <- r - rf
  ds_dev <- sqrt(mean(pmin(r_excess, 0)^2, na.rm = TRUE))
  mean(r_excess, na.rm = TRUE) / ds_dev * sqrt(dpa)
}

# Índice de capital con base 1
curva_equity <- function(r) cumprod(exp(r))

serie_drawdown <- function(r) {
  eq <- curva_equity(r)
  pico <- cummax(eq)
  (eq - pico) / pico
}

max_drawdown <- function(r) min(serie_drawdown(r), na.rm = TRUE)

# Días hábiles desde el valle hasta recuperar el máximo previo (NA si no ocurre)
tiempo_recuperacion_mdd <- function(r) {
  eq <- curva_equity(r)
  pico <- cummax(eq)
  dd <- (eq - pico) / pico
  i_min <- which.min(dd)
  pico_a_recuperar <- as.numeric(pico[i_min])
  posteriores <- as.numeric(eq[i_min:length(eq)])
  recuperacion_rel <- which(posteriores >= pico_a_recuperar)
  if (length(recuperacion_rel) == 0) return(NA_integer_)
  as.integer(recuperacion_rel[1] - 1)
}

# VaR y CVaR históricos, expresados como pérdida positiva
var_historico <- function(r, conf = 0.95) {
  -as.numeric(quantile(r, probs = 1 - conf, na.rm = TRUE))
}

cvar_historico <- function(r, conf = 0.95) {
  q <- as.numeric(quantile(r, probs = 1 - conf, na.rm = TRUE))
  -mean(r[r <= q], na.rm = TRUE)
}

asimetria <- function(r) moments::skewness(as.numeric(r), na.rm = TRUE)
curtosis  <- function(r) moments::kurtosis(as.numeric(r), na.rm = TRUE) # Pearson

resumen_metricas <- function(r, rf, dpa = 252, conf = 0.95) {
  r <- as.numeric(r)
  rf <- as.numeric(rf)
  data.frame(
    media_diaria           = media_diaria(r),
    media_anualizada       = media_anualizada(r, dpa),
    sd_diaria              = sd_diaria(r),
    volatilidad_anualizada = volatilidad_anualizada(r, dpa),
    rent_acumulada         = rent_acumulada(r),
    CAGR                   = cagr(r, dpa),
    sharpe                 = sharpe_ratio(r, rf, dpa),
    sortino                = sortino_ratio(r, rf, dpa),
    max_drawdown           = max_drawdown(r),
    dias_recup_mdd         = tiempo_recuperacion_mdd(r),
    VaR_95_diario          = var_historico(r, conf),
    CVaR_95_diario         = cvar_historico(r, conf),
    asimetria              = asimetria(r),
    curtosis               = curtosis(r)
  )
}

# --- Ejecución ----------------------------------------------------------------
rf_diaria <- construir_rf_diaria(zoo::index(returns_xts), PARAMS)

tabla_resumen <- rbind(
  cbind(Cartera = "Clasica 60/40",
        resumen_metricas(coredata(ret_carteras$Clasica_60_40), coredata(rf_diaria),
                         PARAMS$dias_habiles_anyo, PARAMS$conf_var)),
  cbind(Cartera = "Alternativa 50/20/30",
        resumen_metricas(coredata(ret_carteras$Alternativa_50_20_30), coredata(rf_diaria),
                         PARAMS$dias_habiles_anyo, PARAMS$conf_var))
)
print(round_df(tabla_resumen))

# Métricas por activo individual
metricas_activos <- do.call(rbind, lapply(colnames(returns_xts), function(a) {
  cbind(Activo = a,
        resumen_metricas(coredata(returns_xts[, a]), coredata(rf_diaria),
                         PARAMS$dias_habiles_anyo, PARAMS$conf_var))
}))

# Correlaciones, covarianzas y parámetros diarios para Monte Carlo
mat_cor    <- cor(returns_xts)
mat_cov    <- cov(returns_xts) * PARAMS$dias_habiles_anyo # anualizada
mu_diaria  <- colMeans(returns_xts)
cov_diaria <- cov(returns_xts)

guardar_tabla(round_df(tabla_resumen, 6), "metricas_carteras.csv")
guardar_tabla(round_df(metricas_activos, 6), "metricas_activos.csv")
guardar_tabla(
  as.data.frame(round(mat_cor, 4)) %>% tibble::rownames_to_column("Activo"),
  "correlaciones.csv"
)
guardar_tabla(
  as.data.frame(round(mat_cov, 6)) %>% tibble::rownames_to_column("Activo"),
  "covarianzas_anualizadas.csv"
)
guardar_tabla(
  data.frame(Date = zoo::index(ret_carteras), zoo::coredata(ret_carteras)),
  "rendimientos_carteras.csv"
)
