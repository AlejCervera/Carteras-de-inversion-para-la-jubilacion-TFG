# =============================================================================
# 05. Gráficos
# =============================================================================

PAL <- c("Clasica 60/40"        = "#1f4e79",
         "Alternativa 50/20/30" = "#c0504d")

PAL_METODOS <- c("Normal mvn" = "#4f81bd", "Bootstrap" = "#c0504d")

ETIQUETAS <- c("Clasica_60_40"        = "Clasica 60/40",
               "Alternativa_50_20_30" = "Alternativa 50/20/30")

theme_tfg <- function() {
  theme_minimal(base_size = 11) +
    theme(
      plot.title    = element_text(face = "bold", size = 13),
      plot.subtitle = element_text(color = "grey30", size = 10),
      plot.caption  = element_text(color = "grey50", size = 8, hjust = 0),
      legend.position  = "bottom",
      legend.title     = element_blank(),
      panel.grid.minor = element_blank()
    )
}

guardar_fig <- function(plot, nombre, w = 8, h = 5, dpi = 300) {
  ruta <- file.path(PARAMS$carpeta_figuras, paste0(nombre, ".png"))
  ggsave(ruta, plot, width = w, height = h, dpi = dpi, bg = "white")
  message("Guardado: ", ruta)
}

etiqueta_euros <- scales::label_number(big.mark = ".", decimal.mark = ",",
                                       suffix = " €")

# Pasa una matriz (fecha x cartera) a formato largo
a_formato_largo <- function(x, nombre_valor) {
  data.frame(
    Date                 = zoo::index(ret_carteras),
    Clasica_60_40        = as.numeric(x$Clasica_60_40),
    Alternativa_50_20_30 = as.numeric(x$Alternativa_50_20_30)
  ) %>%
    pivot_longer(-Date, names_to = "Cartera", values_to = nombre_valor) %>%
    mutate(Cartera = dplyr::recode(Cartera, !!!ETIQUETAS))
}

df_eq_carteras <- a_formato_largo(
  list(Clasica_60_40        = curva_equity(ret_carteras$Clasica_60_40),
       Alternativa_50_20_30 = curva_equity(ret_carteras$Alternativa_50_20_30)),
  "Equity")
df_dd_carteras <- a_formato_largo(
  list(Clasica_60_40        = serie_drawdown(ret_carteras$Clasica_60_40),
       Alternativa_50_20_30 = serie_drawdown(ret_carteras$Alternativa_50_20_30)),
  "Drawdown")
df_ret_long <- a_formato_largo(ret_carteras, "ret")

# --- 01 Evolución acumulada histórica -----------------------------------------
g_eq <- ggplot(df_eq_carteras, aes(Date, Equity, color = Cartera)) +
  geom_line(linewidth = 0.7) +
  scale_color_manual(values = PAL) +
  scale_y_continuous(labels = scales::label_number(accuracy = 0.1)) +
  labs(title = "Evolución acumulada histórica",
       subtitle = paste0("Capital base = 1, ",
                         format(min(df_eq_carteras$Date), "%b %Y"), " a ",
                         format(max(df_eq_carteras$Date), "%b %Y")),
       x = NULL, y = "Índice de capital",
       caption = "Fuente: LSEG Workspace (Refinitiv). Series TR en EUR.") +
  theme_tfg()
guardar_fig(g_eq, "01_evolucion_acumulada")

# --- 02 Drawdowns -------------------------------------------------------------
g_dd <- ggplot(df_dd_carteras, aes(Date, Drawdown, fill = Cartera)) +
  geom_area(alpha = 0.35, position = "identity") +
  geom_line(aes(color = Cartera), linewidth = 0.5) +
  scale_color_manual(values = PAL) + scale_fill_manual(values = PAL) +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  labs(title = "Drawdowns históricos",
       subtitle = "Caída relativa desde el máximo previo",
       x = NULL, y = "Drawdown") +
  theme_tfg()
guardar_fig(g_dd, "02_drawdowns")

# --- 03 Distribución de rendimientos diarios ----------------------------------
limites_ret <- quantile(df_ret_long$ret, c(0.001, 0.999))

