-- EduMatch App - Base de datos
-- Curso: 1ASI0400 Base de Datos | NRC 8983 | UPC 2026-10
-- Motor: Microsoft SQL Server
-- Ejecutar después de 01_sql_ddl_dml_edumatch.sql

-- ======================================================================
-- Procedimientos almacenados, trigger y consultas
-- ======================================================================

-- Consulta 1.1: Reporte de tutores destacados. Procedimiento almacenado que lista a los tutores
-- con al menos el número de sesiones indicado, completadas y pagadas, cuyo promedio de
-- calificación supera el promedio general. Muestra la tarifa, el total de sesiones, el promedio y
-- los ingresos. Si el parámetro es menor que 1, devuelve un error controlado.
USE EduMatchDB;
GO

CREATE OR ALTER PROCEDURE sp_ReporteTutoresDestacados
    @MinSesiones INT = 1
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        IF @MinSesiones < 1
            THROW 50001, 'El número mínimo de sesiones debe ser mayor o igual a 1.', 1;

        SELECT
            t.id_tutor,
            u.nombre AS nombre_tutor,
            t.tarifa_hora,
            COUNT(s.id_sesion) AS total_sesiones_completadas,
            CAST(AVG(CAST(r.puntuacion AS DECIMAL(10,2))) AS DECIMAL(10,2)) AS promedio_calificacion,
            SUM(p.monto) AS ingresos_generados
        FROM Tutor t
        INNER JOIN Usuario u ON t.id_usuario = u.id_usuario
        INNER JOIN Sesion_Tutoria s ON t.id_tutor = s.id_tutor
        INNER JOIN Resena r ON s.id_sesion = r.id_sesion
        INNER JOIN Pago p ON s.id_sesion = p.id_sesion
        WHERE s.estado = 'Completada'
          AND p.estado_pago = 'Liberado'
        GROUP BY t.id_tutor, u.nombre, t.tarifa_hora
        HAVING COUNT(s.id_sesion) >= @MinSesiones
           AND AVG(CAST(r.puntuacion AS DECIMAL(10,2))) >= (
               SELECT AVG(CAST(puntuacion AS DECIMAL(10,2))) FROM Resena
           )
        ORDER BY promedio_calificacion DESC, ingresos_generados DESC;
    END TRY
    BEGIN CATCH
        SELECT ERROR_NUMBER() AS ErrorNumero, ERROR_MESSAGE() AS ErrorMensaje;
    END CATCH
END;
GO

-- Consulta 1.2: Auditoría de ingresos por tutor. Procedimiento almacenado que recorre a cada
-- tutor con un cursor, suma lo liberado y lo retenido, y lo clasifica como Tutor Top (S/ 70 o más
-- liberados), Tutor Activo o Sin Ingresos Liberados. Si ocurre un error, cierra el cursor antes
-- de terminar.
CREATE OR ALTER PROCEDURE sp_ReporteAuditoriaIngresosTutores
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @id_tutor INT,
            @nombre_tutor VARCHAR(100),
            @total_liberado DECIMAL(10,2),
            @total_retenido DECIMAL(10,2),
            @clasificacion VARCHAR(30);

    DECLARE cur_tutores CURSOR FOR
        SELECT t.id_tutor, u.nombre
        FROM Tutor t
        INNER JOIN Usuario u ON t.id_usuario = u.id_usuario;

    BEGIN TRY
        OPEN cur_tutores;
        FETCH NEXT FROM cur_tutores INTO @id_tutor, @nombre_tutor;

        PRINT '=== REPORTE DE AUDITORÍA FINANCIERA POR TUTOR ===';

        WHILE @@FETCH_STATUS = 0
        BEGIN
            SELECT @total_liberado = ISNULL(SUM(p.monto), 0)
            FROM Pago p
            INNER JOIN Sesion_Tutoria s ON p.id_sesion = s.id_sesion
            WHERE s.id_tutor = @id_tutor AND p.estado_pago = 'Liberado';

            SELECT @total_retenido = ISNULL(SUM(p.monto), 0)
            FROM Pago p
            INNER JOIN Sesion_Tutoria s ON p.id_sesion = s.id_sesion
            WHERE s.id_tutor = @id_tutor AND p.estado_pago = 'Retenido';

            IF @total_liberado >= 70.00
                SET @clasificacion = 'Tutor Top (Alto Rendimiento)';
            ELSE IF @total_liberado > 0
                SET @clasificacion = 'Tutor Activo';
            ELSE
                SET @clasificacion = 'Sin Ingresos Liberados';

            PRINT 'Tutor ID: ' + CAST(@id_tutor AS VARCHAR(10)) +
                  ' | Nombre: ' + @nombre_tutor +
                  ' | Liberado: S/ ' + CAST(@total_liberado AS VARCHAR(15)) +
                  ' | Retenido: S/ ' + CAST(@total_retenido AS VARCHAR(15)) +
                  ' | Nivel: ' + @clasificacion;

            FETCH NEXT FROM cur_tutores INTO @id_tutor, @nombre_tutor;
        END

        CLOSE cur_tutores;
        DEALLOCATE cur_tutores;
    END TRY
    BEGIN CATCH
        IF CURSOR_STATUS('global', 'cur_tutores') >= 0
        BEGIN
            CLOSE cur_tutores;
            DEALLOCATE cur_tutores;
        END
        SELECT ERROR_NUMBER() AS ErrorNumero, ERROR_MESSAGE() AS ErrorMensaje;
    END CATCH
