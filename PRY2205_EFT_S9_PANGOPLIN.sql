-- =============================================================================
-- EVALUACIÓN FINAL TRANSVERSAL (EFT) - SEMANA 9 - PANGOPLIN
-- Script unificado: Caso 1, Caso 2 y Caso 3 (3.1 y 3.2)
-- Herramienta: Oracle SQL Developer (Ejecutar cada bloque con su usuario)
-- =============================================================================

-- =============================================================================
-- 1. USUARIO ADMIN (Oracle Cloud) / SYS o SYSTEM (Oracle XE local)
--    CASO 1: ESTRATEGIA DE SEGURIDAD, USUARIOS, ROLES Y PRIVILEGIOS
-- =============================================================================
SHOW USER;

-- Nota: Si utilizas Oracle Cloud, cambia TABLESPACE USERS por TABLESPACE DATA.
CREATE USER PRY2205_EFT
IDENTIFIED BY "PanGo2024_ClvA"
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA 10M ON USERS;

CREATE USER PRY2205_EFT_DES
IDENTIFIED BY "DesaRrollo_24B"
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA 10M ON USERS;

CREATE USER PRY2205_EFT_CON
IDENTIFIED BY "ConSulta_2024C"
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA 10M ON USERS;

-- Creación de Roles (principio de menor privilegio)
CREATE ROLE PRY2205_ROL_D;
CREATE ROLE PRY2205_ROL_C;

-- Privilegios del sistema individuales (acciones específicas por perfil)
GRANT CREATE SESSION,
      CREATE TABLE,
      CREATE VIEW,
      CREATE INDEX,
      CREATE SEQUENCE,
      CREATE SYNONYM,
      CREATE PUBLIC SYNONYM
TO PRY2205_EFT;

GRANT CREATE SESSION,
      CREATE TABLE,
      CREATE SEQUENCE,
      CREATE TRIGGER
TO PRY2205_EFT_DES;

GRANT CREATE SESSION TO PRY2205_EFT_CON;

-- Asignación de roles a los usuarios correspondientes
GRANT PRY2205_ROL_D TO PRY2205_EFT_DES;
GRANT PRY2205_ROL_C TO PRY2205_EFT_CON;


-- =============================================================================
-- 2. USUARIO PRY2205_EFT (Owner del esquema)
--    (Ejecutar previamente el script PRY2205_EFT_S9_CreaEsquemaPoblado)
--    CASO 1: SINÓNIMOS PÚBLICOS Y PERMISOS DE OBJETOS MEDIANTE ROLES
-- =============================================================================
SHOW USER;

-- Sinónimos PÚBLICOS para que otros usuarios accedan sin usar nombres reales
CREATE OR REPLACE PUBLIC SYNONYM SYN_CLIENTE         FOR PRY2205_EFT.CLIENTE;
CREATE OR REPLACE PUBLIC SYNONYM SYN_TARJETA_CLIENTE FOR PRY2205_EFT.TARJETA_CLIENTE;
CREATE OR REPLACE PUBLIC SYNONYM SYN_CUOTA_TRANSAC   FOR PRY2205_EFT.CUOTA_TRANSAC_TARJETA_CLIENTE;
CREATE OR REPLACE PUBLIC SYNONYM SYN_PAGO_MENSUAL    FOR PRY2205_EFT.PAGO_MENSUAL_TARJETA_CLIENTE;
CREATE OR REPLACE PUBLIC SYNONYM SYN_COBRO_MENSUAL   FOR PRY2205_EFT.COBRO_MENSUAL_TARJETA;
CREATE OR REPLACE PUBLIC SYNONYM SYN_TIPO_CLIENTE    FOR PRY2205_EFT.TIPO_CLIENTE;
CREATE OR REPLACE PUBLIC SYNONYM SYN_PROFESION       FOR PRY2205_EFT.PROFESION_OFICIO;
CREATE OR REPLACE PUBLIC SYNONYM SYN_COMUNA          FOR PRY2205_EFT.COMUNA;
CREATE OR REPLACE PUBLIC SYNONYM SYN_REGION          FOR PRY2205_EFT.REGION;

-- Permisos de acceso a datos mediante ROLES (solo las tablas necesarias)
-- Rol Desarrollador (Caso 2)
GRANT SELECT ON CLIENTE                       TO PRY2205_ROL_D;
GRANT SELECT ON TARJETA_CLIENTE               TO PRY2205_ROL_D;
GRANT SELECT ON CUOTA_TRANSAC_TARJETA_CLIENTE TO PRY2205_ROL_D;
GRANT SELECT ON PAGO_MENSUAL_TARJETA_CLIENTE  TO PRY2205_ROL_D;
GRANT SELECT, INSERT ON COBRO_MENSUAL_TARJETA TO PRY2205_ROL_D;

