# =============================================================================
# 04. Análisis de robustez
# =============================================================================

# --- 4.1 Shortfall a varios umbrales ------------------------------------------
umbrales_shortfall <- c(
  "Capital inicial (1x)" = PARAMS$mc_capital_inicial,
  "1.5x capital"         = PARAMS$mc_capital_inicial * 1.5,
  "2x capital"           = PARAMS$mc_capital_inicial * 2,
  "3x capital"           = PARAMS$mc_capital_inicial * 3,
  "5x capital"           = PARAMS$mc_capital_inicial * 5
)
prob_shortfall_multi <- function(finales, umbrales) {
  sapply(umbrales, function(u) mean(finales < u))
}
tabla_shortfall <- data.frame(
  Umbral_descripcion   = names(umbrales_shortfall),
  Umbral_eur           = unname(umbrales_shortfall),
  Clasica_60_40        = prob_shortfall_multi(mc_clasica$finales, umbrales_shortfall),
  Alternativa_50_20_30 = prob_shortfall_multi(mc_alterna$finales, umbrales_shortfall),
  row.names = NULL
)
print(tabla_shortfall)
guardar_tabla(tabla_shortfall, "shortfall_multiumbral.csv")

# --- 4.2 Comparación pareada --------------------------------------------------
# Válida porque ambas simulaciones comparten semilla.
stopifnot(length(mc_clasica$finales) == length(mc_alterna$finales))
dif_finales <- mc_alterna$finales - mc_clasica$finales

comparativa_pareada <- data.frame(
  Estadistico = c(
    "Prob. alternativa supera a clasica",
    "Prob. alternativa la dobla en exceso",
    "Diferencia mediana (alt - cla) [€]",
    "Diferencia media (alt - cla) [€]",
    "Percentil 5 de la diferencia [€]",
    "Percentil 95 de la diferencia [€]"
  ),
  Valor = c(
    mean(mc_alterna$finales > mc_clasica$finales),
    mean(mc_alterna$finales > 2 * mc_clasica$finales),
    median(dif_finales),
    mean(dif_finales),
    quantile(dif_finales, 0.05),
    quantile(dif_finales, 0.95)
  )
)
print(comparativa_pareada)
guardar_tabla(comparativa_pareada, "comparativa_pareada.csv")

# --- 4.3 Normal multivariante frente a bootstrap por bloques ------------------
message("Monte Carlo con bootstrap por bloques (tarda más que el gaussiano)...")
mc_clasica_boot <- simular_cartera(PARAMS$pesos_clasica, "bootstrap")
mc_alterna_boot <- simular_cartera(PARAMS$pesos_alternativa, "bootstrap")

resumir_mc_obj <- function(mc_obj, etiqueta, metodo, umbral_short) {
  data.frame(
    Cartera = etiqueta,
    Metodo  = metodo,
    Media   = mean(mc_obj$finales),
    Mediana = median(mc_obj$finales),
    P05     = quantile(mc_obj$finales, 0.05),
    P25     = quantile(mc_obj$finales, 0.25),
    P75     = quantile(mc_obj$finales, 0.75),
    P95     = quantile(mc_obj$finales, 0.95),
    Prob_Shortfall_1x = mean(mc_obj$finales < umbral_short),
    Prob_Shortfall_2x = mean(mc_obj$finales < 2 * umbral_short),
    row.names = NULL
  )
}
comparativa_metodos <- rbind(
  resumir_mc_obj(mc_clasica,      "Clasica 60/40",        "Normal mvn", PARAMS$mc_capital_inicial),
  resumir_mc_obj(mc_clasica_boot, "Clasica 60/40",        "Bootstrap",  PARAMS$mc_capital_inicial),
  resumir_mc_obj(mc_alterna,      "Alternativa 50/20/30", "Normal mvn", PARAMS$mc_capital_inicial),
  resumir_mc_obj(mc_alterna_boot, "Alternativa 50/20/30", "Bootstrap",  PARAMS$mc_capital_inicial)
)
print(round_df(comparativa_metodos, 3))
guardar_tabla(round_df(comparativa_metodos, 4), "comparativa_mc_metodos.csv")

