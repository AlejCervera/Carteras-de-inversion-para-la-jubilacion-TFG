# Carteras de inversión para la jubilación: 60/40 clásica frente a una alternativa diversificada (50/20/30)

**Trabajo de Fin de Grado · Grado en Inteligencia y Analítica de Negocios · Universitat de València**
Autor: **Alejandro Cervera** · Curso 2025–2026

![R](https://img.shields.io/badge/R-276DC3?logo=r&logoColor=white)
![RMarkdown](https://img.shields.io/badge/RMarkdown-reproducible-blue)
![Licencia](https://img.shields.io/badge/licencia-MIT-green)

> **English summary.** Undergraduate thesis comparing a classic 60/40 equity/bond portfolio with a diversified 50/20/30 alternative (global equities / REITs / commodities) as private retirement-savings vehicles within the Spanish three-pillar pension system. Using 20 years of daily total-return data in EUR (March 2006 – March 2026, LSEG Refinitiv), the analysis combines historical performance and risk metrics with a 20-year Monte Carlo simulation and block-bootstrap validation. The classic 60/40 portfolio dominates on every metric considered.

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

Todas las series son índices *total return* (dividendos y cupones reinvertidos) expresados en euros.

## Datos

- **Fuente:** LSEG Workspace (Refinitiv).
- **Frecuencia:** diaria.
- **Periodo:** marzo de 2006 – marzo de 2026 (20 años), que incluye la crisis financiera global, la crisis de deuda europea, el COVID-19 y el ciclo inflacionario de 2022.
- **Tipo libre de riesgo:** Euríbor a 3 meses.

> ⚠️ **Los datos brutos no se incluyen en este repositorio.** Las series de LSEG/Refinitiv están sujetas a licencia y no pueden redistribuirse. En [`data/README.md`](data/README.md) se indica cómo descargarlas con los mismos tickers y el formato esperado por los scripts.

## Metodología

**1. Análisis histórico**
- Rentabilidad: **CAGR**.
- Rentabilidad ajustada al riesgo: **ratio de Sharpe** y **ratio de Sortino** (Euríbor 3M como tipo libre de riesgo).
- Riesgo de pérdidas: **máximo drawdown**.
- Riesgo de cola: **VaR y CVaR históricos (no paramétricos)**, calculados con `quantile()` sobre la distribución empírica de rentabilidades.
- Forma de la distribución: **asimetría y curtosis**.
- Correlaciones entre clases de activo.

**2. Construcción de las carteras**
Se aplican pesos fijos a las rentabilidades diarias, lo que equivale a un **rebalanceo implícito diario** hacia la ponderación objetivo, sin costes de transacción.

**3. Simulación de Monte Carlo**
Proyección del valor de cada cartera a un horizonte de **20 años** y estimación de la **probabilidad de *shortfall*** (no alcanzar un capital objetivo) para varios umbrales.

**4. Robustez**
- ***Block bootstrap***: remuestreo por bloques para preservar la dependencia temporal y no imponer normalidad, motivado por la asimetría y curtosis observadas.
- **Análisis por subperiodos**.
- **Tablas de *shortfall* multiumbral**.

## Resultados principales

**La cartera 60/40 clásica domina a la alternativa diversificada en todas las métricas analizadas:** mayor CAGR, mayores ratios de Sharpe y Sortino, menor máximo drawdown y menor probabilidad de *shortfall* en la simulación de Monte Carlo.

| Métrica | 60/40 | 50/20/30 |
|---|---|---|
| CAGR | *x,xx %* | *x,xx %* |
| Volatilidad anualizada | *x,xx %* | *x,xx %* |
| Ratio de Sharpe | *x,xx* | *x,xx* |
| Ratio de Sortino | *x,xx* | *x,xx* |
| Máximo drawdown | *−xx,x %* | *−xx,x %* |
| VaR 95 % (diario) | *x,xx %* | *x,xx %* |
| CVaR 95 % (diario) | *x,xx %* | *x,xx %* |
| P(*shortfall*) a 20 años | *xx,x %* | *xx,x %* |

Un hallazgo relevante: la correlación empírica entre materias primas y renta variable (**0,316–0,403** según el índice) es claramente superior al valor de referencia histórico (~0,20) que suele citarse en la literatura. Este resultado es coherente con la tesis de la **financiarización de los mercados de materias primas** (Tang y Xiong, 2012) y reduce el beneficio de diversificación que justificaría incluirlas en la cartera.

<!-- Opcional: añadir 1–2 figuras clave -->
<!-- ![Evolución de 1 € invertido](output/figures/evolucion_valor.png) -->

## Estructura del repositorio

```
.
├── data/
│   ├── raw/                # Series de LSEG (NO incluidas, ver data/README.md)
│   └── README.md           # Instrucciones de descarga y formato
├── R/
│   ├── 01_carga_datos.R
│   ├── 02_metricas.R
│   ├── 03_montecarlo.R
│   └── 04_robustez.R       # Bootstrap, subperiodos, shortfall multiumbral
├── analisis/
│   └── tfg_analisis.Rmd    # Documento reproducible con todo el análisis
├── output/
│   ├── figures/
│   └── tables/
├── docs/
│   └── memoria_TFG.pdf     # Memoria del TFG (si se publica)
├── renv.lock               # Versiones exactas de los paquetes
├── LICENSE
└── README.md
```

## Reproducir el análisis

**Requisitos:** R ≥ *4.x* y RStudio (recomendado).

```r
# 1. Clonar el repositorio y abrir el proyecto en RStudio

# 2. Restaurar los paquetes con las versiones exactas
install.packages("renv")
renv::restore()

# 3. Colocar las series descargadas de LSEG en data/raw/
#    (nombres y formato en data/README.md)

# 4. Ejecutar el análisis completo
rmarkdown::render("analisis/tfg_analisis.Rmd")
```

Las simulaciones de Monte Carlo y el *bootstrap* fijan una semilla (`set.seed()`) para que los resultados sean reproducibles.

## Limitaciones

- **Una sola ventana temporal** (2006–2026): los resultados dependen del régimen de mercado del periodo.
- **Rebalanceo diario sin costes de transacción ni fiscalidad**, lo que no refleja la operativa real de un plan de pensiones.
- **Índices, no productos invertibles**: no se consideran comisiones de gestión, *tracking error* ni efectos del tipo de cambio más allá de la conversión a euros.
- La simulación de Monte Carlo se basa en el comportamiento histórico y no captura cambios estructurales futuros.

## Cómo citar

> Cervera, A. (2026). *Carteras de inversión para la jubilación: 60/40 clásica frente a una alternativa diversificada (50/20/30)* [Trabajo de Fin de Grado, Universitat de València].

## Licencia

- **Código:** [MIT](LICENSE).
- **Memoria del TFG:** todos los derechos reservados al autor, salvo que se indique otra cosa *(o CC BY-NC-ND 4.0, si se prefiere)*.
- **Datos:** propiedad de LSEG; no se redistribuyen.

---

*Contacto:* *acerveraal@gmail.com* · *https://www.linkedin.com/in/alejandro-cervera-alcala/*
