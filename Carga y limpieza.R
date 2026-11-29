library(readxl)
library(tidyverse)

# CARTERA CLASICA

SP500 <- read_excel('./Datos/SP500_DATA_TFG.xlsx')
Bonds <- read_excel('./Datos/BONOSUSA_DATA_TFG.xlsx')

# CARTERA ALTERNATIVA

MSCI_World <- read_excel('./Datos/MSCI_DATA_TFG.xlsx')
REITs <- read_excel('./Datos/REITS_DATA_TFG.xlsx')
Commodities <- read_excel('./Datos/MATPRI_DATA_TFG.xlsx')

# EURIBOR A 3 M

Euribor <- read_excel('./Datos/EURIBOR_DATA_TFG.xlsx')

# CAMBIO DE NOMBRE COLUMNAS A TOTAL RETURN

colnames(SP500) <- c('Date', 'Total_Return')
colnames(Bonds) <- c('Date', 'Total_Return')
colnames(MSCI_World) <- c('Date', 'Total_Return')
colnames(REITs) <- c('Date', 'Total_Return')
colnames(Commodities) <- c('Date', 'Total_Return')

SP500 <- SP500[-1, ]
Bonds <- Bonds[-1, ]
MSCI_World <- MSCI_World[-1, ]
REITs <- REITs[-1, ]
Commodities <- Commodities[-1, ]

# UNIFICAMOS FECHAS

library(dplyr)
library(purrr)

# Lista de dataframes
lista <- list(SP500, Bonds, MSCI_World, REITs, Commodities)

# Asegúrate de que la fecha es tipo Date
lista <- map(lista, ~ mutate(.x, Date = as.Date(Date)))

# Reducir haciendo inner join por fecha
datos_alineados <- reduce(lista, inner_join, by = "Date")

# RENOMBRAMOS

datos_alineados <- datos_alineados %>%
  rename(
    SP500 = Total_Return.x,
    Bonds = Total_Return.y,
    MSCI = Total_Return.x.x,
    REITs = Total_Return.y.y,
    Commodities = Total_Return
  )

# write.csv(datos_alineados, file = './Datos/DATA_TFG.csv')
