# Datos

Los datos **no se incluyen en el repositorio**: las series de LSEG Workspace (Refinitiv) están sujetas a licencia y no pueden redistribuirse. Para reproducir el análisis hay que descargarlas y colocarlas en `data/raw/`.

## Series de precios (LSEG Workspace)

Frecuencia diaria, en euros, desde marzo de 2006 hasta marzo de 2026.

| Archivo en `data/raw/` | Ticker | Serie | Columna generada |
|---|---|---|---|
| `SP500_DATA_TFG.xlsx` | `.SPXTR` | S&P 500 Total Return | `SP500` |
| `BONOSUSA_DATA_TFG.xlsx` | `.IDCOT20TR` | Deuda pública EE. UU. 20 años, Total Return | `Bonds` |
| `MSCI_DATA_TFG.xlsx` | `.MIWO00000NUS` | MSCI World | `MSCI` |
| `REITS_DATA_TFG.xlsx` | `.FTFNERUSDT` | FTSE Nareit (REITs), Total Return | `REITs` |
| `MATPRI_DATA_TFG.xlsx` | `.BCOMTR` | Bloomberg Commodity Total Return | `Commodities` |

Formato de cada Excel (tal como lo exporta LSEG): primera hoja, dos columnas.

| Date | `<ticker>` (TRDPRC_1) |
|---|---|
| *(vacío)* | Close |
| *fecha* | *precio de cierre* |

La fila `Close` se descarta al cargar.

## Euríbor a 3 meses

Archivo `data/raw/EURIBOR_DATA_TFG.xlsx`, con serie mensual obtenida de [euribor-rates.eu](https://www.euribor-rates.eu/es/tipos-euribor-actualmente/2/euribor-valor-3-meses/).

| Date | Euribor3M |
|---|---|
| *fecha (fin de mes)* | *tipo anual en %* |

Si el archivo no existe, el código usa un tipo fijo del 2 % anual (`rf_fija_anual` en `R/00_config.R`), y los ratios de Sharpe y Sortino no coincidirán con los del TFG.

## Datos procesados

`R/01_carga_datos.R` genera `data/processed/DATA_TFG.csv` (columnas `Date, SP500, Bonds, MSCI, REITs, Commodities`, solo fechas comunes a las cinco series). Si el CSV ya existe se reutiliza: bórralo para regenerarlo.
