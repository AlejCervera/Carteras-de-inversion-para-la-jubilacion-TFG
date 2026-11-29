# =============================================================================
# 00. Paquetes, parámetros y utilidades comunes
# =============================================================================

paquetes_requeridos <- c(
  "readr", "readxl", "dplyr", "tidyr", "purrr", "lubridate", "tibble", # datos
  "xts", "zoo",                  # series temporales
  "ggplot2", "scales",           # gráficos
  "MASS",                        # mvrnorm (multivariante normal)
  "moments",                     # asimetría y curtosis
  "reshape2"                     # melt para la matriz de correlación
)

faltan_paquetes <- paquetes_requeridos[
  !vapply(paquetes_requeridos, requireNamespace, logical(1), quietly = TRUE)
]
if (length(faltan_paquetes) > 0) {
  stop("Faltan paquetes. Instálalos con:\n  install.packages(c(",
       paste0('"', faltan_paquetes, '"', collapse = ", "), "))")
}

# MASS no se adjunta (se usa como MASS::mvrnorm) para no enmascarar dplyr::select
suppressPackageStartupMessages(
  invisible(lapply(setdiff(paquetes_requeridos, "MASS"),
                   library, character.only = TRUE))
)

PARAMS <- list(

  # --- Rutas (relativas a la raíz del proyecto) ------------------------------
  carpeta_raw      = "data/raw",
  csv_precios      = "data/processed/DATA_TFG.csv",
  csv_euribor      = "data/raw/EURIBOR_DATA_TFG.xlsx", # columnas: Date, Euribor3M (%)
  carpeta_tablas   = "output/tables",
  carpeta_figuras  = "output/figures",

  usar_euribor     = TRUE,   # FALSE => usar rf_fija_anual
  rf_fija_anual    = 0.02,   # respaldo si no hay serie de Euríbor

  # --- Periodo de análisis ---------------------------------------------------
  fecha_inicio     = as.Date("2006-03-01"),
  fecha_fin        = as.Date("2026-03-01"),

  # --- Columnas del CSV de precios -------------------------------------------
  cols_precios = c(
    Date        = "Date",
    SP500       = "SP500",        # S&P 500 TR
    Bonds       = "Bonds",        # US Treasury 20 años TR
    MSCI        = "MSCI",         # MSCI World
    REITs       = "REITs",        # FTSE Nareit TR
    Commodities = "Commodities"   # Bloomberg Commodity TR
  ),

  # --- Pesos de las carteras -------------------------------------------------
  pesos_clasica = c(
    SP500 = 0.60, Bonds = 0.40, MSCI = 0.00, REITs = 0.00, Commodities = 0.00
  ),
  pesos_alternativa = c(
    SP500 = 0.00, Bonds = 0.00, MSCI = 0.50, REITs = 0.20, Commodities = 0.30
  ),

  # --- Convenciones financieras ----------------------------------------------
  dias_habiles_anyo = 252,
  conf_var          = 0.95,

  # --- Monte Carlo -----------------------------------------------------------
  mc_n_simulaciones      = 10000,
  mc_horizonte_anyos     = 20,
  mc_capital_inicial     = 10000,    # aporte único inicial (€)
  mc_umbral_shortfall    = 10000,    # capital final mínimo aceptable (€)
  mc_metodo              = "mvnorm", # "mvnorm" o "bootstrap"
  mc_bootstrap_block     = 5,        # tamaño de bloque (días hábiles)
  mc_semilla             = 20260101,
  mc_n_trayectorias_plot = 200
)

stopifnot(
  abs(sum(PARAMS$pesos_clasica) - 1) < 1e-8,
  abs(sum(PARAMS$pesos_alternativa) - 1) < 1e-8
)

dir.create(PARAMS$carpeta_tablas, showWarnings = FALSE, recursive = TRUE)
dir.create(PARAMS$carpeta_figuras, showWarnings = FALSE, recursive = TRUE)

# --- Utilidades ---------------------------------------------------------------

round_df <- function(df, dig = 4) {
  num <- sapply(df, is.numeric)
  df[num] <- lapply(df[num], round, dig)
  df
}

guardar_tabla <- function(df, nombre) {
  readr::write_csv(df, file.path(PARAMS$carpeta_tablas, nombre))
}
