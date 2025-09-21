-- BASE DE DATOS: Sistema de Gestión de Bandas Musicales
--[Ver documentación PDF] https://acrobat.adobe.com/id/urn:aaid:sc:VA6C2:81f2adbe-8477-4e19-9925-e90064db8a07

-- TABLA: Integrantes
CREATE TABLE integrantes (
    id_integrante INT AUTO_INCREMENT PRIMARY KEY NOT NULL UNIQUE,
    nombres VARCHAR(80) NOT NULL,
    apellido VARCHAR(100) NOT NULL,
    DNI INT UNIQUE
);

-- TABLA: Instrumentos
CREATE TABLE instrumentos (
    id_instrumento INT AUTO_INCREMENT PRIMARY KEY NOT NULL UNIQUE,
    nombre_instrumento VARCHAR(100)
);

-- TABLA: Bandas
CREATE TABLE bandas (
    id_bandas INT AUTO_INCREMENT UNIQUE NOT NULL,
    nombre_banda VARCHAR(100) NOT NULL
);
-- TABLA: Canciones
CREATE TABLE canciones (
    id_cancion INT AUTO_INCREMENT NOT NULL UNIQUE PRIMARY KEY,
    nombre_cancion VARCHAR(100) NOT NULL
);

-- TABLA: Repertorios
CREATE TABLE repertorios (
    id_repertorio INT AUTO_INCREMENT NOT NULL UNIQUE PRIMARY KEY,
    nombre_repertorio VARCHAR(50) NOT NULL UNIQUE  
);

CREATE TABLE integrantes_instrumentos (
    id_integrante INT,
    id_instrumento INT,
    PRIMARY KEY (id_integrante, id_instrumento),
    FOREIGN KEY (id_integrante) REFERENCES integrantes(id_integrante),
    FOREIGN KEY (id_instrumento) REFERENCES instrumentos(id_instrumento)
);
CREATE TABLE integrantes_bandas (
    id_integrante INT,
    id_bandas INT,
    PRIMARY KEY (id_integrante, id_bandas),
    FOREIGN KEY (id_integrante) REFERENCES integrantes(id_integrante),
    FOREIGN KEY (id_bandas) REFERENCES bandas(id_bandas)
);

CREATE TABLE canciones_repertorio (
    id_cancion INT,
    id_repertorio INT,
    PRIMARY KEY (id_cancion, id_repertorio),
    FOREIGN KEY (id_cancion) REFERENCES canciones(id_cancion),
    FOREIGN KEY (id_repertorio) REFERENCES repertorios(id_repertorio)
);

CREATE TABLE registro_personas(
	id_registre INT PRIMARY KEY AUTO_INCREMENT UNIQUE,
    nombre VARCHAR(60) NOT NULL,
    DNI INT UNIQUE,
    id_fecha INT
);
CREATE TABLE bandas_repertorio_fechas (
    id_bandas INT,
    id_repertorio INT,
    id_fecha INT,
    PRIMARY KEY (id_bandas, id_repertorio, id_fecha),
    FOREIGN KEY (id_bandas) REFERENCES bandas(id_bandas),
    FOREIGN KEY (id_repertorio) REFERENCES repertorios(id_repertorio),
    FOREIGN KEY (id_fecha) REFERENCES fechas(id_fecha)
    );
CREATE TABLE registro_personas_fechas (
    id_registro INT PRIMARY KEY AUTO_INCREMENT,
    id_registre INT,
    id_fecha INT,
    precio_entrada INT NOT NULL,
    FOREIGN KEY (id_registre) REFERENCES registro_personas(id_registre),
    FOREIGN KEY (id_fecha) REFERENCES fechas(id_fecha)
);
-- TABLA: Fechas
CREATE TABLE fechas (
    id_fecha INT PRIMARY KEY AUTO_INCREMENT,
    fecha_evento DATE NOT NULL
);


-- Vista 1: Qué bandas tocan en ciertas fechas
CREATE VIEW view_bandas_por_fecha AS
SELECT 
    fechas.fecha_evento,
    bandas.nombre_banda
FROM bandas
JOIN bandas_repertorio_fechas 
    ON bandas.id_bandas = bandas_repertorio_fechas.id_bandas
JOIN fechas 
    ON bandas_repertorio_fechas.id_fecha = fechas.id_fecha;

-- Vista 2: Qué repertorio toca cada banda en cierta fecha
CREATE VIEW view_repertorio_por_banda_fecha AS
SELECT 
    fechas.fecha_evento,
    bandas.nombre_banda,
    repertorios.nombre_repertorio
FROM bandas
JOIN bandas_repertorio_fechas 
    ON bandas.id_bandas = bandas_repertorio_fechas.id_bandas
JOIN repertorios 
    ON bandas_repertorio_fechas.id_repertorio = repertorios.id_repertorio
JOIN fechas 
    ON bandas_repertorio_fechas.id_fecha = fechas.id_fecha;

-- Vista 3: Gente que asistió y dinero recaudado por fecha
CREATE VIEW view_asistencia_recaudacion AS
SELECT 
    fechas.fecha_evento,
    COUNT(registro_personas_fechas.id_registro) AS cantidad_asistentes,
    SUM(registro_personas_fechas.precio_entrada) AS total_recaudado
FROM fechas
JOIN registro_personas_fechas 
    ON fechas.id_fecha = registro_personas_fechas.id_fecha
