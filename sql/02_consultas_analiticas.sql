-- Consulta 1 
SELECT p.sku, p.nombre_producto, p.stock_actual, p.punto_reorden,
    pr.nombre_proveedor, pr.tiempo_entrega_dias AS lead_time,
    (p.punto_reorden * 2 - p.stock_actual) AS pedido_sugerido
FROM PRODUCTOS p
JOIN PROVEEDORES pr ON p.proveedor_id = pr.proveedor_id
WHERE p.stock_actual <= p.punto_reorden
ORDER BY p.stock_actual ASC;


-- Consulta 2 
SELECT p.sku, p.nombre_producto, mp.nombre_modelo,
    pd.fecha_generacion, pd.fecha_horizonte, pd.demanda_predicha,
    ROUND(pd.confianza * 100.0, 1) AS confianza_pct
FROM PRONOSTICOS_DEMANDA pd
JOIN PRODUCTOS p ON pd.producto_id = p.producto_id
JOIN MODELOS_PREDICTIVOS mp ON pd.modelo_id = mp.modelo_id
WHERE mp.estado = 'ACTIVO'
ORDER BY pd.fecha_horizonte DESC, pd.confianza DESC;


-- Consulta 3
SELECT p.sku, mp.nombre_modelo, pd.fecha_horizonte,
    pd.demanda_predicha, hd.unidades_vendidas AS demanda_real,
    ROUND(ABS(pd.demanda_predicha - hd.unidades_vendidas), 2) AS error_abs,
    ROUND((ABS(pd.demanda_predicha - hd.unidades_vendidas) / NULLIF(hd.unidades_vendidas, 0)) * 100.0, 2) AS mape_pct
FROM PRONOSTICOS_DEMANDA pd
JOIN HISTORICO_DEMANDA hd ON pd.producto_id = hd.producto_id AND pd.fecha_horizonte = hd.fecha
JOIN PRODUCTOS p ON pd.producto_id = p.producto_id
JOIN MODELOS_PREDICTIVOS mp ON pd.modelo_id = mp.modelo_id
ORDER BY mape_pct ASC;


-- Consulta 4
SELECT mp.nombre_modelo, mp.tipo_modelo, mm.fecha_evaluacion,
       mm.mae, mm.rmse, ROUND(mm.mape * 100.0, 2) AS mape_pct, mm.r2_score
FROM METRICAS_MODELOS mm
JOIN MODELOS_PREDICTIVOS mp ON mm.modelo_id = mp.modelo_id
WHERE mm.fecha_evaluacion = (
    SELECT MAX(fecha_evaluacion) FROM METRICAS_MODELOS WHERE modelo_id = mp.modelo_id)
ORDER BY mm.rmse ASC;


-- Consulta 5 
SELECT categoria,
    COUNT(*) AS total_skus,
    SUM(stock_actual) AS unidades_totales,
    ROUND(SUM(stock_actual * costo_unitario), 2) AS valor_costo,
    ROUND(SUM(stock_actual * (precio_venta - costo_unitario)), 2) AS utilidad_potencial
FROM PRODUCTOS
GROUP BY categoria
ORDER BY valor_costo DESC;


-- Consulta 6 
SELECT p.sku, p.nombre_producto, p.stock_actual,
    pd.fecha_horizonte, pd.demanda_predicha,
    ROUND(p.stock_actual - pd.demanda_predicha, 2) AS balance_proyectado,
    CASE WHEN p.stock_actual < pd.demanda_predicha THEN 'DÉFICIT PROYECTADO'
        ELSE 'COBERTURA SUFICIENTE' END AS diagnostico
FROM PRONOSTICOS_DEMANDA pd
JOIN PRODUCTOS p ON pd.producto_id = p.producto_id
WHERE pd.fecha_horizonte > '2026-11-26'
ORDER BY balance_proyectado ASC;


-- Consulta 7
SELECT mp.nombre_modelo, mm.fecha_evaluacion, mm.mae, mm.rmse, mm.r2_score
FROM METRICAS_MODELOS mm
JOIN MODELOS_PREDICTIVOS mp ON mm.modelo_id = mp.modelo_id
WHERE mp.estado = 'ACTIVO'
ORDER BY mp.nombre_modelo, mm.fecha_evaluacion ASC;


-- Consulta 8 
SELECT tipo_movimiento,
    COUNT(*) AS total_operaciones,
    SUM(cantidad) AS unidades_movidas,
    ROUND(SUM(mi.cantidad * p.costo_unitario), 2) AS valor_movimiento
FROM MOVIMIENTOS_INVENTARIO mi
JOIN PRODUCTOS p ON mi.producto_id = p.producto_id
GROUP BY tipo_movimiento
ORDER BY unidades_movidas DESC;


-- Consulta 9 
SELECT p.sku, p.nombre_producto,
    COUNT(hd.historico_id) AS dias_registrados,
    SUM(hd.unidades_vendidas) AS demanda_acumulada,
    ROUND(AVG(hd.unidades_vendidas), 2) AS promedio_diario,
    ROUND(SUM(hd.ingreso_total), 2) AS ingresos_totales
