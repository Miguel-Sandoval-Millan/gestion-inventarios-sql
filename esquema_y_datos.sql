PRAGMA foreign_keys = ON;


CREATE TABLE PROVEEDORES (
    proveedor_id INTEGER PRIMARY KEY AUTOINCREMENT,
    nombre_proveedor TEXT NOT NULL UNIQUE,
    tiempo_entrega_dias INTEGER NOT NULL CHECK (tiempo_entrega_dias >= 1),
    telefono TEXT
);

CREATE TABLE PRODUCTOS (
    producto_id INTEGER PRIMARY KEY AUTOINCREMENT,
    sku TEXT NOT NULL UNIQUE,
    nombre_producto TEXT NOT NULL,
    categoria TEXT NOT NULL CHECK (categoria IN ('ELECTRONICA', 'ABARROTES', 'BEBIDAS', 'FERRETERIA', 'PAPELERIA')),
    proveedor_id INTEGER NOT NULL REFERENCES PROVEEDORES(proveedor_id) ON DELETE RESTRICT,
    costo_unitario REAL NOT NULL CHECK (costo_unitario > 0),
    precio_venta REAL NOT NULL CHECK (precio_venta >= costo_unitario),
    stock_actual INTEGER NOT NULL DEFAULT 0 CHECK (stock_actual >= 0),
    punto_reorden INTEGER NOT NULL DEFAULT 20 CHECK (punto_reorden >= 0)
);

CREATE TABLE MOVIMIENTOS_INVENTARIO (
    movimiento_id INTEGER PRIMARY KEY AUTOINCREMENT,
    producto_id INTEGER NOT NULL REFERENCES PRODUCTOS(producto_id) ON DELETE RESTRICT,
    tipo_movimiento TEXT NOT NULL CHECK (tipo_movimiento IN ('ENTRADA', 'SALIDA', 'MERMA')),
    cantidad INTEGER NOT NULL CHECK (cantidad > 0),
    fecha_movimiento TEXT NOT NULL DEFAULT (datetime('now', 'localtime')),
    referencia TEXT
);

CREATE TABLE HISTORICO_DEMANDA (
    historico_id INTEGER PRIMARY KEY AUTOINCREMENT,
    producto_id INTEGER NOT NULL REFERENCES PRODUCTOS(producto_id) ON DELETE CASCADE,
    fecha TEXT NOT NULL CHECK (strftime('%Y', fecha) = '2026'),
    unidades_vendidas INTEGER NOT NULL CHECK (unidades_vendidas >= 0),
    ingreso_total REAL NOT NULL CHECK (ingreso_total >= 0),
    stock_cierre INTEGER NOT NULL CHECK (stock_cierre >= 0),
    UNIQUE (producto_id, fecha)
);

CREATE TABLE MODELOS_PREDICTIVOS (
    modelo_id INTEGER PRIMARY KEY AUTOINCREMENT,
    nombre_modelo TEXT NOT NULL UNIQUE,
    tipo_modelo TEXT NOT NULL CHECK (tipo_modelo IN ('ARIMA', 'SARIMA', 'XGBOOST', 'SUAVIZADO_EXPONENCIAL')),
    hiperparametros TEXT CHECK (hiperparametros IS NULL OR json_valid(hiperparametros)),
    fecha_creacion TEXT NOT NULL,
    estado TEXT NOT NULL DEFAULT 'ACTIVO' CHECK (estado IN ('ACTIVO', 'INACTIVO', 'EN_PRUEBA'))
);

CREATE TABLE PRONOSTICOS_DEMANDA (
    pronostico_id INTEGER PRIMARY KEY AUTOINCREMENT,
    modelo_id INTEGER NOT NULL REFERENCES MODELOS_PREDICTIVOS(modelo_id) ON DELETE CASCADE,
    producto_id INTEGER NOT NULL REFERENCES PRODUCTOS(producto_id) ON DELETE CASCADE,
    fecha_generacion TEXT NOT NULL,
    fecha_horizonte TEXT NOT NULL CHECK (fecha_horizonte > fecha_generacion),
    demanda_predicha REAL NOT NULL CHECK (demanda_predicha >= 0),
    intervalo_inferior REAL,
    intervalo_superior REAL,
    confianza REAL NOT NULL CHECK (confianza > 0 AND confianza <= 1),
    CHECK (intervalo_inferior <= demanda_predicha AND demanda_predicha <= intervalo_superior)
);

CREATE TABLE METRICAS_MODELOS (
    metrica_id INTEGER PRIMARY KEY AUTOINCREMENT,
    modelo_id INTEGER NOT NULL REFERENCES MODELOS_PREDICTIVOS(modelo_id) ON DELETE CASCADE,
    fecha_evaluacion TEXT NOT NULL,
    mae REAL NOT NULL CHECK (mae >= 0),
    rmse REAL NOT NULL CHECK (rmse >= 0),
    mape REAL NOT NULL CHECK (mape >= 0),
    r2_score REAL CHECK (r2_score <= 1)
);


-- ======================
-- INSERCION DE DATOS --
-- ======================


INSERT INTO PROVEEDORES (nombre_proveedor, tiempo_entrega_dias, telefono) VALUES
('TechDistribuidora del Bajío', 3, '443-312-4501'),
('Alimentos Integrales MX', 2, '443-318-9920'),
('Bebidas del Centro S.A.', 1, '443-320-1144'),
('Suministros Industriales Michoacán', 5, '443-315-7788'),
('Corporativo Papelero Nacional', 4, '55-5412-8890');


