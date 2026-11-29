# =============================================================================
# 01. Carga, alineación y rendimientos
# =============================================================================

# --- Unificación de las series de LSEG en un único CSV ------------------------
# Cada Excel exportado de LSEG tiene dos columnas (fecha y cierre) y una primera
# fila de subcabecera ("Close") que se descarta.
unificar_series <- function(carpeta_raw, destino) {
  archivos <- c(
    SP500       = "SP500_DATA_TFG.xlsx",
    Bonds       = "BONOSUSA_DATA_TFG.xlsx",
    MSCI        = "MSCI_DATA_TFG.xlsx",
    REITs       = "REITS_DATA_TFG.xlsx",
    Commodities = "MATPRI_DATA_TFG.xlsx"
  )
  rutas <- file.path(carpeta_raw, archivos)
  if (!all(file.exists(rutas))) {
    stop("Faltan datos en ", carpeta_raw, " (ver data/README.md): ",
         paste(archivos[!file.exists(rutas)], collapse = ", "))
  }

  series <- purrr::map2(rutas, names(archivos), function(ruta, activo) {
    serie <- readxl::read_excel(ruta)[-1, ]
    colnames(serie) <- c("Date", activo)
    dplyr::mutate(serie, Date = as.Date(Date))
  })

  # Inner join: solo fechas comunes a los cinco activos
  datos_alineados <- purrr::reduce(series, dplyr::inner_join, by = "Date")

  dir.create(dirname(destino), showWarnings = FALSE, recursive = TRUE)
  write.csv(datos_alineados, file = destino, row.names = FALSE)
  invisible(datos_alineados)
}

leer_tabla <- function(ruta) {
  ext <- tolower(tools::file_ext(ruta))
  if (ext %in% c("xlsx", "xls")) {
    as.data.frame(readxl::read_excel(ruta))
  } else if (ext == "csv") {
    as.data.frame(readr::read_csv(ruta, show_col_types = FALSE))
  } else {
    stop("Extensión no soportada: ", ext)
  }
}

# --- Depuración de precios ----------------------------------------------------
leer_precios <- function(ruta, mapeo_cols, fecha_inicio, fecha_fin) {
  raw <- leer_tabla(ruta)

  faltan <- setdiff(mapeo_cols, colnames(raw))
  if (length(faltan) > 0)
    stop("Faltan columnas en el CSV: ", paste(faltan, collapse = ", "))

  df <- raw %>%
    select(all_of(mapeo_cols)) %>%
    mutate(Date = lubridate::ymd(Date)) %>%
    filter(!is.na(Date)) %>%
    arrange(Date) %>%
    distinct(Date, .keep_all = TRUE) %>%
    filter(Date >= fecha_inicio & Date <= fecha_fin)

  # Solo días en los que todos los activos tienen precio
  df_completo <- df %>% drop_na()

  message(sprintf("Filas tras alineación: %d (eliminadas %d filas con NA).",
                  nrow(df_completo), nrow(df) - nrow(df_completo)))
  if (nrow(df_completo) < 100)
    warning("Muy pocas observaciones. Revisa el CSV o el rango de fechas.")

  df_completo
}

# --- Rendimientos logarítmicos: r_t = ln(P_t / P_{t-1}) -----------------------
calcular_log_returns <- function(precios_xts) {
  ret <- diff(log(precios_xts))
  ret[-1, ] # la primera fila es NA
}

# --- Construcción de carteras (pesos fijos) -----------------------------------
# "simple" (usado en el TFG): pondera rendimientos simples, lo que equivale a un
# rebalanceo diario, y vuelve a logaritmos. "log_aprox": suma ponderada de logs.
construir_cartera <- function(returns_xts, pesos, metodo = c("simple", "log_aprox")) {
  metodo <- match.arg(metodo)
  pesos <- pesos[colnames(returns_xts)]
  if (any(is.na(pesos))) stop("Hay activos sin peso definido.")

  if (metodo == "log_aprox") {
    ret_p <- returns_xts %*% as.numeric(pesos)
  } else {
    simples <- exp(returns_xts) - 1
    ret_p <- log(1 + simples %*% as.numeric(pesos))
  }
  ret_p <- xts::xts(ret_p, order.by = zoo::index(returns_xts))
  colnames(ret_p) <- "ret"
  ret_p
}

# --- Ejecución ----------------------------------------------------------------
if (!file.exists(PARAMS$csv_precios)) {
  unificar_series(PARAMS$carpeta_raw, PARAMS$csv_precios)
}

precios_df <- leer_precios(
  PARAMS$csv_precios, PARAMS$cols_precios,
  PARAMS$fecha_inicio, PARAMS$fecha_fin
)

precios_xts <- xts::xts(
  precios_df %>% select(-Date),
  order.by = precios_df$Date
)

returns_xts <- calcular_log_returns(precios_xts)

ret_clasica <- construir_cartera(returns_xts, PARAMS$pesos_clasica, "simple")
ret_alterna <- construir_cartera(returns_xts, PARAMS$pesos_alternativa, "simple")

ret_carteras <- merge(ret_clasica, ret_alterna)
colnames(ret_carteras) <- c("Clasica_60_40", "Alternativa_50_20_30")
