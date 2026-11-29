# =============================================================================
# TFG - Carteras de inversión para la jubilación: 60/40 frente a 50/20/30
# Autor: Alejandro Cervera Alcalá
#
# Ejecuta el análisis completo. Lanzar desde la raíz del proyecto:
#   en RStudio:  source("main.R", encoding = "UTF-8")
#   en consola:  Rscript main.R
# =============================================================================

if (!file.exists("main.R")) {
  stop("Ejecuta el script desde la raíz del proyecto (abre carteras-jubilacion.Rproj).")
}

scripts <- c(
  "R/00_config.R",
  "R/01_carga_datos.R",
  "R/02_metricas.R",
  "R/03_montecarlo.R",
  "R/04_robustez.R",
  "R/05_graficos.R"
)

for (script in scripts) {
  message("\n== ", script)
  source(script, encoding = "UTF-8")
}

message("\nAnálisis completo. Resultados en output/")