INSERT INTO PRODUCTOS (sku, nombre_producto, categoria, proveedor_id, costo_unitario, precio_venta, stock_actual, punto_reorden) VALUES
('ELEC-001', 'Monitor LED 24" Full HD', 'ELECTRONICA', 1, 2150.00, 2990.00, 48, 30),
('ELEC-002', 'Teclado Mecánico RGB', 'ELECTRONICA', 1, 680.00, 1050.00, 18, 35),
('ELEC-003', 'Disco SSD NVMe 1TB', 'ELECTRONICA', 1, 920.00, 1390.00, 65, 40),
('ABAR-001', 'Café Molido Gourmet 1kg', 'ABARROTES', 2, 145.00, 225.00, 25, 60),
('ABAR-002', 'Aceite Vegetal Caja 12x1L', 'ABARROTES', 2, 360.00, 465.00, 90, 50),
('BEB-001', 'Agua Purificada 24x600ml', 'BEBIDAS', 3, 78.00, 115.00, 75, 110),
('FERR-001', 'Taladro Percutor 20V', 'FERRETERIA', 4, 1450.00, 2190.00, 9, 20),
('PAP-001', 'Caja Papel Bond 5000 Hojas', 'PAPELERIA', 5, 540.00, 730.00, 80, 45);


INSERT INTO MOVIMIENTOS_INVENTARIO (producto_id, tipo_movimiento, cantidad, fecha_movimiento, referencia) VALUES
(1, 'ENTRADA', 60, '2026-11-01 09:30:00', 'OC-101'),
(1, 'SALIDA', 12, '2026-11-05 14:20:00', 'FAC-801'),
(2, 'SALIDA', 22, '2026-11-06 16:45:00', 'FAC-802'),
(4, 'SALIDA', 40, '2026-11-10 11:10:00', 'FAC-815'),
(4, 'MERMA', 5, '2026-11-12 18:00:00', 'MER-004'),
(6, 'SALIDA', 65, '2026-11-15 13:05:00', 'FAC-830'),
(7, 'SALIDA', 11, '2026-11-18 12:15:00', 'FAC-842');

INSERT INTO HISTORICO_DEMANDA (producto_id, fecha, unidades_vendidas, ingreso_total, stock_cierre) VALUES
(1, '2026-11-24', 10, 29900.00, 50),
(1, '2026-11-25', 14, 41860.00, 48),
(2, '2026-11-25', 22, 23100.00, 18),
(4, '2026-11-25', 45, 10125.00, 25),
(6, '2026-11-25', 85, 9775.00, 75),
(7, '2026-11-25', 11, 24090.00, 9),
(8, '2026-11-25', 18, 13140.00, 80);


INSERT INTO MODELOS_PREDICTIVOS (nombre_modelo, tipo_modelo, hiperparametros, fecha_creacion, estado) VALUES
('ARIMA_Base', 'ARIMA', '{"p": 1, "d": 1, "q": 1}', '2026-01-15', 'ACTIVO'),
('SARIMA_Estacional', 'SARIMA', '{"p": 1, "d": 1, "q": 1, "s": 12}', '2026-02-01', 'ACTIVO'),
('XGBoost_Demanda', 'XGBOOST', '{"n_estimators": 200, "max_depth": 6}', '2026-03-10', 'ACTIVO'),
('HoltWinters_Exp', 'SUAVIZADO_EXPONENCIAL', '{"alpha": 0.3, "beta": 0.1}', '2026-04-05', 'EN_PRUEBA');


INSERT INTO PRONOSTICOS_DEMANDA (modelo_id, producto_id, fecha_generacion, fecha_horizonte, demanda_predicha, intervalo_inferior, intervalo_superior, confianza) VALUES
(2, 1, '2026-11-20', '2026-11-25', 13.5, 11.0, 16.0, 0.95),
(3, 1, '2026-11-20', '2026-11-25', 14.2, 12.0, 16.5, 0.95),
(3, 2, '2026-11-20', '2026-11-25', 24.0, 20.0, 28.0, 0.95),
(2, 4, '2026-11-20', '2026-11-25', 43.0, 38.0, 48.0, 0.95),
(1, 6, '2026-11-20', '2026-11-25', 80.0, 70.0, 90.0, 0.90),
(3, 4, '2026-11-26', '2026-12-10', 55.0, 48.0, 62.0, 0.95),
(3, 7, '2026-11-26', '2026-12-10', 15.0, 11.0, 19.0, 0.90);


INSERT INTO METRICAS_MODELOS (modelo_id, fecha_evaluacion, mae, rmse, mape, r2_score) VALUES
(1, '2026-10-31', 4.85, 6.12, 0.089, 0.842),
(2, '2026-10-31', 3.21, 4.05, 0.054, 0.915),
(3, '2026-10-31', 2.74, 3.48, 0.043, 0.938),
(1, '2026-11-26', 4.52, 5.89, 0.081, 0.856),
(2, '2026-11-26', 2.95, 3.72, 0.049, 0.924),
(3, '2026-11-26', 2.41, 3.11, 0.038, 0.949),
(4, '2026-11-26', 5.60, 7.15, 0.112, 0.789);
