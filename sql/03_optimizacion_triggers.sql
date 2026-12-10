-- ======================
--   INDICES COMPUESTOS   --
-- ======================


-- 1. Índices compuestos estratégicos
CREATE INDEX idx_mov_prod_fecha ON MOVIMIENTOS_INVENTARIO(producto_id, fecha_movimiento);
CREATE INDEX idx_hist_prod_fecha ON HISTORICO_DEMANDA(producto_id, fecha);
CREATE INDEX idx_pron_prod_horizonte ON PRONOSTICOS_DEMANDA(producto_id, fecha_horizonte);



-- 2. Particionamiento por Año (Tabla histórica 2025 + Tabla activa 2026 + Vista unificada)
CREATE TABLE HISTORICO_DEMANDA_2025 (
    historico_id INTEGER PRIMARY KEY AUTOINCREMENT,
    producto_id INTEGER NOT NULL REFERENCES PRODUCTOS(producto_id) ON DELETE CASCADE,
    fecha TEXT NOT NULL CHECK (strftime('%Y', fecha) = '2025'),
    unidades_vendidas INTEGER NOT NULL CHECK (unidades_vendidas >= 0),
    ingreso_total REAL NOT NULL CHECK (ingreso_total >= 0),
    stock_cierre INTEGER NOT NULL CHECK (stock_cierre >= 0),
    UNIQUE (producto_id, fecha)
);


INSERT INTO HISTORICO_DEMANDA_2025 (producto_id, fecha, unidades_vendidas, ingreso_total, stock_cierre) VALUES
(1, '2025-11-25', 11, 32890.00, 42),
(4, '2025-11-25', 38, 8550.00, 30);


CREATE VIEW VW_HISTORICO_PARTICIONADO AS
SELECT 'p2025' AS particion, historico_id, producto_id, fecha, unidades_vendidas, ingreso_total, stock_cierre
FROM HISTORICO_DEMANDA_2025
UNION ALL
SELECT 'p2026' AS particion, historico_id, producto_id, fecha, unidades_vendidas, ingreso_total, stock_cierre
FROM HISTORICO_DEMANDA;



-- 3. Vistas Analíticas para Consulta Rápida
CREATE VIEW VW_ALERTAS_INVENTARIO AS
SELECT p.sku, p.nombre_producto, p.categoria, p.stock_actual, p.punto_reorden,
    pr.nombre_proveedor, pr.tiempo_entrega_dias AS lead_time,
    CASE WHEN p.stock_actual <= p.punto_reorden THEN 'REORDENAR' ELSE 'OK' END AS estado_stock
FROM PRODUCTOS p
JOIN PROVEEDORES pr ON p.proveedor_id = pr.proveedor_id;


CREATE VIEW VW_RENDIMIENTO_MODELOS AS
SELECT mp.modelo_id, mp.nombre_modelo, mp.tipo_modelo, mp.estado,
    COUNT(DISTINCT pd.pronostico_id) AS total_pronosticos,
    ROUND(AVG(pd.confianza) * 100.0, 2) AS confianza_promedio_pct,
    ROUND(MIN(mm.mape) * 100.0, 2) AS mejor_mape_pct
FROM MODELOS_PREDICTIVOS mp
LEFT JOIN PRONOSTICOS_DEMANDA pd ON mp.modelo_id = pd.modelo_id
LEFT JOIN METRICAS_MODELOS mm ON mp.modelo_id = mm.modelo_id
GROUP BY mp.modelo_id, mp.nombre_modelo, mp.tipo_modelo, mp.estado;



-- Verificacion de uso de indices y planes de consulta
EXPLAIN QUERY PLAN SELECT * FROM HISTORICO_DEMANDA WHERE producto_id = 1 AND fecha >= '2026-11-01';


-- Consultas de vistas analíticas
SELECT * FROM VW_ALERTAS_INVENTARIO WHERE estado_stock = 'REORDENAR' ORDER BY stock_actual ASC;

SELECT * FROM VW_RENDIMIENTO_MODELOS WHERE estado = 'ACTIVO' ORDER BY mejor_mape_pct ASC;




-- =========================
--  TRANSACCIONES Y ERRORES  --
-- =========================


-- Trigger 1: Impide salidas o mermas superiores al stock disponible
CREATE TRIGGER trg_validar_movimiento
BEFORE INSERT ON MOVIMIENTOS_INVENTARIO
FOR EACH ROW
BEGIN
    SELECT CASE
        WHEN NEW.tipo_movimiento IN ('SALIDA', 'MERMA')
            AND (SELECT stock_actual FROM PRODUCTOS WHERE producto_id = NEW.producto_id) < NEW.cantidad
        THEN RAISE(ABORT, 'Error: Stock insuficiente para realizar la salida o merma')
    END;
END;