-- Rol Consulta (Caso 2 y Caso 3)
GRANT SELECT ON COBRO_MENSUAL_TARJETA         TO PRY2205_ROL_C;


-- =============================================================================
-- 3. USUARIO PRY2205_EFT_DES (Desarrollador)
--    CASO 2: CREACIÓN DE INFORME COBRO MENSUAL TARJETA (USANDO SINÓNIMOS)
-- =============================================================================
SHOW USER;

-- Nota paramétrica: Se simula Marzo 2024 dinámicamente con funciones de fecha
-- sobre SYSDATE (evitando fechas fijas en texto).
-- ADD_MONTHS(TRUNC(SYSDATE, 'YEAR'), -22) apunta a 01/03/2024 desde el año 2026.
INSERT INTO SYN_COBRO_MENSUAL (
    fecha_proceso,
    nro_tarjeta,
    run_cliente,
    nombre_cliente,
    cupo_total_asignado,
    cupo_disponible_antes_pago,
    valor_pago_mes,
    saldo_pago_mes_ant,
    valor_total_pagar_mes,
    cupo_disponible_dp_pago,
    fecha_ultimo_pago
)
SELECT
    TO_NUMBER(TO_CHAR(ADD_MONTHS(TRUNC(SYSDATE, 'YEAR'), -22), 'YYYYMM')) AS fecha_proceso,
    t.nro_tarjeta,
    TO_CHAR(c.numrun, 'FM99G999G999', 'NLS_NUMERIC_CHARACTERS='',.''') || '-' || c.dvrun AS run_cliente,
    SUBSTR(c.pnombre || ' ' || c.appaterno, 1, 50) AS nombre_cliente,
    ROUND(t.cupo_compra + t.cupo_super_avance, 0) AS cupo_total_asignado,
    ROUND(t.cupo_disp_compra + t.cupo_disp_sp_avance, 0) AS cupo_disponible_antes_pago,
    ROUND(q.valor_mes, 0) AS valor_pago_mes,
    ROUND(NVL(p.saldo_por_pagar, 0), 0) AS saldo_pago_mes_ant,
    ROUND(q.valor_mes + NVL(p.saldo_por_pagar, 0), 0) AS valor_total_pagar_mes,
    ROUND(t.cupo_disp_compra + t.cupo_disp_sp_avance + q.valor_mes, 0) AS cupo_disponible_dp_pago,
    NVL(p.fecha_pago, t.fecha_solic_tarjeta) AS fecha_ultimo_pago
FROM SYN_TARJETA_CLIENTE t
JOIN SYN_CLIENTE c
  ON c.numrun = t.numrun
JOIN (
    SELECT
        nro_tarjeta,
        SUM(valor_cuota) AS valor_mes
    FROM SYN_CUOTA_TRANSAC
    WHERE fecha_venc_cuota >= ADD_MONTHS(TRUNC(SYSDATE, 'YEAR'), -22)
      AND fecha_venc_cuota <  ADD_MONTHS(TRUNC(SYSDATE, 'YEAR'), -21)
    GROUP BY nro_tarjeta
) q
  ON q.nro_tarjeta = t.nro_tarjeta
LEFT JOIN SYN_PAGO_MENSUAL p
  ON p.nro_tarjeta = t.nro_tarjeta
 AND p.anno_mes_pago = (
     SELECT MAX(p2.anno_mes_pago)
     FROM SYN_PAGO_MENSUAL p2
     WHERE p2.nro_tarjeta = t.nro_tarjeta
       AND p2.anno_mes_pago < TO_NUMBER(TO_CHAR(ADD_MONTHS(TRUNC(SYSDATE, 'YEAR'), -22), 'YYYYMM'))
 )
WHERE NOT EXISTS (
    SELECT 1
    FROM SYN_COBRO_MENSUAL x
    WHERE x.nro_tarjeta = t.nro_tarjeta
      AND x.fecha_proceso = TO_NUMBER(TO_CHAR(ADD_MONTHS(TRUNC(SYSDATE, 'YEAR'), -22), 'YYYYMM'))
);

COMMIT;

-- Verificación de carga (Caso 2)
SELECT *
FROM SYN_COBRO_MENSUAL
WHERE fecha_proceso = TO_NUMBER(TO_CHAR(ADD_MONTHS(TRUNC(SYSDATE, 'YEAR'), -22), 'YYYYMM'))
ORDER BY fecha_proceso, nro_tarjeta;