g_hist <- ggplot(df_ret_long, aes(ret, fill = Cartera)) +
  geom_histogram(aes(y = after_stat(density)), bins = 80, alpha = 0.45,
                 position = "identity", color = NA) +
  geom_density(aes(color = Cartera), linewidth = 0.7, fill = NA) +
  scale_x_continuous(labels = scales::percent_format(accuracy = 0.1),
                     limits = limites_ret) +
  scale_fill_manual(values = PAL) + scale_color_manual(values = PAL) +
  labs(title = "Distribución de rendimientos diarios",
       subtitle = "Histograma con densidad superpuesta",
       x = "Rendimiento logarítmico diario", y = "Densidad") +
  theme_tfg()
guardar_fig(g_hist, "03_distribucion_rendimientos")

# --- 04 Densidad comparativa con VaR ------------------------------------------
df_var <- df_ret_long %>%
  group_by(Cartera) %>%
  summarise(VaR = quantile(ret, 1 - PARAMS$conf_var), .groups = "drop")

g_dens <- ggplot(df_ret_long, aes(ret, color = Cartera)) +
  geom_density(linewidth = 0.8, fill = NA) +
  geom_vline(data = df_var, aes(xintercept = VaR, color = Cartera),
             linetype = "dashed") +
  scale_color_manual(values = PAL) +
  scale_x_continuous(labels = scales::percent_format(accuracy = 0.1),
                     limits = limites_ret) +
  labs(title = "Densidades comparadas y VaR 95%",
       subtitle = "Las líneas discontinuas marcan el VaR histórico al 95%",
       x = "Rendimiento logarítmico diario", y = "Densidad") +
  theme_tfg()
guardar_fig(g_dens, "04_densidad_VaR")

# --- 05 Mapa de calor de correlaciones ----------------------------------------
df_cor <- reshape2::melt(mat_cor, varnames = c("X", "Y"), value.name = "rho")

g_cor <- ggplot(df_cor, aes(X, Y, fill = rho)) +
  geom_tile(color = "white") +
  geom_text(aes(label = sprintf("%.2f", rho)), size = 3.2, color = "black") +
  scale_fill_gradient2(low = "#1f4e79", mid = "white", high = "#c0504d",
                       midpoint = 0, limits = c(-1, 1)) +
  labs(title = "Matriz de correlaciones de rendimientos diarios",
       subtitle = "Periodo histórico completo", x = NULL, y = NULL) +
  theme_tfg() +
  theme(axis.text.x = element_text(angle = 45, hjust = 1),
        legend.position = "right")
guardar_fig(g_cor, "05_correlaciones", w = 7, h = 6)

# --- 06 Trayectorias Monte Carlo y bandas de percentiles ----------------------
df_mc_to_long <- function(mc_obj, etiqueta, n_traj_plot, semilla = 1) {
  set.seed(semilla)
  cols_sel <- sample.int(ncol(mc_obj$trayectorias), n_traj_plot)
  m <- as.data.frame(mc_obj$trayectorias[, cols_sel])
  m$dia <- seq_len(nrow(m))
  long <- pivot_longer(m, -dia, names_to = "sim", values_to = "capital")
  long$Cartera <- etiqueta
  long
}
df_traj <- bind_rows(
  df_mc_to_long(mc_clasica, "Clasica 60/40",        PARAMS$mc_n_trayectorias_plot),
  df_mc_to_long(mc_alterna, "Alternativa 50/20/30", PARAMS$mc_n_trayectorias_plot)
)
# Bandas calculadas con todas las simulaciones
construir_bandas <- function(mc_obj, etiqueta) {
  m <- mc_obj$trayectorias
  data.frame(
    dia = seq_len(nrow(m)),
    p05 = apply(m, 1, quantile, 0.05),
    p25 = apply(m, 1, quantile, 0.25),
    p50 = apply(m, 1, quantile, 0.50),
    p75 = apply(m, 1, quantile, 0.75),
    p95 = apply(m, 1, quantile, 0.95),
    Cartera = etiqueta
  )
}
df_bandas <- bind_rows(
  construir_bandas(mc_clasica, "Clasica 60/40"),
  construir_bandas(mc_alterna, "Alternativa 50/20/30")
)
g_mc <- ggplot() +
  geom_line(data = df_traj,
            aes(dia, capital, group = interaction(sim, Cartera), color = Cartera),
            alpha = 0.05, linewidth = 0.3) +
  geom_ribbon(data = df_bandas,
              aes(dia, ymin = p05, ymax = p95, fill = Cartera), alpha = 0.15) +
  geom_ribbon(data = df_bandas,
              aes(dia, ymin = p25, ymax = p75, fill = Cartera), alpha = 0.25) +
  geom_line(data = df_bandas, aes(dia, p50, color = Cartera), linewidth = 0.8) +
  facet_wrap(~ Cartera, ncol = 1) +
  scale_color_manual(values = PAL) + scale_fill_manual(values = PAL) +
  scale_y_continuous(labels = scales::label_number(big.mark = ".", decimal.mark = ",")) +
  scale_x_continuous(breaks = seq(0, n_dias_mc, by = PARAMS$dias_habiles_anyo),
                     labels = function(x) round(x / PARAMS$dias_habiles_anyo)) +
  labs(title = "Simulación Monte Carlo: trayectorias y bandas de percentiles",
       subtitle = paste0(
         scales::comma(PARAMS$mc_n_simulaciones), " simulaciones · horizonte ",
         PARAMS$mc_horizonte_anyos, " años · capital inicial = ",
         format(PARAMS$mc_capital_inicial, big.mark = "."), " €"),
       x = "Años", y = "Capital simulado (€)",
       caption = paste0(
         "Bandas: percentiles 5–95 (claro) y 25–75 (oscuro). Línea = mediana. ",
         "Método: ", PARAMS$mc_metodo, ".")) +
  theme_tfg() +
  theme(legend.position = "none")