-- Trigger 2: Impide pronósticos de modelos inactivos o fechas inválidas
CREATE TRIGGER trg_validar_pronostico
BEFORE INSERT ON PRONOSTICOS_DEMANDA
FOR EACH ROW
BEGIN
    SELECT CASE
        WHEN (SELECT estado FROM MODELOS_PREDICTIVOS WHERE modelo_id = NEW.modelo_id) != 'ACTIVO'
        THEN RAISE(ABORT, 'Error: El modelo predictivo no está en estado ACTIVO')
    END;
    SELECT CASE
        WHEN NEW.fecha_horizonte <= NEW.fecha_generacion
        THEN RAISE(ABORT, 'Error: La fecha horizonte debe ser posterior a la generación')
    END;
END;



-- COMMIT 1: Compra de mercancía 
BEGIN TRANSACTION;
INSERT INTO MOVIMIENTOS_INVENTARIO (producto_id, tipo_movimiento, cantidad, referencia) VALUES (2, 'ENTRADA', 30, 'OC-205');
UPDATE PRODUCTOS SET stock_actual = stock_actual + 30 WHERE producto_id = 2;
COMMIT;


-- COMMIT 2: Venta válida
BEGIN TRANSACTION;
INSERT INTO MOVIMIENTOS_INVENTARIO (producto_id, tipo_movimiento, cantidad, referencia) VALUES (1, 'SALIDA', 8, 'FAC-901');
UPDATE PRODUCTOS SET stock_actual = stock_actual - 8 WHERE producto_id = 1;
COMMIT;


-- COMMIT 3: Promoción de modelo y registro de métricas
BEGIN TRANSACTION;
UPDATE MODELOS_PREDICTIVOS SET estado = 'ACTIVO' WHERE modelo_id = 4;
INSERT INTO METRICAS_MODELOS (modelo_id, fecha_evaluacion, mae, rmse, mape, r2_score)
VALUES (4, '2026-11-29', 3.45, 4.30, 0.058, 0.902);
COMMIT;



-- PRUEBAS DE ERROR CONTROLADO (ROLLBACK)

-- Error 1: Venta mayor al stock disponible
BEGIN TRANSACTION;
INSERT INTO MOVIMIENTOS_INVENTARIO (producto_id, tipo_movimiento, cantidad, referencia) VALUES (7, 'SALIDA', 500, 'FAC-ERR');
ROLLBACK;


-- Error 2: Pronóstico con fecha horizonte anterior a generación 
BEGIN TRANSACTION;
INSERT INTO PRONOSTICOS_DEMANDA (modelo_id, producto_id, fecha_generacion, fecha_horizonte, demanda_predicha, intervalo_inferior, intervalo_superior, confianza)
VALUES (1, 1, '2026-11-28', '2026-11-20', 15.0, 12.0, 18.0, 0.90);
ROLLBACK;



-- ===============================
--  VERIFICACIÓN POST-TRANSACCIÓN  --
-- ===============================


-- Pronosticos activos
SELECT pd.pronostico_id, p.sku, mp.nombre_modelo, pd.fecha_horizonte,
       pd.demanda_predicha, ROUND(pd.confianza * 100.0, 1) AS confianza_pct
FROM PRONOSTICOS_DEMANDA pd
JOIN PRODUCTOS p ON pd.producto_id = p.producto_id
JOIN MODELOS_PREDICTIVOS mp ON pd.modelo_id = mp.modelo_id
ORDER BY pd.pronostico_id DESC LIMIT 5;


-- Registros historicos
SELECT particion, COUNT(*) AS registros, SUM(unidades_vendidas) AS unidades,
    ROUND(SUM(ingreso_total), 2) AS ingresos
FROM VW_HISTORICO_PARTICIONADO
GROUP BY particion
ORDER BY particion ASC;


-- Metricas actualizadas
SELECT mm.metrica_id, mp.nombre_modelo, mp.estado, mm.fecha_evaluacion,
       mm.mae, mm.rmse, ROUND(mm.mape * 100.0, 2) AS mape_pct, mm.r2_score
FROM METRICAS_MODELOS mm
JOIN MODELOS_PRONOSTICO mp ON mm.modelo_id = mp.modelo_id
ORDER BY mm.fecha_evaluacion DESC, mm.mape ASC LIMIT 5;


-- Efectividad de Pronosticos
SELECT p.categoria, COUNT(pd.pronostico_id) AS total_pronosticos,
    ROUND(AVG(pd.demanda_predicha), 2) AS demanda_media,
    ROUND(AVG(pd.confianza) * 100.0, 2) AS confianza_pct
FROM PRONOSTICOS_DEMANDA pd
JOIN PRODUCTOS p ON pd.producto_id = p.producto_id
GROUP BY p.categoria
ORDER BY confianza_pct DESC;
