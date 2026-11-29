# Carteras de inversión para la jubilación: 60/40 clásica frente a una alternativa diversificada (50/20/30)

**Trabajo de Fin de Grado · Grado en Inteligencia y Analítica de Negocios · Universitat de València**
Autor: **Alejandro Cervera Alcalá** · Curso 2025–2026

![R](https://img.shields.io/badge/R-276DC3?logo=r&logoColor=white)
![Licencia](https://img.shields.io/badge/licencia-MIT-green)

> **English summary.** Undergraduate thesis comparing a classic 60/40 equity/bond portfolio with a diversified 50/20/30 alternative (global equities / REITs / commodities) as private retirement-savings vehicles within the Spanish three-pillar pension system. Using 20 years of daily data in EUR (March 2006 – March 2026, LSEG Refinitiv), the analysis combines historical performance and risk metrics with a 20-year Monte Carlo simulation and block-bootstrap validation. The classic 60/40 portfolio outperforms on return, risk and shortfall measures.

---

## Índice

1. [Pregunta de investigación](#pregunta-de-investigación)
2. [Carteras analizadas](#carteras-analizadas)
3. [Datos](#datos)
4. [Metodología](#metodología)
5. [Resultados principales](#resultados-principales)
6. [Estructura del repositorio](#estructura-del-repositorio)
7. [Reproducir el análisis](#reproducir-el-análisis)
8. [Limitaciones](#limitaciones)
9. [Cómo citar](#cómo-citar)
10. [Licencia](#licencia)

---

## Pregunta de investigación

¿Ofrece una cartera diversificada con activos reales (REITs y materias primas) un mejor perfil rentabilidad-riesgo que la cartera 60/40 tradicional para un ahorrador que complementa su pensión pública mediante el **tercer pilar** (ahorro privado voluntario)?

## Carteras analizadas

| Cartera | Composición | Índices (LSEG) |
|---|---|---|
| **A — 60/40 clásica** | 60 % renta variable · 40 % renta fija | `.SPXTR` (S&P 500 TR) · `.IDCOT20TR` (deuda pública EE. UU. a largo plazo, TR) |
| **B — Diversificada 50/20/30** | 50 % renta variable global · 20 % REITs · 30 % materias primas | `.MIWO00000NUS` (MSCI World) · `.FTFNERUSDT` (FTSE Nareit, TR) · `.BCOMTR` (Bloomberg Commodity TR) |

Las series están expresadas en euros.

## Datos

- **Fuente:** LSEG Workspace (Refinitiv).
- **Frecuencia:** diaria.
- **Periodo:** marzo de 2006 – marzo de 2026 (20 años), que incluye la crisis financiera global, la crisis de deuda europea, el COVID-19 y el ciclo inflacionario de 2022.
- **Tipo libre de riesgo:** Euríbor a 3 meses.

> ⚠️ **Los datos de mercado no se incluyen en este repositorio.** Las series de LSEG/Refinitiv están sujetas a licencia y no pueden redistribuirse. En [`data/README.md`](data/README.md) se indica cómo obtenerlas y el formato que esperan los scripts.

## Metodología

**1. Análisis histórico**
- Rendimientos logarítmicos diarios, anualizados con 252 días hábiles.
- Rentabilidad: **CAGR** y rentabilidad acumulada.
- Rentabilidad ajustada al riesgo: **ratio de Sharpe** y **ratio de Sortino** (Euríbor 3M como tipo libre de riesgo).
- Riesgo de pérdidas: **máximo drawdown** y tiempo de recuperación.
- Riesgo de cola: **VaR y CVaR históricos (no paramétricos)** al 95 %.
- Forma de la distribución: **asimetría y curtosis**.
- Correlaciones entre clases de activo.

**2. Construcción de las carteras**
Pesos fijos sobre rendimientos simples diarios, lo que equivale a un **rebalanceo diario** hacia la ponderación objetivo, sin costes de transacción.

**3. Simulación de Monte Carlo**
10.000 trayectorias a **20 años** (normal multivariante), con un aporte único inicial de 10.000 € y la misma semilla para ambas carteras. Se estima la **probabilidad de *shortfall*** (no alcanzar un capital objetivo).

**4. Robustez**
- ***Bootstrap* por bloques** de 5 días: preserva la dependencia temporal de corto plazo y no impone normalidad.
- **Análisis por subperiodos** (2006–2014, 2010–2020, 2014–2026).
- ***Shortfall* a varios umbrales** y comparación pareada entre carteras.

## Resultados principales

**La cartera 60/40 clásica supera a la alternativa diversificada** en rentabilidad, rentabilidad ajustada al riesgo, volatilidad, máximo drawdown y probabilidad de *shortfall*.

| Métrica (2006–2026) | 60/40 | 50/20/30 |
|---|---:|---:|
| CAGR | 8,89 % | 6,48 % |
| Volatilidad anualizada | 12,85 % | 15,07 % |
| Ratio de Sharpe | 0,57 | 0,34 |
| Ratio de Sortino | 0,80 | 0,46 |
| Máximo drawdown | −22,50 % | −48,94 % |
| VaR 95 % (diario) | 1,21 % | 1,38 % |
| CVaR 95 % (diario) | 1,90 % | 2,36 % |
| Mediana del capital a 20 años (10.000 € iniciales) | 54.949 € | 35.600 € |
| P(capital final < 10.000 €) | 0,17 % | 2,88 % |
| P(capital final < 20.000 €) | 3,97 % | 19,19 % |

En la comparación pareada, la cartera alternativa supera a la clásica en el 16,61 % de las simulaciones.

La correlación empírica entre materias primas y renta variable (**0,32–0,40** según el índice) es claramente superior al valor de referencia (~0,20) que suele citarse en la literatura. Es coherente con la **financiarización de los mercados de materias primas** (Tang y Xiong, 2012) y reduce el beneficio de diversificación que justificaría incluirlas en la cartera.

![Evolución acumulada de ambas carteras](output/figures/01_evolucion_acumulada.png)

![Drawdowns históricos](output/figures/02_drawdowns.png)

## Estructura del repositorio

```
.
├── R/
│   ├── 00_config.R          # Paquetes, parámetros y utilidades
│   ├── 01_carga_datos.R     # Unificación de series, rendimientos y carteras
│   ├── 02_metricas.R        # Métricas históricas y correlaciones
│   ├── 03_montecarlo.R      # Simulación de Monte Carlo
│   ├── 04_robustez.R        # Shortfall multiumbral, bootstrap y subperiodos
│   └── 05_graficos.R        # Figuras
├── data/
│   ├── raw/                 # Series originales (no incluidas)
│   ├── processed/           # CSV unificado (no incluido)
│   └── README.md            # Cómo obtener los datos y formato
├── output/
│   ├── figures/             # Figuras (.png)
│   └── tables/              # Resultados (.csv)
├── docs/                    # Memoria del TFG
├── main.R                   # Ejecuta el análisis completo
├── carteras-jubilacion.Rproj
├── LICENSE
└── README.md
```

## Reproducir el análisis

**Requisitos:** R (probado con 4.5.2) y, opcionalmente, RStudio.

| Paquete | Versión probada | Paquete | Versión probada |
|---|---|---|---|
| readr | 2.1.6 | zoo | 1.8.14 |
| readxl | 1.4.5 | ggplot2 | 4.0.1 |
| dplyr | 1.1.4 | scales | 1.4.0 |
| tidyr | 1.3.1 | MASS | 7.3.65 |
| purrr | 1.2.0 | moments | 0.14.1 |
| lubridate | 1.9.4 | reshape2 | 1.4.5 |
| tibble | 3.3.0 | xts | 0.14.1 |

```r
# 1. Clonar el repositorio y abrir carteras-jubilacion.Rproj

# 2. Instalar los paquetes
install.packages(c("readr", "readxl", "dplyr", "tidyr", "purrr", "lubridate",
                   "tibble", "xts", "zoo", "ggplot2", "scales", "MASS",
                   "moments", "reshape2"))

# 3. Colocar los datos en data/raw/ (ver data/README.md)

# 4. Ejecutar el análisis completo
source("main.R", encoding = "UTF-8")
```

La simulación de 10.000 trayectorias requiere varios GB de memoria RAM. Las semillas están fijadas en `R/00_config.R`.

`output/tables/rendimientos_carteras.csv` se genera al ejecutar el análisis, pero no se publica por derivar directamente de las series con licencia.

## Limitaciones

- **Una sola ventana temporal** (2006–2026): los resultados dependen del régimen de mercado del periodo.
- **Rebalanceo diario sin costes de transacción ni fiscalidad**, lo que no refleja la operativa real de un plan de pensiones.
- **Índices, no productos invertibles**: no se consideran comisiones de gestión ni *tracking error*.
- **Aporte único inicial**: no se modelan aportaciones periódicas.
- La simulación de Monte Carlo se basa en el comportamiento histórico y no captura cambios estructurales futuros.

## Cómo citar

> Cervera Alcalá, A. (2026). *Carteras de inversión para la jubilación: 60/40 clásica frente a una alternativa diversificada (50/20/30)* [Trabajo de Fin de Grado, Universitat de València].

## Licencia

- **Código:** [MIT](LICENSE).
- **Memoria del TFG:** todos los derechos reservados al autor.
- **Datos:** propiedad de sus proveedores; no se redistribuyen.

---

**Contacto:** acerveraal@gmail.com · [LinkedIn](https://www.linkedin.com/in/alejandro-cervera-alcala/)
