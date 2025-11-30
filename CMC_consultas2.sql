-- caso 1
SELECT
    p.id_profesional AS "ID",
    INITCAP(p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre) AS "PROFESIONAL",
    
    -- banca
    COUNT(CASE WHEN e.cod_sector = 3 THEN 1 END) AS "NRO ASESORIA BANCA",
    TO_CHAR(
        ROUND(SUM(CASE WHEN e.cod_sector = 3 THEN a.honorario ELSE 0 END)),
        'L999G999G999'
    ) AS "MONTO_TOTAL_BANCA",
    
    -- retail
    COUNT(CASE WHEN e.cod_sector = 4 THEN 1 END) AS "NRO ASESORIA RETAIL",
    TO_CHAR(
        ROUND(SUM(CASE WHEN e.cod_sector = 4 THEN a.honorario ELSE 0 END)),
        'L999G999G999'
    ) AS "MONTO_TOTAL_RETAIL",
    
    -- totales
    COUNT(CASE WHEN e.cod_sector IN (3,4) THEN 1 END) AS "TOTAL ASESORIAS",
    TO_CHAR(
        ROUND(SUM(CASE WHEN e.cod_sector IN (3,4) THEN a.honorario ELSE 0 END)),
        'L999G999G999'
    ) AS "TOTAL HONORARIOS"
    
FROM profesional p
JOIN asesoria a ON p.id_profesional = a.id_profesional
JOIN empresa  e ON a.cod_empresa    = e.cod_empresa
WHERE p.id_profesional IN (
    -- prof con asesorías en ambas
    SELECT a1.id_profesional
    FROM asesoria a1
    JOIN empresa e1 ON a1.cod_empresa = e1.cod_empresa
    WHERE e1.cod_sector = 3
    INTERSECT
    SELECT a2.id_profesional
    FROM asesoria a2
    JOIN empresa e2 ON a2.cod_empresa = e2.cod_empresa
    WHERE e2.cod_sector = 4
)
GROUP BY p.id_profesional, p.appaterno, p.apmaterno, p.nombre
ORDER BY p.id_profesional;

--------------------------------------------------------------------------------

-- caso 2
DROP TABLE REPORTE_MES PURGE;
-- crear tabla
CREATE TABLE REPORTE_MES (
    id_prof                 NUMBER(10),
    nombre_completo         VARCHAR2(60),
    nombre_profesion        VARCHAR2(25),
    nom_comuna              VARCHAR2(20),
    nro_asesorias           NUMBER(3),
    monto_total_honorarios  NUMBER(12),
    promedio_honorario      NUMBER(12),
    honorario_minimo        NUMBER(12),
    honorario_maximo        NUMBER(12)
);

-- insertar datos
INSERT INTO REPORTE_MES (
    id_prof,
    nombre_completo,
    nombre_profesion,
    nom_comuna,
    nro_asesorias,
    monto_total_honorarios,
    promedio_honorario,
    honorario_minimo,
    honorario_maximo
)
SELECT 
    p.id_profesional                                              AS id_prof,
    INITCAP(p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre) AS nombre_completo,
    pr.nombre_profesion                                           AS nombre_profesion,
    c.nom_comuna                                                  AS nom_comuna,
    COUNT(*)                                                      AS nro_asesorias,
    ROUND(NVL(SUM(a.honorario), 0))                               AS monto_total_honorarios,
    ROUND(NVL(AVG(a.honorario), 0))                               AS promedio_honorario,
    ROUND(NVL(MIN(a.honorario), 0))                               AS honorario_minimo,
    ROUND(NVL(MAX(a.honorario), 0))                               AS honorario_maximo
FROM   profesional p
       JOIN profesion pr ON pr.cod_profesion = p.cod_profesion
       JOIN comuna    c  ON c.cod_comuna     = p.cod_comuna
       JOIN asesoria  a  ON a.id_profesional = p.id_profesional
