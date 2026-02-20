-- Tabla Clientes
CREATE TABLE clientes (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL,
    apellido VARCHAR(50) NOT NULL,
    rut VARCHAR(13) UNIQUE NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    telefono VARCHAR(15)
);

-- Tabla Productos
CREATE TABLE productos (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL,
    precio NUMERIC NOT NULL CHECK (precio >= 0) DEFAULT 99999999999,
    stock INT NOT NULL CHECK (stock >= 0) DEFAULT 0,
	descuento NUMERIC NOT NULL CHECK (descuento >= 0) DEFAULT 0
);

-- Tabla Ventas
CREATE TABLE ventas (
    id SERIAL PRIMARY KEY,
    fecha DATE NOT NULL DEFAULT NOW(),
    hora TIME NOT NULL DEFAULT NOW(),
    id_cliente INT REFERENCES clientes(id) NOT NULL
);


-- Tabla Detalle Ventas
CREATE TABLE Detalle_ventas (
    id_venta INT NOT NULL REFERENCES ventas(id),
    id_producto INT NOT NULL REFERENCES productos(id),
    cantidad INT NOT NULL CHECK (cantidad > 0) DEFAULT 1,
    precio NUMERIC NOT NULL CHECK (precio >=0),
    descuento NUMERIC NOT NULL CHECK (descuento >=0) DEFAULT 0,
    PRIMARY KEY (id_venta, id_producto)
);

SELECT * FROM productos;
SELECT * FROM clientes;
SELECT * FROM ventas;
SELECT * FROM detalle_ventas; 


--Se deben poblar las tablas con lenguaje de consultas DML (insert), al menos con 5 datos por tablas.

--Poblar Tabla clientes
INSERT INTO clientes (nombre, apellido, rut, email, telefono) VALUES
('Francisca', 'Tapia', '17.888.999-1', 'fran.tapia@gmail.com', '+56977665544'),
('Diego', 'Salazar', '15.444.333-k', 'd.salazar@outlook.cl', '+56988223311'),
('Constanza', 'Morales', '21.000.111-5', 'conni.m@yahoo.cl', '+56955443322'),
('Andrés', 'Silva', '12.555.666-8', 'asilva@gmail.com', '+56933221100'),
('Camila', 'Rojas', '19.222.333-7', 'cami.rojas@gmail.com', '+56966554433');

--Poblar Tabla productos
INSERT INTO productos (nombre, precio, stock, descuento) VALUES
('Jeans Slim Fit Hombre', 29990, 50, 5000),
('Polera Algodón Orgánico', 12990, 100, 0),
('Chaqueta Mezclilla Mujer', 39990, 20, 10000),
('Zapatillas Urbanas Blancas', 45990, 4, 0),
('Parka Térmica Invierno', 59990, 10, 15000);


-- Actualizar el precio de todos los productos, - 20% por concepto de oferta de verano.
UPDATE productos
SET descuento = precio * 0.20;

-- Listar todos los productos con stock critico (Menor o igual a 5 unidades)
SELECT id, nombre, stock 
FROM productos 
WHERE stock <= 5;

-- Simular la compra de al menos 3 productos, calcular el subtotal, agregar el IVA y mostrar el total de la compra.
BEGIN;

WITH nueva_venta AS (
    -- PASO 1: Insertamos la venta y "capturamos" su ID en una tabla virtual llamada 'nueva_venta'
    INSERT INTO ventas (fecha, hora, id_cliente) 
    VALUES ('2025-02-19', '21:00:00', 4) 
    RETURNING id
),
actualizar_stock AS (
    -- PASO 2: (Opcional) Podemos actualizar el stock aquí mismo si quisiéramos, 
    -- pero para mantenerlo simple, sigamos con el detalle
    SELECT id FROM nueva_venta
)
-- PASO 3: Insertamos en detalle_ventas usando el ID capturado
INSERT INTO detalle_ventas (id_venta, id_producto, cantidad, precio, descuento)
SELECT id, 5, 1, 59990, 15000 FROM nueva_venta UNION ALL
SELECT id, 1, 2, 29990, 5000 FROM nueva_venta UNION ALL
SELECT id, 2, 3, 12990, 0 FROM nueva_venta;

-- PASO 4: Actualizar stock de forma tradicional
UPDATE productos SET stock = stock - 1 WHERE id = 5;
UPDATE productos SET stock = stock - 2 WHERE id = 1;
UPDATE productos SET stock = stock - 3 WHERE id = 2;

COMMIT;

--calcular el subtotal, agregar el IVA y mostrar el total de la compra.
SELECT *,
(precio - descuento) precio_venta,
cantidad * (precio - descuento) subtotal,
ROUND(cantidad * (precio - descuento)) * 1.19 subtotal_con_iva
FROM detalle_ventas;

--y mostrar el total de la compra.
SELECT id_venta, SUM(subtotal) subtotal_compra, ROUND(SUM(subtotal_con_iva)) total_compra_iva FROM
(SELECT *,
(precio - descuento) precio_venta,
cantidad * (precio - descuento) subtotal,
(cantidad * (precio - descuento)) * 1.19 subtotal_con_iva
FROM detalle_ventas
)tabla_temp
GROUP BY id_venta
ORDER BY id_venta;

-- Mostrar el total de ventas de mes de noviembre del 2025.
SELECT 
    'Noviembre 2025' periodo,
    SUM(dv.cantidad * (dv.precio - dv.descuento)) total_mensual,
    ROUND(SUM(dv.cantidad * (dv.precio - dv.descuento)) * 0.19) AS total_iva_mensual,
    ROUND(SUM(dv.cantidad * (dv.precio - dv.descuento)) * 1.19) AS total_ventas
FROM ventas v
JOIN detalle_ventas dv ON v.id = dv.id_venta
WHERE v.fecha >= '2025-11-01' AND v.fecha <= '2025-11-30';

-- Listar el comportamiento de compra del usuario que mas compras realizo durante el 2025.
SELECT c.nombre || ' ' || c.apellido cliente_estrella, v.fecha, p.nombre  producto, dv.cantidad, (dv.precio - dv.descuento) precio_pagado,
    (dv.cantidad * (dv.precio - dv.descuento)) subtotal_item
FROM clientes c
JOIN ventas v ON c.id = v.id_cliente
JOIN detalle_ventas dv ON v.id = dv.id_venta
JOIN productos p ON dv.id_producto = p.id
WHERE c.id = (
    SELECT id_cliente
    FROM ventas
    WHERE fecha BETWEEN '2025-01-01' AND '2025-12-31'
    GROUP BY id_cliente
    ORDER BY COUNT(id) DESC
    LIMIT 1
)
AND v.fecha BETWEEN '2025-01-01' AND '2025-12-31'
ORDER BY v.fecha DESC;