FROM HISTORICO_DEMANDA hd
JOIN PRODUCTOS p ON hd.producto_id = p.producto_id
GROUP BY p.producto_id, p.sku, p.nombre_producto
ORDER BY ingresos_totales DESC;


|-- Consulta 10
WITH Ventas AS (
    SELECT p.sku, p.nombre_producto, SUM(hd.ingreso_total) AS ingreso
    FROM HISTORICO_DEMANDA hd
    JOIN PRODUCTOS p ON hd.producto_id = p.producto_id
    GROUP BY p.producto_id, p.sku, p.nombre_producto
)
SELECT sku, nombre_producto, ROUND(ingreso, 2) AS ingreso_total,
    ROUND((SUM(ingreso) OVER (ORDER BY ingreso DESC) / SUM(ingreso) OVER ()) * 100.0, 2) AS acumulado_pct,
    CASE WHEN (SUM(ingreso) OVER (ORDER BY ingreso DESC) / SUM(ingreso) OVER ()) <= 0.80 THEN 'CLASE A'
        WHEN (SUM(ingreso) OVER (ORDER BY ingreso DESC) / SUM(ingreso) OVER ()) <= 0.95 THEN 'CLASE B'
        ELSE 'CLASE C' END AS clase_abc
FROM Ventas
ORDER BY ingreso DESC;


-- Consulta 11
SELECT p.categoria, mp.nombre_modelo,
    COUNT(pd.pronostico_id) AS pronosticos,
    ROUND(AVG(pd.demanda_predicha), 2) AS demanda_media,
    ROUND(AVG(pd.confianza) * 100.0, 2) AS confianza_media_pct
FROM PRONOSTICOS_DEMANDA pd
JOIN PRODUCTOS p ON pd.producto_id = p.producto_id
JOIN MODELOS_PREDICTIVOS mp ON pd.modelo_id = mp.modelo_id
GROUP BY p.categoria, mp.nombre_modelo
ORDER BY p.categoria, confianza_media_pct DESC;


-- Consulta 12
SELECT p.categoria,
    COUNT(DISTINCT p.producto_id) AS total_productos,
    COUNT(DISTINCT pd.producto_id) AS productos_pronosticados,
    ROUND((COUNT(DISTINCT pd.producto_id) * 100.0) / COUNT(DISTINCT p.producto_id), 2) AS cobertura_pct
FROM PRODUCTOS p
LEFT JOIN PRONOSTICOS_DEMANDA pd ON p.producto_id = pd.producto_id
GROUP BY p.categoria
ORDER BY cobertura_pct DESC;


-- Consulta 13
SELECT p.sku, mp.nombre_modelo, pd.fecha_horizonte,
    pd.demanda_predicha, hd.unidades_vendidas AS real,
    ROUND((ABS(pd.demanda_predicha - hd.unidades_vendidas) / hd.unidades_vendidas) * 100.0, 2) AS error_pct
FROM PRONOSTICOS_DEMANDA pd
JOIN PRODUCTOS p ON pd.producto_id = p.producto_id
JOIN MODELOS_PREDICTIVOS mp ON pd.modelo_id = mp.modelo_id
JOIN HISTORICO_DEMANDA hd ON pd.producto_id = hd.producto_id AND pd.fecha_horizonte = hd.fecha
ORDER BY error_pct DESC
LIMIT 3;


-- Consulta 14
SELECT pr.nombre_proveedor, pr.tiempo_entrega_dias AS lead_time,
    COUNT(p.producto_id) AS skus_suministrados,
    SUM(CASE WHEN p.stock_actual <= p.punto_reorden THEN 1 ELSE 0 END) AS skus_en_alerta
FROM PROVEEDORES pr
LEFT JOIN PRODUCTOS p ON pr.proveedor_id = p.proveedor_id
GROUP BY pr.proveedor_id, pr.nombre_proveedor, pr.tiempo_entrega_dias
ORDER BY skus_en_alerta DESC, pr.tiempo_entrega_dias DESC;


-- Consulta 15
SELECT (SELECT COUNT(*) FROM PRODUCTOS) AS total_productos,
    (SELECT SUM(stock_actual) FROM PRODUCTOS) AS unidades_en_stock,
    (SELECT ROUND(SUM(stock_actual * costo_unitario), 2) FROM PRODUCTOS) AS valor_inventario,
    (SELECT COUNT(*) FROM PRODUCTOS WHERE stock_actual <= punto_reorden) AS alertas_reorden,
    (SELECT COUNT(*) FROM MODELOS_PREDICTIVOS WHERE estado = 'ACTIVO') AS modelos_activos,
    (SELECT COUNT(*) FROM PRONOSTICOS_DEMANDA) AS pronosticos_totales,
    (SELECT ROUND(MIN(mape) * 100.0, 2) FROM METRICAS_MODELOS) AS mejor_mape_pct;