END;
GO

-- Consulta 1.3: Trigger de control y auditoría de pagos. Se ejecuta cada vez que se actualiza un
-- pago: impide liberar el dinero de una sesión cancelada y guarda en Auditoria_Pagos cada cambio
-- de estado junto con el monto.
CREATE OR ALTER TRIGGER trg_AuditoriaControlPagos
ON Pago
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF UPDATE(estado_pago)
    BEGIN
        IF EXISTS (
            SELECT 1
            FROM inserted i
            INNER JOIN Sesion_Tutoria s ON i.id_sesion = s.id_sesion
            WHERE i.estado_pago = 'Liberado' AND s.estado = 'Cancelada'
        )
        BEGIN
            RAISERROR('Error de control: No se puede liberar el pago de una sesión cancelada.', 16, 1);
            ROLLBACK TRANSACTION;
            RETURN;
        END

        INSERT INTO Auditoria_Pagos (id_pago, id_sesion, estado_anterior, estado_nuevo, monto)
        SELECT
            i.id_pago,
            i.id_sesion,
            d.estado_pago,
            i.estado_pago,
            i.monto
        FROM inserted i
        INNER JOIN deleted d ON i.id_pago = d.id_pago
        WHERE i.estado_pago <> d.estado_pago;
    END
END;
GO

-- Consulta 2.1: Registrar un nuevo estudiante. Inserta el usuario y su perfil académico dentro de
-- una transacción; si falla un paso, no se guarda ninguno.
BEGIN TRY
    BEGIN TRANSACTION;

    INSERT INTO Usuario (nombre, correo, contrasena, rol)
    VALUES ('Lucía Ramos', 'lucia.ramos@upc.edu.pe', 'hash_sha256_08', 'Estudiante');

    INSERT INTO Estudiante (id_usuario, universidad, ciclo_actual)
    VALUES (SCOPE_IDENTITY(), 'UPC', 2);

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    SELECT ERROR_NUMBER() AS ErrorNumero, ERROR_MESSAGE() AS ErrorMensaje;
END CATCH;
GO

