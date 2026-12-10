# Sistema de Gestión de Inventarios y Pronóstico de Demanda (SQLite)

Diseño, implementación y optimización de una base de datos relacional normalizada en **SQLite** orientada a la gestión operativa de inventarios, trazabilidad de movimientos, validación de integridad mediante *triggers* y transacciones **ACID**, así como el almacenamiento y evaluación comparativa de modelos de pronóstico de demanda (`ARIMA`, `SARIMA`, `XGBoost` y `Suavizado Exponencial`).

---

## 🎯 Objetivo del Proyecto
Transformar datos transaccionales de almacén y series históricas de ventas en información accionable para la toma de decisiones comerciales, permitiendo:
* Detectar alertas de reabastecimiento bajo punto de reorden y calcular lotes óptimos de compra.
* Valuar el inventario a costo y proyectar utilidad bruta por categoría.
* Segmentar el catálogo de productos mediante clasificación **ABC** (Principio de Pareto) utilizando funciones de ventana (`OVER`).
* Auditar y comparar el desempeño predictivo (`MAE`, `RMSE`, `MAPE` y $R^2$) de distintos algoritmos de pronóstico frente a la demanda real.

---

## 🗂️ Estructura del Repositorio

```text
gestion-inventarios-sql/
├── README.md                               # Documentación técnica y guía de reproducción
├── docs/
│   └── Documento_Teorico.pdf               # Marco teórico, diagrama E-R, reglas de negocio y análisis
├── data/
│   └── inventarios_demanda.db              # Base de datos SQLite compilada y lista para consultar
└── sql/
    ├── 01_esquema_y_datos.sql               # DDL (7 tablas normalizadas) y DML (carga inicial)
    ├── 02_consultas_analiticas.sql         # 15 consultas analíticas, KPIs y clasificación ABC
    └── 03_optimizacion_triggers.sql        # Índices compuestos, particionamiento, vistas y pruebas ACID
```


## ⚙️ Requisitos del Entorno

* **Motor de Base de Datos:** SQLite 3.35 o superior (soporte para `json_valid`, funciones de ventana y vistas).
* **Cliente SQL recomendado:** DB Browser for SQLite, DBeaver, DataGrip o extensión *SQLite* en VS Code.
* **Configuración crítica:** Es indispensable mantener activada la restricción de llaves foráneas (`PRAGMA foreign_keys = ON;`) al inicio de cada sesión.


## 🚀 Instrucciones de Ejecución Paso a Paso


### **Opción A**: Ejecución desde cero mediante scripts SQL

1. Clona o descarga este repositorio en tu equipo local:

   ```bash
   git clone [https://github.com/Miguel-Sandoval-Millan/gestion-inventarios-sql.git](https://github.com/Miguel-Sandoval-Millan/gestion-inventarios-sql.git)
   cd gestion-inventarios-sql
   ```

2. Abre tu cliente de SQLite (o la terminal con sqlite3) y crea una nueva base de datos vacía:

   ```bash
   sqlite3 data/nueva_base.db
   ```

3. Ejecuta los siguientes scripts

    * **Paso 1 (Estructura y Datos):** Ejecuta `./sql/01_schema_y_datos.sql` para crear las 7 tablas e insertar los registros base.
      
    * **Paso 2 (Analítica):** Ejecuta `./sql/02_consultas_analiticas.sql` para obtener los 15 reportes operativos y financieros.
    
    * **Paso 3 (Optimización y Seguridad):** Ejecuta `./sql/03_optimizacion_triggers.sql` para generar los índices compuestos, el particionamiento horizontal, las vistas analíticas y comprobar los bloqueos de `ROLLBACK` ante operaciones inválidas.


### **Opción B**: Consulta directa sobre la base compilada

Si deseas inspeccionar directamente los resultados sin recompilar, abre el archivo `./data/inventarios_demanda.sqlite` en **DB Browser for SQLite** o **DBeaver** y consulta las vistas `VW_ALERTAS_INVENTARIO`, `VW_RENDIMIENTO_MODELOS` o `VW_HISTORICO_PARTICIONADO`.


## 📊 Principales Resultados Obtener

* **Valuación del Inventario:** Se gestionaron 8 SKUs (410 unidades físicas) con un valor total a costo de **$273,365.00 MXN**, identificando 4 productos críticos por debajo de su punto de reorden.
* **Desempeño Predictivo:** El modelo `XGBoost_Demanda` obtuvo la mayor precisión en el horizonte evaluado con un **MAPE de 3.8%** y un coeficiente $R^2$ de **0.949**, superando a `SARIMA_Estacional` (MAPE 4.9%) y `ARIMA_Base` (MAPE 8.1%).
* **Integridad y Rendimiento:** La implementación de índices compuestos redujo los escaneos completos de tabla (`USING INDEX` verificado con `EXPLAIN QUERY PLAN`), y los *triggers* `BEFORE INSERT` bloquearon exitosamente ventas sin stock suficiente y pronósticos con fechas inválidas.


## 👤 Autor

**Miguel Sandoval Millán** — Estudiante de Actuaría y Ciencia de Datos.