-- Otorgar permiso de lectura al usuario de consulta sobre el informe del Caso 2
GRANT SELECT ON SYN_COBRO_MENSUAL TO PRY2205_EFT_CON;


-- =============================================================================
-- 4. USUARIO PRY2205_EFT (Owner)
--    CASO 3.1: CREACIÓN DE VISTA VW_INFO_CLIENTE_COMPLETA (USANDO SINÓNIMOS)
-- =============================================================================
SHOW USER;

CREATE OR REPLACE VIEW VW_INFO_CLIENTE_COMPLETA AS
SELECT
    ROW_NUMBER() OVER (ORDER BY c.numrun) AS NRO,
    TO_CHAR(c.numrun, 'FM99G999G999', 'NLS_NUMERIC_CHARACTERS='',.''') || '-' || c.dvrun AS RUN_CLIENTE,
    c.pnombre || ' ' || c.appaterno AS NOMBRE_CLIENTE,
    tc.nombre_tipo_cliente AS NOMBRE_TIPO_CLIENTE,
    po.nombre_prof_ofic AS PROFESION,
    co.nombre_comuna AS NOMBRE_COMUNA,
    r.nombre_region AS NOMBRE_REGION,
    CASE
        WHEN c.cod_tipo_cliente BETWEEN 10 AND 20 THEN 'ALTO INGRESO'
        WHEN c.cod_tipo_cliente = 30 THEN 'MEDIO INGRESO'
        ELSE 'BAJO INGRESO'
    END AS SEGMENTO_INGRESO,
    (
        SELECT MIN(t.nro_tarjeta)
        FROM SYN_TARJETA_CLIENTE t
        WHERE t.numrun = c.numrun
    ) AS NUMERO_TARJETA
FROM SYN_CLIENTE c
JOIN SYN_TIPO_CLIENTE tc
  ON tc.cod_tipo_cliente = c.cod_tipo_cliente
JOIN SYN_PROFESION po
  ON po.cod_prof_ofic = c.cod_prof_ofic
JOIN SYN_COMUNA co
  ON co.cod_region = c.cod_region
 AND co.cod_provincia = c.cod_provincia
 AND co.cod_comuna = c.cod_comuna
JOIN SYN_REGION r
  ON r.cod_region = c.cod_region;

-- Sinónimo público para la vista y permiso de lectura al usuario de consulta
CREATE OR REPLACE PUBLIC SYNONYM SYN_VW_CLIENTE FOR PRY2205_EFT.VW_INFO_CLIENTE_COMPLETA;
GRANT SELECT ON VW_INFO_CLIENTE_COMPLETA TO PRY2205_EFT_CON;

-- Verificación de la vista ordenada por correlativo
SELECT *
FROM VW_INFO_CLIENTE_COMPLETA
ORDER BY NRO ASC;


-- =============================================================================
-- 5. USUARIO PRY2205_EFT (Owner)
--    CASO 3.2: OPTIMIZACIÓN DE SENTENCIAS SQL (PLANES DE EJECUCIÓN E ÍNDICE)
-- =============================================================================
SHOW USER;

-- Plan de ejecución ANTES de crear el índice (ejecutar con F5)
EXPLAIN PLAN SET STATEMENT_ID = 'ANTES' FOR
SELECT * FROM VW_INFO_CLIENTE_COMPLETA ORDER BY NRO ASC;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'ANTES', 'BASIC +PREDICATE'));

-- Creación de índice compuesto para optimizar la subconsulta por numrun y nro_tarjeta
CREATE INDEX IX_TARJETA_CLIENTE_NUMRUN
ON TARJETA_CLIENTE (NUMRUN, NRO_TARJETA);

-- Plan de ejecución DESPUÉS de crear el índice (ejecutar con F5)
EXPLAIN PLAN SET STATEMENT_ID = 'DESPUES' FOR
SELECT * FROM VW_INFO_CLIENTE_COMPLETA ORDER BY NRO ASC;

SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY(NULL, 'DESPUES', 'BASIC +PREDICATE'));


-- =============================================================================
-- 6. USUARIO PRY2205_EFT_CON (Usuario de Consulta)
--    DEMOSTRACIÓN DE ACCESO MEDIANTE SINÓNIMOS Y PERMISOS (CASO 2 Y CASO 3.1)
-- =============================================================================
SHOW USER;

-- Consulta informe Caso 2 usando sinónimo
SELECT *
FROM SYN_COBRO_MENSUAL
ORDER BY fecha_proceso, nro_tarjeta;

-- Consulta informe Caso 3.1 usando sinónimo
SELECT *
FROM SYN_VW_CLIENTE
ORDER BY NRO ASC;