guardar_fig(g_mc, "06_montecarlo_trayectorias", w = 9, h = 7)

# --- 07 Distribución del capital final ----------------------------------------
df_finales <- bind_rows(
  data.frame(Cartera = "Clasica 60/40",        final = mc_clasica$finales),
  data.frame(Cartera = "Alternativa 50/20/30", final = mc_alterna$finales)
)
g_final <- ggplot(df_finales, aes(final, fill = Cartera, color = Cartera)) +
  geom_density(alpha = 0.30, linewidth = 0.7) +
  geom_vline(xintercept = PARAMS$mc_umbral_shortfall,
             linetype = "dashed", color = "grey30") +
  annotate("text", x = PARAMS$mc_umbral_shortfall, y = 0,
           label = paste0(" Umbral shortfall = ",
                          format(PARAMS$mc_umbral_shortfall, big.mark = "."), " €"),
           hjust = 0, vjust = -0.5, size = 3.2, color = "grey30") +
  scale_x_continuous(labels = etiqueta_euros, transform = "log10") +
  scale_fill_manual(values = PAL) + scale_color_manual(values = PAL) +
  labs(title = "Distribución del capital final simulado",
       subtitle = paste0("Horizonte = ", PARAMS$mc_horizonte_anyos,
                         " años · escala logarítmica"),
       x = "Capital final (€)", y = "Densidad") +
  theme_tfg()
guardar_fig(g_final, "07_distribucion_final")

# --- 08 Diagrama de caja del capital final ------------------------------------
g_box <- ggplot(df_finales, aes(Cartera, final, fill = Cartera)) +
  geom_boxplot(alpha = 0.6, outlier.alpha = 0.15, outlier.size = 0.8) +
  geom_hline(yintercept = PARAMS$mc_umbral_shortfall,
             linetype = "dashed", color = "grey30") +
  scale_fill_manual(values = PAL) +
  scale_y_continuous(labels = etiqueta_euros, transform = "log10") +
  labs(title = "Comparativa de capitales finales simulados",
       subtitle = "Caja = IQR · bigotes = 1.5·IQR · puntos = outliers (escala log)",
       x = NULL, y = "Capital final (€)") +
  theme_tfg() +
  theme(legend.position = "none")
guardar_fig(g_box, "08_boxplot_finales", w = 7, h = 5)

# --- 09 Panel de métricas -----------------------------------------------------
df_panel <- tabla_resumen %>%
  select(Cartera, CAGR, volatilidad_anualizada, sharpe, sortino,
         max_drawdown, VaR_95_diario) %>%
  pivot_longer(-Cartera, names_to = "Metrica", values_to = "Valor") %>%
  mutate(Metrica = dplyr::recode(Metrica,
                                 CAGR                   = "CAGR",
                                 volatilidad_anualizada = "Volatilidad anual",
                                 sharpe                 = "Sharpe",
                                 sortino                = "Sortino",
                                 max_drawdown           = "Máx. Drawdown",
                                 VaR_95_diario          = "VaR 95% diario"))
