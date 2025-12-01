-- CASO 1
SELECT
    -- ID del profesional
    P.ID_PROFESIONAL AS "ID",
    -- Nombre completo del profesional
    INITCAP(P.APPATERNO || ' ' || P.APMATERNO || ' ' || P.NOMBRE) AS "PROFESIONAL",
    -- Numero de asesorias para banca, se usa COUNT
    COUNT(CASE
            WHEN UPPER(S.NOMBRE_SECTOR) = 'BANCA' THEN A.ID_PROFESIONAL
            END) AS "NRO ASESORIA BANCA",
    -- Total de honorarios de asesorias en banca, se usa SUM
    TO_CHAR(SUM(CASE
            WHEN UPPER(S.NOMBRE_SECTOR) = 'BANCA' THEN A.HONORARIO
            END), '$999G999G999') AS "MONTO_TOTAL_BANCA",
    -- Numero de asesorias para retail, se usa COUNT
    COUNT(CASE
            WHEN UPPER(S.NOMBRE_SECTOR) = 'RETAIL' THEN A.ID_PROFESIONAL
            END) AS "NRO ASESORIA RETAIL",
    -- Total de honorarios por asesorias para retail, se usa SUM
    TO_CHAR(SUM(CASE
            WHEN UPPER(S.NOMBRE_SECTOR) = 'RETAIL' THEN A.HONORARIO
            END), '$999G999G999') AS "MONTO_TOTAL_RETAIL",
    -- Total de asesorias del profesional, se usa COUNT
    COUNT(A.ID_PROFESIONAL) AS "TOTAL ASESORIAS",
    -- Total de honorarios, se usa SUM
    TO_CHAR(SUM(A.HONORARIO), '$999G999G999') AS "TOTAL HONORARIOS"
/*
La consulta se realiza desde la tabla PROFESIONAL.
Se une a las tablas ASESORIA (usando el ID del profesional), EMPRESA (usando 
el codigo de empresa) y SECTOR (usando el codigo de sector).
*/
FROM PROFESIONAL P
    INNER JOIN ASESORIA A ON P.ID_PROFESIONAL = A.ID_PROFESIONAL
    INNER JOIN EMPRESA E ON A.COD_EMPRESA = E.COD_EMPRESA
    INNER JOIN SECTOR S ON E.COD_SECTOR = S.COD_SECTOR
/*
Solo se consideran los profesionales que hayan realizado asesorias en banca y retail.
Para ello se realiza una subconsulta de dos partes, una que obtiene los ID de
profesionales que prestaron asesorias a banca y otra igual para retail.
Se usa INTERSECT para obtener los profesionales que aparecen en ambas consultas
*/
WHERE P.ID_PROFESIONAL IN(
    -- La primera parte de la subconsulta obtiene los ID de profesionales con asesorias en banca
    SELECT P.ID_PROFESIONAL
    FROM PROFESIONAL P
        INNER JOIN ASESORIA A ON P.ID_PROFESIONAL = A.ID_PROFESIONAL
        INNER JOIN EMPRESA E ON A.COD_EMPRESA = E.COD_EMPRESA
            AND E.COD_SECTOR = (
                SELECT COD_SECTOR
                FROM SECTOR
                WHERE UPPER(NOMBRE_SECTOR) = 'BANCA')
    INTERSECT
    -- La segunda parte de la subconsulta obtiene los ID de profesionales con asesorias en retail
    SELECT P.ID_PROFESIONAL
    FROM PROFESIONAL P
        INNER JOIN ASESORIA A ON P.ID_PROFESIONAL = A.ID_PROFESIONAL
        INNER JOIN EMPRESA E ON A.COD_EMPRESA = E.COD_EMPRESA
            AND E.COD_SECTOR = (
                SELECT COD_SECTOR
                FROM SECTOR
                WHERE UPPER(NOMBRE_SECTOR) = 'RETAIL')
    )
    -- Adicionalmente solo se consideran empresas del sector banca o retail
    AND UPPER(S.NOMBRE_SECTOR) IN ('BANCA', 'RETAIL')
-- Los datos se agrupan por profesional (ID, apellidos y nombre)
GROUP BY P.ID_PROFESIONAL, P.APPATERNO, P.APMATERNO, P.NOMBRE
-- Los resultados se ordenan por ID del profesional (ascendente)
ORDER BY P.ID_PROFESIONAL ASC;

-- CASO 2
/*
Se crea la tabla REPORTE_MES usando una consulta
*/
CREATE TABLE REPORTE_MES AS
SELECT
    P.ID_PROFESIONAL AS "ID_PROF",
    INITCAP(P.APPATERNO || ' ' || P.APMATERNO || ' ' || P.NOMBRE) AS "NOMBRE_COMPLETO",
    INITCAP(PROF.NOMBRE_PROFESION) AS "NOMBRE_PROFESION",
    INITCAP(C.NOM_COMUNA) AS "NOM_COMUNA",
    COUNT(P.ID_PROFESIONAL) AS "NRO_ASESORIAS",
    SUM(HONORARIO) AS "MONTO_TOTAL_HONORARIOS",
    ROUND(AVG(HONORARIO)) AS "PROMEDIO_HONORARIO",
    MIN(HONORARIO) AS "HONORARIO_MINIMO",
    MAX(HONORARIO) AS "HONORARIO_MAXIMO"