-- Consulta 2.2: Registrar un nuevo tutor (docente) con especialidad y disponibilidad. Crea el
-- usuario con rol Tutor, su perfil con tarifa por hora, el curso que dicta y su horario semanal.
BEGIN TRY
    BEGIN TRANSACTION;
    DECLARE @id_usuario INT, @id_tutor INT;

    INSERT INTO Usuario (nombre, correo, contrasena, rol)
    VALUES ('Gabriela Torres', 'gabriela.torres@upc.edu.pe',
            'hash_sha256_09', 'Tutor');
    SET @id_usuario = SCOPE_IDENTITY();

    INSERT INTO Tutor (id_usuario, tarifa_hora, biografia)
    VALUES (@id_usuario, 38.00,
            'Estudiante de 10mo ciclo de Ing. Civil. Especialista en Física I.');
    SET @id_tutor = SCOPE_IDENTITY();

    INSERT INTO Especialidad_Tutor (id_tutor, id_curso)
    SELECT @id_tutor, id_curso FROM Curso WHERE nombre_curso = 'Física I';

    INSERT INTO Disponibilidad (id_tutor, dia_semana, hora_inicio, hora_fin)
    VALUES (@id_tutor, 'Martes', '18:00', '21:00'),
           (@id_tutor, 'Viernes', '15:00', '18:00');

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    SELECT ERROR_NUMBER() AS ErrorNumero, ERROR_MESSAGE() AS ErrorMensaje;
END CATCH;
GO

-- Consulta 2.3: Registrar un curso y su material de estudio. Agrega una asignatura al catálogo y
-- le asocia una guía para el repositorio de materiales (RF07).
DECLARE @id_curso INT;

INSERT INTO Curso (nombre_curso, area_academica)
VALUES ('Matemática Discreta', 'Ciencias de la Computación');
SET @id_curso = SCOPE_IDENTITY();

INSERT INTO Material_Estudio (id_curso, titulo, url_archivo)
VALUES (@id_curso, 'Guía de Grafos y Árboles 2026-2',
        'https://cdn.edumatch.pe/docs/discreta_grafos.pdf');
GO

-- Consulta 2.4: Agendar una sesión de tutoría. Antes de agendar, valida que el tutor dicte el
-- curso solicitado; si no, lanza un error controlado.
DECLARE @id_estudiante INT = 2, @id_tutor INT = 1, @id_curso INT = 5;

BEGIN TRY
    IF NOT EXISTS (SELECT 1 FROM Especialidad_Tutor
                   WHERE id_tutor = @id_tutor AND id_curso = @id_curso)
        THROW 50002, 'El tutor no dicta el curso solicitado.', 1;

    INSERT INTO Sesion_Tutoria (id_estudiante, id_tutor, id_curso, fecha_hora, estado)
    VALUES (@id_estudiante, @id_tutor, @id_curso, '2026-11-30 18:00:00', 'Pendiente');
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS ErrorNumero, ERROR_MESSAGE() AS ErrorMensaje;
END CATCH;
GO

-- Consulta 2.5: Registrar el pago en custodia (escrow). El monto se calcula con la tarifa del
-- tutor y queda Retenido hasta que la sesión se complete (RF05).
DECLARE @id_sesion INT = (SELECT MAX(id_sesion) FROM Sesion_Tutoria);

INSERT INTO Pago (id_sesion, monto, metodo_pago, estado_pago)
SELECT s.id_sesion, t.tarifa_hora, 'Yape', 'Retenido'
FROM Sesion_Tutoria s
INNER JOIN Tutor t ON s.id_tutor = t.id_tutor
WHERE s.id_sesion = @id_sesion;

UPDATE Sesion_Tutoria SET estado = 'Confirmada' WHERE id_sesion = @id_sesion;
GO

-- Consulta 2.6: Completar la sesión y liberar el pago al tutor. Ambos cambios van en una
-- transacción ACID; el trigger trg_AuditoriaControlPagos registra el cambio de estado.
DECLARE @id_sesion INT = 6;

BEGIN TRY
    BEGIN TRANSACTION;

    UPDATE Sesion_Tutoria SET estado = 'Completada'
    WHERE id_sesion = @id_sesion AND estado = 'Confirmada';

    IF @@ROWCOUNT = 0
        THROW 50003, 'Solo se pueden completar sesiones confirmadas.', 1;

    UPDATE Pago SET estado_pago = 'Liberado'
    WHERE id_sesion = @id_sesion AND estado_pago = 'Retenido';

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    SELECT ERROR_NUMBER() AS ErrorNumero, ERROR_MESSAGE() AS ErrorMensaje;
END CATCH;
GO

-- Consulta 2.7: Registrar una reseña (comentario) del estudiante. Solo se permite calificar
-- sesiones completadas y una sola vez por sesión (RF06).
DECLARE @id_sesion INT = 6;