# --- 4.4 Subperiodos ----------------------------------------------------------
ventanas <- list(
  "Periodo completo" = c(PARAMS$fecha_inicio,   PARAMS$fecha_fin),
  "2006-2014"        = c(as.Date("2006-03-01"), as.Date("2014-12-31")),
  "2010-2020"        = c(as.Date("2010-01-01"), as.Date("2020-12-31")),
  "2014-2026"        = c(as.Date("2014-01-01"), PARAMS$fecha_fin)
)
calcular_metricas_subperiodo <- function(ret_xts, rf_xts, fechas, dpa, conf) {
  ret_sub <- ret_xts[paste0(fechas[1], "/", fechas[2])]
  rf_sub  <- rf_xts[paste0(fechas[1], "/", fechas[2])]
  do.call(rbind, lapply(colnames(ret_sub), function(c_nom) {
    cbind(Cartera = c_nom,
          resumen_metricas(coredata(ret_sub[, c_nom]), coredata(rf_sub), dpa, conf))
  }))
}
tabla_subperiodos <- do.call(rbind, lapply(names(ventanas), function(v) {
  m <- calcular_metricas_subperiodo(ret_carteras, rf_diaria, ventanas[[v]],
                                    PARAMS$dias_habiles_anyo, PARAMS$conf_var)
  cbind(Subperiodo = v, m)
}))
tabla_sub_resumen <- tabla_subperiodos %>%
  select(Subperiodo, Cartera, CAGR, volatilidad_anualizada,
         sharpe, sortino, max_drawdown)
print(round_df(tabla_sub_resumen, 4))
guardar_tabla(round_df(tabla_subperiodos, 6), "subperiodos_completo.csv")
guardar_tabla(round_df(tabla_sub_resumen, 4), "subperiodos_resumen.csv")

# --- 4.5 Correlaciones entre activos por subperiodo ---------------------------
ventanas_cor <- list(
  "2006-2014" = c(as.Date("2006-03-01"), as.Date("2014-12-31")),
  "2010-2020" = c(as.Date("2010-01-01"), as.Date("2020-12-31")),
  "2014-2026" = c(as.Date("2014-01-01"), as.Date("2026-03-31"))
)
for (v in names(ventanas_cor)) {
  cat("\n--- ", v, " ---\n")
  ret_sub <- returns_xts[paste0(ventanas_cor[[v]][1], "/", ventanas_cor[[v]][2])]
  print(round(cor(ret_sub), 3))
}

# --- 4.6 Fechas de los principales drawdowns ----------------------------------
analizar_drawdown <- function(ret_serie, etiqueta) {
  eq <- cumprod(exp(ret_serie))
  pico_acum <- cummax(eq)
  dd <- (eq - pico_acum) / pico_acum
  i_valle <- which.min(dd)
  i_pico  <- which.max(eq[1:i_valle])
  posteriores <- as.numeric(eq[i_valle:length(eq)])
  rec <- which(posteriores >= as.numeric(pico_acum[i_valle]))
  i_rec <- if (length(rec) > 0) i_valle + rec[1] - 1 else NA
  fechas <- zoo::index(ret_serie)
  cat("\n---", etiqueta, "---\n")
  cat("Pico previo:    ", as.character(fechas[i_pico]),
      " (equity =", round(as.numeric(eq[i_pico]), 3), ")\n")
  cat("Valle (MaxDD):  ", as.character(fechas[i_valle]),
      " (equity =", round(as.numeric(eq[i_valle]), 3),
      ", DD =", round(as.numeric(dd[i_valle]) * 100, 2), "%)\n")
  if (!is.na(i_rec)) {
    cat("Recuperación:   ", as.character(fechas[i_rec]),
        " (", i_rec - i_valle, "días tras valle)\n")
  } else {
    cat("Recuperación:   no recuperado dentro de la muestra\n")
  }
  cat("Duración pico->valle:", i_valle - i_pico, "días bursátiles\n")
}
analizar_drawdown(ret_carteras$Clasica_60_40, "CARTERA CLÁSICA 60/40")
analizar_drawdown(ret_carteras$Alternativa_50_20_30, "CARTERA ALTERNATIVA")
analizar_drawdown(ret_carteras$Clasica_60_40["2020-01-01/2020-12-31"], "60/40 - 2020")
analizar_drawdown(ret_carteras$Clasica_60_40["2022-01-01/2023-12-31"], "60/40 - 2022-23")
analizar_drawdown(ret_carteras$Alternativa_50_20_30["2020-01-01/2020-12-31"], "Alt - 2020")
analizar_drawdown(ret_carteras$Alternativa_50_20_30["2022-01-01/2023-12-31"], "Alt - 2022-23")