WHERE  EXTRACT(YEAR  FROM a.fin_asesoria) =
       EXTRACT(YEAR  FROM ADD_MONTHS(TRUNC(SYSDATE), -12))  
AND    EXTRACT(MONTH FROM a.fin_asesoria) = 4               
GROUP BY
       p.id_profesional,
       p.appaterno, p.apmaterno, p.nombre,
       pr.nombre_profesion,
       c.nom_comuna
ORDER BY
       p.id_profesional;

COMMIT;

-- consulta
SELECT
    id_prof          AS "ID PROFESIONAL",
    nombre_completo  AS "PROFESIONAL",
    nombre_profesion AS "PROFESION",
    nom_comuna       AS "COMUNA",
    nro_asesorias    AS "NRO ASESORIAS",
    monto_total_honorarios  AS "MONTO TOTAL HONORARIOS",
    promedio_honorario      AS "PROMEDIO HONORARIO",
    honorario_minimo        AS "HONORARIO MINIMO",
    honorario_maximo        AS "HONORARIO MAXIMO"
FROM REPORTE_MES
ORDER BY id_prof;

--------------------------------------------------------------------------------

-- caso 3
-- antes de la mod de sueldo
SELECT
    ROUND(NVL(SUM(a.honorario), 0)) AS "HONORARIO",
    p.id_profesional                AS "ID_PROFESIONAL",
    p.numrun_prof                   AS "NUMRUN_PROF",
    p.sueldo                        AS "SUELDO"
FROM   profesional p
       JOIN asesoria a
         ON a.id_profesional = p.id_profesional
WHERE  EXTRACT(YEAR  FROM a.fin_asesoria) =
       EXTRACT(YEAR  FROM ADD_MONTHS(TRUNC(SYSDATE), -12))  
AND    EXTRACT(MONTH FROM a.fin_asesoria) = 3               
GROUP BY
       p.id_profesional,
       p.numrun_prof,
       p.sueldo
ORDER BY
       p.id_profesional;

-- actualizacion de sueldo
UPDATE profesional p
SET    p.sueldo =
       (
         SELECT CASE
                  WHEN t.total_honorario < 1000000
                       THEN ROUND(p.sueldo * 1.10)  
                  ELSE ROUND(p.sueldo * 1.15)       
                END
         FROM (
               SELECT a.id_profesional,
                      NVL(SUM(a.honorario), 0) AS total_honorario
               FROM   asesoria a
               WHERE  EXTRACT(YEAR  FROM a.fin_asesoria) =
                      EXTRACT(YEAR  FROM ADD_MONTHS(TRUNC(SYSDATE), -12))
               AND    EXTRACT(MONTH FROM a.fin_asesoria) = 3
               GROUP BY a.id_profesional
         ) t
         WHERE t.id_profesional = p.id_profesional
       )
WHERE  p.id_profesional IN (
         SELECT a.id_profesional
         FROM   asesoria a
         WHERE  EXTRACT(YEAR  FROM a.fin_asesoria) =
                EXTRACT(YEAR  FROM ADD_MONTHS(TRUNC(SYSDATE), -12))
         AND    EXTRACT(MONTH FROM a.fin_asesoria) = 3
         GROUP BY a.id_profesional
       );

COMMIT;

-- despues de la mod de sueldo

SELECT
    ROUND(NVL(SUM(a.honorario), 0)) AS "HONORARIO",
    p.id_profesional                AS "ID_PROFESIONAL",
    p.numrun_prof                   AS "NUMRUN_PROF",
    p.sueldo                        AS "SUELDO"
FROM   profesional p
       JOIN asesoria a
         ON a.id_profesional = p.id_profesional
WHERE  EXTRACT(YEAR  FROM a.fin_asesoria) =
       EXTRACT(YEAR  FROM ADD_MONTHS(TRUNC(SYSDATE), -12))  
AND    EXTRACT(MONTH FROM a.fin_asesoria) = 3               
GROUP BY
       p.id_profesional,
       p.numrun_prof,
       p.sueldo
ORDER BY
       p.id_profesional;