IF EXISTS (SELECT 1 FROM Sesion_Tutoria
           WHERE id_sesion = @id_sesion AND estado = 'Completada')
   AND NOT EXISTS (SELECT 1 FROM Resena WHERE id_sesion = @id_sesion)
    INSERT INTO Resena (id_sesion, puntuacion, comentario)
    VALUES (@id_sesion, 5, 'Explicó la normalización con ejemplos muy claros.');
ELSE
    PRINT 'La sesión no está completada o ya tiene una reseña.';
GO

-- Consulta 2.8: Buscar tutores por curso con tarifa y calificación promedio. Atiende la búsqueda
-- y filtrado de tutores (RF03); LEFT JOIN incluye a tutores aún sin reseñas.
DECLARE @curso VARCHAR(100) = 'Diseño de Base de Datos',
        @tarifa_max DECIMAL(10,2) = 40.00;

SELECT u.nombre AS tutor,
       t.tarifa_hora,
       COUNT(r.id_resena) AS total_resenas,
       ISNULL(CAST(AVG(CAST(r.puntuacion AS DECIMAL(10,2)))
                   AS DECIMAL(10,2)), 0) AS promedio
FROM Tutor t
INNER JOIN Usuario u ON t.id_usuario = u.id_usuario
INNER JOIN Especialidad_Tutor et ON t.id_tutor = et.id_tutor
INNER JOIN Curso c ON et.id_curso = c.id_curso
LEFT JOIN Sesion_Tutoria s ON s.id_tutor = t.id_tutor
LEFT JOIN Resena r ON r.id_sesion = s.id_sesion
WHERE c.nombre_curso = @curso AND t.tarifa_hora <= @tarifa_max
GROUP BY u.nombre, t.tarifa_hora
ORDER BY promedio DESC, t.tarifa_hora ASC;
GO

-- Consulta 2.9: Consultar la disponibilidad semanal de un tutor. Muestra los bloques libres del
-- tutor ordenados por día de la semana (RF04).
SELECT u.nombre AS tutor, d.dia_semana, d.hora_inicio, d.hora_fin
FROM Disponibilidad d
INNER JOIN Tutor t ON d.id_tutor = t.id_tutor
INNER JOIN Usuario u ON t.id_usuario = u.id_usuario
WHERE t.id_tutor = 1
ORDER BY CASE d.dia_semana
            WHEN 'Lunes' THEN 1 WHEN 'Martes' THEN 2 WHEN 'Miercoles' THEN 3
            WHEN 'Jueves' THEN 4 WHEN 'Viernes' THEN 5 WHEN 'Sabado' THEN 6 ELSE 7
         END, d.hora_inicio;
GO

-- Consulta 2.10: Historial de sesiones y pagos de un estudiante. Lista cada sesión con su curso,
-- tutor, estado y monto; LEFT JOIN muestra también sesiones sin pago.
SELECT s.id_sesion, c.nombre_curso, ut.nombre AS tutor, s.fecha_hora,
       s.estado, p.monto, p.metodo_pago, p.estado_pago
FROM Sesion_Tutoria s
INNER JOIN Estudiante e ON s.id_estudiante = e.id_estudiante
INNER JOIN Usuario ue ON e.id_usuario = ue.id_usuario
INNER JOIN Tutor t ON s.id_tutor = t.id_tutor
INNER JOIN Usuario ut ON t.id_usuario = ut.id_usuario
INNER JOIN Curso c ON s.id_curso = c.id_curso
LEFT JOIN Pago p ON p.id_sesion = s.id_sesion
WHERE ue.correo = 'mateo.vargas@upc.edu.pe'
ORDER BY s.fecha_hora DESC;
GO

-- Consulta 2.11: Comentarios recibidos por un tutor. Muestra las reseñas con el nombre del
-- estudiante y el curso, de la más reciente a la más antigua.
SELECT ue.nombre AS estudiante, c.nombre_curso, r.puntuacion,
       r.comentario, r.fecha_resena