g_panel <- ggplot(df_panel, aes(Cartera, Valor, fill = Cartera)) +
  geom_col(width = 0.6) +
  facet_wrap(~ Metrica, scales = "free_y", ncol = 3) +
  scale_fill_manual(values = PAL) +
  labs(title = "Comparativa de métricas clave",
       subtitle = "Análisis histórico, periodo completo", x = NULL, y = NULL) +
  theme_tfg() +
  theme(legend.position = "none",
        axis.text.x = element_text(angle = 15, hjust = 1))
guardar_fig(g_panel, "09_panel_metricas", w = 9, h = 6)

# --- 10 Gaussiana frente a bootstrap ------------------------------------------
df_finales_comp <- bind_rows(
  data.frame(Cartera = "Clasica 60/40",        Metodo = "Normal mvn", final = mc_clasica$finales),
  data.frame(Cartera = "Clasica 60/40",        Metodo = "Bootstrap",  final = mc_clasica_boot$finales),
  data.frame(Cartera = "Alternativa 50/20/30", Metodo = "Normal mvn", final = mc_alterna$finales),
  data.frame(Cartera = "Alternativa 50/20/30", Metodo = "Bootstrap",  final = mc_alterna_boot$finales)
)
g_metodos <- ggplot(df_finales_comp, aes(final, fill = Metodo, color = Metodo)) +
  geom_density(alpha = 0.30, linewidth = 0.6) +
  geom_vline(xintercept = PARAMS$mc_capital_inicial,
             linetype = "dashed", color = "grey30") +
  facet_wrap(~ Cartera, ncol = 1, scales = "free_y") +
  scale_x_continuous(labels = etiqueta_euros, transform = "log10") +
  scale_fill_manual(values = PAL_METODOS) +
  scale_color_manual(values = PAL_METODOS) +
  labs(title = "Comparación de métodos de simulación: gaussiana vs bootstrap",
       subtitle = "El bootstrap por bloques preserva colas y autocorrelación de los datos reales",
       x = "Capital final (€)", y = "Densidad",
       caption = "Línea discontinua = capital inicial (umbral de shortfall 1x).") +
  theme_tfg()
guardar_fig(g_metodos, "10_comparativa_metodos_mc", w = 9, h = 7)

# --- 11 Sharpe por subperiodo -------------------------------------------------
df_sub_plot <- tabla_sub_resumen %>%
  mutate(Cartera = dplyr::recode(Cartera, !!!ETIQUETAS),
         Subperiodo = factor(Subperiodo, levels = names(ventanas)))

g_sub <- ggplot(df_sub_plot, aes(Subperiodo, sharpe, fill = Cartera)) +
  geom_col(position = position_dodge(width = 0.7), width = 0.6) +
  geom_text(aes(label = sprintf("%.2f", sharpe)),
            position = position_dodge(width = 0.7), vjust = -0.4, size = 3.2) +
  scale_fill_manual(values = PAL) +
  labs(title = "Ratio de Sharpe por subperiodo",
       subtitle = "Test de estabilidad: ¿se mantiene la diferencia entre carteras?",
       x = NULL, y = "Sharpe ratio (anualizado)") +
  theme_tfg() +
  expand_limits(y = max(df_sub_plot$sharpe, na.rm = TRUE) * 1.15)
guardar_fig(g_sub, "11_sharpe_subperiodos", w = 9, h = 5.5)

# --- 12 Máximo drawdown por subperiodo ----------------------------------------
g_sub_dd <- ggplot(df_sub_plot, aes(Subperiodo, max_drawdown, fill = Cartera)) +
  geom_col(position = position_dodge(width = 0.7), width = 0.6) +
  geom_text(aes(label = scales::percent(max_drawdown, accuracy = 0.1)),
            position = position_dodge(width = 0.7), vjust = 1.2, size = 3.2) +
  scale_fill_manual(values = PAL) +
  scale_y_continuous(labels = scales::percent_format(accuracy = 1)) +
  labs(title = "Máximo drawdown por subperiodo",
       subtitle = "Estabilidad de la peor caída acumulada en cada ventana",
       x = NULL, y = "Máximo drawdown") +
  theme_tfg()
guardar_fig(g_sub_dd, "12_drawdown_subperiodos", w = 9, h = 5.5)