/*
La consulta se realiza desde la tabla PROFESIONAL. Se une a las tablas PROFESION
(usando el ID del profesional), COMUNA (usando el codigo de comuna) y ASESORIA
(usando el ID de profesional)
*/
FROM PROFESIONAL P
    INNER JOIN PROFESION PROF ON P.COD_PROFESION = PROF.COD_PROFESION
    INNER JOIN COMUNA C ON P.COD_COMUNA = C.COD_COMUNA
    INNER JOIN ASESORIA A ON P.ID_PROFESIONAL = A.ID_PROFESIONAL
/*
Solo se consideran profesionales que hayan terminado asesorias en abril del año
pasado (respecto al año de ejecucion del programa).
*/
WHERE (EXTRACT(YEAR FROM A.FIN_ASESORIA) = EXTRACT(YEAR FROM SYSDATE) - 1) AND
        (EXTRACT(MONTH FROM A.FIN_ASESORIA) = 4)
-- Los datos se agrupan por profesional (ID, apellidos y nombre), profesion y comuna
GROUP BY P.ID_PROFESIONAL, P.APPATERNO, P.APMATERNO, P.NOMBRE, PROF.NOMBRE_PROFESION, C.NOM_COMUNA
-- Los datos se ordenan por ID del profesional (ascendente)
ORDER BY P.ID_PROFESIONAL ASC;

-- Visualizacion de tabla REPORTE_MES
SELECT * FROM REPORTE_MES;

-- Eliminacion de tabla REPORTE_MES para reiniciar el caso 2
DROP TABLE REPORTE_MES PURGE;

-- CASO 3

-- Sentencia SELECT para verificar sueldos de profesionales antes y despues del aumento
SELECT
    SUM(A.HONORARIO) AS "HONORARIO", -- Total honorarios por asesorias terminadas en marzo pasado
    P.ID_PROFESIONAL AS "ID_PROFESIONAL", -- ID del profesional
    P.NUMRUN_PROF AS "NUMRUN_PROF", -- RUN del profesional
    P.SUELDO AS "SUELDO" -- Sueldo del profesional
FROM PROFESIONAL P
    -- Se une la tabla PROFESIONAL a ASESORIA usando el ID del profesional
    INNER JOIN ASESORIA A ON P.ID_PROFESIONAL = A.ID_PROFESIONAL
-- Solo se consideran profesionales con asesorias terminadas en marzo del año pasado
WHERE (EXTRACT(MONTH FROM A.FIN_ASESORIA) = 3) AND
    (EXTRACT(YEAR FROM A.FIN_ASESORIA) = EXTRACT(YEAR FROM SYSDATE) - 1)
-- Se agrupan los datos por profesional (ID, RUN y sueldo)
GROUP BY P.ID_PROFESIONAL, P.NUMRUN_PROF, P.SUELDO
-- Se ordenan los resultados por ID del profesional (ascendente)
ORDER BY P.ID_PROFESIONAL ASC;

-- Actualizacion de sueldos segun honorarios por asesorias terminadas en marzo pasado
UPDATE PROFESIONAL P
    SET SUELDO = 
        (CASE
        -- Si suma menos de 1.000.000 en honorarios, el sueldo sube un %10
        WHEN 1000000 > (
            SELECT
                SUM(HONORARIO)
            FROM ASESORIA A
            WHERE A.ID_PROFESIONAL = P.ID_PROFESIONAL
                AND EXTRACT(MONTH FROM FIN_ASESORIA) = 3
                AND EXTRACT(YEAR FROM FIN_ASESORIA) = EXTRACT(YEAR FROM SYSDATE) - 1
            GROUP BY A.ID_PROFESIONAL) THEN ROUND(SUELDO * 1.1)
        -- Si suma 1.000.000 o mas, el sueldo sube un %15
        ELSE ROUND(SUELDO * 1.15)
        END)
    /*
    Solo se modifica el sueldo de profesionales que hayan finalizado asesorias
    en marzo del año anterior (se usa subconsulta)
    */
    WHERE P.ID_PROFESIONAL IN
        (SELECT
            ID_PROFESIONAL
        FROM ASESORIA
        WHERE EXTRACT(MONTH FROM FIN_ASESORIA) = 3 AND
            EXTRACT(YEAR FROM FIN_ASESORIA) = EXTRACT(YEAR FROM SYSDATE) - 1);

-- Commit para confirmar los cambios, se debe usar despues de realizar los
-- cambios y antes de generar el reporte final
COMMIT;