GROUP BY fechas.fecha_evento;

CREATE VIEW view_repertorios_completos AS
SELECT 
    r.id_repertorio,
    r.nombre_repertorio,
    c.id_cancion,
    c.nombre_cancion,
    GROUP_CONCAT(DISTINCT b.nombre_banda ORDER BY b.nombre_banda SEPARATOR ', ') AS bandas_que_lo_tocan
FROM repertorios r
LEFT JOIN canciones_repertorio cr ON r.id_repertorio = cr.id_repertorio
LEFT JOIN canciones c ON cr.id_cancion = c.id_cancion
LEFT JOIN bandas_repertorio_fechas brf ON r.id_repertorio = brf.id_repertorio
LEFT JOIN bandas b ON brf.id_bandas = b.id_bandas
GROUP BY r.id_repertorio, r.nombre_repertorio, c.id_cancion, c.nombre_cancion
ORDER BY r.nombre_repertorio, c.nombre_cancion;

-- View para ver resumen de repertorios con cantidad de canciones
CREATE VIEW view_resumen_repertorios AS
SELECT 
    r.id_repertorio,
    r.nombre_repertorio,
    COUNT(cr.id_cancion) AS cantidad_canciones,
    GROUP_CONCAT(DISTINCT c.nombre_cancion ORDER BY c.nombre_cancion SEPARATOR ' | ') AS lista_canciones
FROM repertorios r
LEFT JOIN canciones_repertorio cr ON r.id_repertorio = cr.id_repertorio
LEFT JOIN canciones c ON cr.id_cancion = c.id_cancion
GROUP BY r.id_repertorio, r.nombre_repertorio
ORDER BY r.nombre_repertorio;----

-- =========================
-- STORED PROCEDURES
-- =========================

/*
Procedimiento 1: Obtener conciertos de una fecha
*/
DELIMITER //
CREATE PROCEDURE ObtenerConciertosPorFecha(IN fecha_consulta DATE)
BEGIN
    SELECT 
        fechas.fecha_evento,
        bandas.nombre_banda,
        repertorios.nombre_repertorio
    FROM bandas
    JOIN bandas_repertorio_fechas 
        ON bandas.id_bandas = bandas_repertorio_fechas.id_bandas
    JOIN repertorios 
        ON bandas_repertorio_fechas.id_repertorio = repertorios.id_repertorio
    JOIN fechas 
        ON bandas_repertorio_fechas.id_fecha = fechas.id_fecha
    WHERE fechas.fecha_evento = fecha_consulta;
END //
DELIMITER ;

/*
Procedimiento 2: Calcular recaudación por fecha
*/
DELIMITER //
CREATE PROCEDURE CalcularRecaudacionPorFecha(IN fecha_consulta DATE)
BEGIN
    SELECT 
        fechas.fecha_evento,
        COUNT(registro_personas_fechas.id_registro) AS cantidad_asistentes,
        SUM(registro_personas_fechas.precio_entrada) AS total_recaudado
    FROM fechas
    JOIN registro_personas_fechas 
        ON fechas.id_fecha = registro_personas_fechas.id_fecha
    WHERE fechas.fecha_evento = fecha_consulta
    GROUP BY fechas.fecha_evento;
END //
DELIMITER ;

/*
Procedimiento 3: Listar integrantes de una banda
*/
DELIMITER //
CREATE PROCEDURE ListarIntegrantesPorBanda(IN banda_id INT)
BEGIN
    SELECT 
        bandas.nombre_banda,
        integrantes.nombres,
        integrantes.apellido
    FROM integrantes
    JOIN integrantes_bandas 
        ON integrantes.id_integrante = integrantes_bandas.id_integrante
    JOIN bandas 
        ON integrantes_bandas.id_bandas = bandas.id_bandas
    WHERE bandas.id_bandas = banda_id;
END //
DELIMITER ;

DELIMITER //
CREATE TRIGGER trigger_validar_dni_registro
BEFORE INSERT ON registro_personas
FOR EACH ROW
BEGIN
    IF NEW.DNI IS NULL OR NEW.DNI = '' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'No se puede registrar una persona sin DNI válido.';
    END IF;
END //
DELIMITER ;

DELIMITER //
CREATE TRIGGER trigger_validar_precio_entrada
BEFORE INSERT ON registro_personas_fechas
FOR EACH ROW
BEGIN
    IF NEW.precio_entrada < 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'El precio de la entrada no puede ser negativo';
    END IF;
END //
DELIMITER ;

-- FUNCIÓN 1: Verificar si un DNI ya existe en registro_personas
DELIMITER //
CREATE FUNCTION existe_dni(dni_param INT) 
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE resultado INT;
    
    SELECT COUNT(*) INTO resultado 
    FROM registro_personas 
    WHERE DNI = dni_param;
    
    RETURN resultado;
END //
DELIMITER ;

-- FUNCIÓN 2: Contar cuántas bandas tocan en una fecha específica
DELIMITER //
CREATE FUNCTION contar_bandas_fecha(fecha_param DATE) 
RETURNS INT
READS SQL DATA
BEGIN
    DECLARE total_bandas INT;
    
    SELECT COUNT(*) INTO total_bandas
    FROM bandas_repertorio_fechas brf
    JOIN fechas f ON brf.id_fecha = f.id_fecha
    WHERE f.fecha_evento = fecha_param;
    
    RETURN total_bandas;
END //
DELIMITER ;