FROM Resena r
INNER JOIN Sesion_Tutoria s ON r.id_sesion = s.id_sesion
INNER JOIN Estudiante e ON s.id_estudiante = e.id_estudiante
INNER JOIN Usuario ue ON e.id_usuario = ue.id_usuario
INNER JOIN Curso c ON s.id_curso = c.id_curso
WHERE s.id_tutor = 2
ORDER BY r.fecha_resena DESC;
GO

-- Consulta 2.12: Actualizar la tarifa y biografía de un tutor. Valida que la nueva tarifa sea
-- positiva antes de actualizar el perfil.
DECLARE @id_tutor INT = 3, @nueva_tarifa DECIMAL(10,2) = 32.50;

IF @nueva_tarifa > 0
    UPDATE Tutor
    SET tarifa_hora = @nueva_tarifa,
        biografia = 'Monitor de Algoritmos y Base de Datos. Tutorías tipo examen.'
    WHERE id_tutor = @id_tutor;
ELSE
    PRINT 'La tarifa debe ser mayor que cero.';
GO

-- Consulta 2.13: Cancelar una sesión y reembolsar el pago. Cancela la sesión pendiente y devuelve
-- el dinero retenido; el trigger audita el cambio a Reembolsado.
DECLARE @id_sesion INT = 5;

BEGIN TRY
    BEGIN TRANSACTION;

    UPDATE Sesion_Tutoria SET estado = 'Cancelada'
    WHERE id_sesion = @id_sesion AND estado IN ('Pendiente', 'Confirmada');

    UPDATE Pago SET estado_pago = 'Reembolsado'
    WHERE id_sesion = @id_sesion AND estado_pago = 'Retenido';

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    SELECT ERROR_NUMBER() AS ErrorNumero, ERROR_MESSAGE() AS ErrorMensaje;
END CATCH;
GO

-- Consulta 2.14: Eliminar un bloque de disponibilidad y un material desactualizado. Elimina
-- registros que no tienen dependencias; las tablas padre se protegen con las llaves foráneas.
DELETE FROM Disponibilidad
WHERE id_tutor = 2 AND dia_semana = 'Sabado';

DELETE FROM Material_Estudio
WHERE titulo = 'Guía Resuelta Integrales Múltiples 2026-1';
GO

-- Consulta 2.15: Vista de resumen de tutores. Crea una vista reutilizable con sesiones
-- completadas, promedio de calificación e ingresos liberados.
GO
CREATE OR ALTER VIEW vw_ResumenTutores AS
SELECT t.id_tutor,
       u.nombre AS tutor,
       t.tarifa_hora,
       COUNT(DISTINCT CASE WHEN s.estado = 'Completada'
                           THEN s.id_sesion END) AS sesiones_completadas,
       CAST(AVG(CAST(r.puntuacion AS DECIMAL(10,2))) AS DECIMAL(10,2)) AS promedio,
       ISNULL(SUM(CASE WHEN p.estado_pago = 'Liberado'
                       THEN p.monto END), 0) AS ingresos_liberados
FROM Tutor t
INNER JOIN Usuario u ON t.id_usuario = u.id_usuario
LEFT JOIN Sesion_Tutoria s ON s.id_tutor = t.id_tutor
LEFT JOIN Resena r ON r.id_sesion = s.id_sesion
LEFT JOIN Pago p ON p.id_sesion = s.id_sesion
GROUP BY t.id_tutor, u.nombre, t.tarifa_hora;
GO

SELECT * FROM vw_ResumenTutores ORDER BY ingresos_liberados DESC;
GO

-- Consulta 2.16: Historial de auditoría de pagos. Consulta los cambios de estado registrados por
-- el trigger, con el curso y la fecha del cambio.
SELECT a.id_auditoria, a.id_pago, c.nombre_curso, a.estado_anterior, a.estado_nuevo,
       a.monto, a.fecha_cambio, a.usuario_bd
FROM Auditoria_Pagos a
INNER JOIN Sesion_Tutoria s ON a.id_sesion = s.id_sesion
INNER JOIN Curso c ON s.id_curso = c.id_curso
ORDER BY a.fecha_cambio DESC;
GO
