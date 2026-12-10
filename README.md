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

### Opción A: Ejecución desde cero mediante scripts SQL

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

    * **Paso 1 (Estructura y Datos):** Ejecuta `./sql/01_schema_y_datos.sql` para crear las 7 tablas (`PROVEEDORES`, `PRODUCTOS`, `MOVIMIENTOS_INVENTARIO`, `HISTORICO_DEMANDA`, `MODELOS_PREDICTIVOS`, `PRONOSTICOS_DEMANDA`, `METRICAS_MODELOS`) e insertar los registros base.
      
    * **Paso 2 (Analítica):** Ejecuta `./sql/02_consultas_analiticas.sql` para obtener los 15 reportes operativos y financieros.
    
    * **Paso 3 (Optimización y Seguridad):** Ejecuta `./sql/03_optimizacion_triggers.sql` para generar los índices compuestos, el particionamiento horizontal (`2025-2026`), las vistas analíticas y comprobar los bloqueos de `ROLLBACK` ante operaciones inválidas.
