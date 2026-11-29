# =============================================================================
# 03. Simulación de Monte Carlo
# =============================================================================
# Simula rendimientos diarios por activo y los agrega con los pesos de cada
# cartera. Ambas carteras comparten semilla (mismos choques aleatorios).

simular_mc <- function(mu, Sigma, pesos, n_sim, n_dias, capital_0, semilla,
                       metodo = c("mvnorm", "bootstrap"),
                       returns_hist = NULL, block = 5) {
  metodo <- match.arg(metodo)
  set.seed(semilla)
  pesos <- pesos[names(mu)]

  if (metodo == "mvnorm") {
    R <- MASS::mvrnorm(n = n_sim * n_dias, mu = mu, Sigma = Sigma)
    # log -> simple, ponderación (rebalanceo diario) y vuelta a log
    rp_log <- log(1 + (exp(R) - 1) %*% as.numeric(pesos))
    rp_mat <- matrix(rp_log, nrow = n_dias, ncol = n_sim)

  } else { # bootstrap por bloques: conserva colas y autocorrelación local
    if (is.null(returns_hist))
      stop("Necesito returns_hist (xts/matrix) para bootstrap.")
    H <- as.matrix(coredata(returns_hist))
    nH <- nrow(H)
    rp_mat <- matrix(NA_real_, n_dias, n_sim)

    for (s in seq_len(n_sim)) {
      camino <- numeric(0)
      while (length(camino) < n_dias) {
        ini <- sample.int(nH - block + 1, 1)
        bloque <- H[ini:(ini + block - 1), , drop = FALSE]
        bloque_p <- log(1 + (exp(bloque) - 1) %*% as.numeric(pesos))
        camino <- c(camino, as.numeric(bloque_p))
      }
      rp_mat[, s] <- camino[1:n_dias]
    }
  }

  trayectorias <- apply(rp_mat, 2, function(x) capital_0 * cumprod(exp(x)))
  finales <- trayectorias[n_dias, ]

  list(
    trayectorias  = trayectorias,
    finales       = finales,
    media_final   = mean(finales),
    mediana_final = median(finales),
    p05 = quantile(finales, 0.05),
    p25 = quantile(finales, 0.25),
    p50 = quantile(finales, 0.50),
    p75 = quantile(finales, 0.75),
    p95 = quantile(finales, 0.95)
  )
}

# Lanza la simulación para una cartera con los parámetros globales
simular_cartera <- function(pesos, metodo) {
  simular_mc(
    mu = mu_diaria, Sigma = cov_diaria, pesos = pesos,
    n_sim = PARAMS$mc_n_simulaciones, n_dias = n_dias_mc,
    capital_0 = PARAMS$mc_capital_inicial, semilla = PARAMS$mc_semilla,
    metodo = metodo, returns_hist = returns_xts,
    block = PARAMS$mc_bootstrap_block
  )
}

# --- Ejecución ----------------------------------------------------------------
n_dias_mc <- PARAMS$mc_horizonte_anyos * PARAMS$dias_habiles_anyo

mc_clasica <- simular_cartera(PARAMS$pesos_clasica, PARAMS$mc_metodo)
mc_alterna <- simular_cartera(PARAMS$pesos_alternativa, PARAMS$mc_metodo)

prob_shortfall <- function(finales, umbral) mean(finales < umbral)

resumen_mc <- data.frame(
  Cartera = c("Clasica 60/40", "Alternativa 50/20/30"),
  Media   = c(mc_clasica$media_final, mc_alterna$media_final),
  Mediana = c(mc_clasica$mediana_final, mc_alterna$mediana_final),
  P05     = c(mc_clasica$p05, mc_alterna$p05),
  P25     = c(mc_clasica$p25, mc_alterna$p25),
  P75     = c(mc_clasica$p75, mc_alterna$p75),
  P95     = c(mc_clasica$p95, mc_alterna$p95),
  Prob_Shortfall = c(
    prob_shortfall(mc_clasica$finales, PARAMS$mc_umbral_shortfall),
    prob_shortfall(mc_alterna$finales, PARAMS$mc_umbral_shortfall)
  )
)
print(round_df(resumen_mc, 2))

guardar_tabla(round_df(resumen_mc, 4), "montecarlo_resumen.csv")
guardar_tabla(
  data.frame(
    sim               = seq_len(PARAMS$mc_n_simulaciones),
    final_clasica     = mc_clasica$finales,
    final_alternativa = mc_alterna$finales
  ),
  "montecarlo_capitales_finales.csv"
)
