-- EduMatch App - Base de datos
-- Curso: 1ASI0400 Base de Datos | NRC 8983 | UPC 2026-10
-- Motor: Microsoft SQL Server

-- ======================================================================
-- Creación de tablas (DDL) y carga de datos (DML)
-- ======================================================================

-- Creación de la base de datos. Crea la base de datos EduMatchDB y la selecciona para trabajar
-- sobre ella.
CREATE DATABASE EduMatchDB;
GO
USE EduMatchDB;
GO

-- Tabla Usuario. Guarda los datos de acceso de todas las personas de la plataforma. El correo no
-- se puede repetir y el rol solo admite Estudiante, Tutor, Apoderado o Admin.
CREATE TABLE Usuario (
    id_usuario INT IDENTITY(1,1) PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    correo VARCHAR(100) NOT NULL UNIQUE,
    contrasena VARCHAR(255) NOT NULL,
    rol VARCHAR(20) NOT NULL CHECK (rol IN ('Estudiante', 'Tutor', 'Apoderado', 'Admin')),
    fecha_registro DATETIME NOT NULL DEFAULT GETDATE()
);

-- Tabla Estudiante. Amplía al usuario con su universidad y su ciclo, que debe estar entre 1 y 12.
-- Cada usuario puede tener como máximo un perfil de estudiante.
CREATE TABLE Estudiante (
    id_estudiante INT IDENTITY(1,1) PRIMARY KEY,
    id_usuario INT NOT NULL UNIQUE FOREIGN KEY REFERENCES Usuario(id_usuario),
    universidad VARCHAR(100) NOT NULL,
    ciclo_actual INT NOT NULL CHECK (ciclo_actual BETWEEN 1 AND 12)
);

-- Tabla Tutor. Amplía al usuario con su tarifa por hora, que debe ser mayor que cero, y una
-- biografía opcional. Cada usuario puede tener como máximo un perfil de tutor.
CREATE TABLE Tutor (
    id_tutor INT IDENTITY(1,1) PRIMARY KEY,
    id_usuario INT NOT NULL UNIQUE FOREIGN KEY REFERENCES Usuario(id_usuario),
    tarifa_hora DECIMAL(10,2) NOT NULL CHECK (tarifa_hora > 0),
    biografia VARCHAR(500) NULL
);

-- Tabla Curso. Catálogo de cursos con su nombre y su área académica.
CREATE TABLE Curso (
    id_curso INT IDENTITY(1,1) PRIMARY KEY,
    nombre_curso VARCHAR(100) NOT NULL,
    area_academica VARCHAR(50) NOT NULL
);

-- Tabla Sesion_Tutoria. Une a un estudiante, un tutor y un curso en una fecha y hora. El estado
-- empieza en Pendiente y solo puede cambiar a Confirmada, Completada o Cancelada.
CREATE TABLE Sesion_Tutoria (
    id_sesion INT IDENTITY(1,1) PRIMARY KEY,
    id_estudiante INT NOT NULL FOREIGN KEY REFERENCES Estudiante(id_estudiante),
    id_tutor INT NOT NULL FOREIGN KEY REFERENCES Tutor(id_tutor),
    id_curso INT NOT NULL FOREIGN KEY REFERENCES Curso(id_curso),
    fecha_hora DATETIME NOT NULL,
    estado VARCHAR(20) NOT NULL DEFAULT 'Pendiente' CHECK (estado IN ('Pendiente', 'Confirmada', 'Completada', 'Cancelada'))
);

-- Tabla Pago. Cada sesión tiene como máximo un pago. El monto debe ser positivo, se acepta
-- Tarjeta, Yape, Plin o Transferencia, y el estado indica si el dinero está Retenido, Liberado o
-- Reembolsado.
CREATE TABLE Pago (
    id_pago INT IDENTITY(1,1) PRIMARY KEY,
    id_sesion INT NOT NULL UNIQUE FOREIGN KEY REFERENCES Sesion_Tutoria(id_sesion),
    monto DECIMAL(10,2) NOT NULL CHECK (monto > 0),
    metodo_pago VARCHAR(30) NOT NULL CHECK (metodo_pago IN ('Tarjeta', 'Yape', 'Plin', 'Transferencia')),
    fecha_pago DATETIME NOT NULL DEFAULT GETDATE(),
    estado_pago VARCHAR(20) NOT NULL CHECK (estado_pago IN ('Retenido', 'Liberado', 'Reembolsado'))
);

-- Tabla Resena. Guarda una sola reseña por sesión, con una puntuación de 1 a 5 y un comentario
-- opcional.
CREATE TABLE Resena (
    id_resena INT IDENTITY(1,1) PRIMARY KEY,
    id_sesion INT NOT NULL UNIQUE FOREIGN KEY REFERENCES Sesion_Tutoria(id_sesion),
    puntuacion INT NOT NULL CHECK (puntuacion BETWEEN 1 AND 5),
    comentario VARCHAR(300) NULL,
    fecha_resena DATETIME NOT NULL DEFAULT GETDATE()
);

-- Tabla Disponibilidad. Guarda los bloques horarios semanales de cada tutor. La hora de fin debe
-- ser posterior a la de inicio.
CREATE TABLE Disponibilidad (
    id_disponibilidad INT IDENTITY(1,1) PRIMARY KEY,
    id_tutor INT NOT NULL FOREIGN KEY REFERENCES Tutor(id_tutor),
    dia_semana VARCHAR(15) NOT NULL CHECK (dia_semana IN ('Lunes', 'Martes', 'Miercoles', 'Jueves', 'Viernes', 'Sabado', 'Domingo')),
    hora_inicio TIME NOT NULL,
    hora_fin TIME NOT NULL,
    CONSTRAINT CK_Horario_Valido CHECK (hora_fin > hora_inicio)
);

-- Tabla Especialidad_Tutor. Relaciona a cada tutor con los cursos que dicta. Un tutor no puede
-- registrar dos veces el mismo curso.
CREATE TABLE Especialidad_Tutor (
    id_especialidad INT IDENTITY(1,1) PRIMARY KEY,
    id_tutor INT NOT NULL FOREIGN KEY REFERENCES Tutor(id_tutor),
    id_curso INT NOT NULL FOREIGN KEY REFERENCES Curso(id_curso),
    CONSTRAINT UQ_Tutor_Curso UNIQUE (id_tutor, id_curso)
);

-- Tabla Material_Estudio. Guarda los materiales de estudio de cada curso con su título y su
-- enlace.
CREATE TABLE Material_Estudio (
    id_material INT IDENTITY(1,1) PRIMARY KEY,
    id_curso INT NOT NULL FOREIGN KEY REFERENCES Curso(id_curso),
    titulo VARCHAR(150) NOT NULL,
    url_archivo VARCHAR(300) NOT NULL
);

-- Tabla Auditoria_Pagos. Aquí el trigger guarda cada cambio de estado de un pago, con el monto,
-- la fecha y el usuario de base de datos que hizo el cambio.
CREATE TABLE Auditoria_Pagos (
    id_auditoria INT IDENTITY(1,1) PRIMARY KEY,
    id_pago INT NOT NULL,
    id_sesion INT NOT NULL,
    estado_anterior VARCHAR(20),
    estado_nuevo VARCHAR(20),
    monto DECIMAL(10,2),
    fecha_cambio DATETIME NOT NULL DEFAULT GETDATE(),
    usuario_bd VARCHAR(100) NOT NULL DEFAULT SYSTEM_USER
);
GO

-- Carga de usuarios. Registra 7 usuarios: 4 estudiantes (Mateo Vargas, Camila Mendoza, Diego
-- Quispe y Valeria Paredes) y 3 tutores (Renzo Salazar, Sofía Castro y Andrés Huamán).
INSERT INTO Usuario (nombre, correo, contrasena, rol) VALUES
('Mateo Vargas', 'mateo.vargas@upc.edu.pe', 'hash_sha256_01', 'Estudiante'),
('Camila Mendoza', 'camila.mendoza@upc.edu.pe', 'hash_sha256_02', 'Estudiante'),
('Diego Quispe', 'diego.quispe@upc.edu.pe', 'hash_sha256_03', 'Estudiante'),
('Valeria Paredes', 'valeria.paredes@upc.edu.pe', 'hash_sha256_04', 'Estudiante'),
('Renzo Salazar', 'renzo.salazar@upc.edu.pe', 'hash_sha256_05', 'Tutor'),
('Sofía Castro', 'sofia.castro@upc.edu.pe', 'hash_sha256_06', 'Tutor'),
('Andrés Huamán', 'andres.huaman@upc.edu.pe', 'hash_sha256_07', 'Tutor');

-- Carga de estudiantes. Crea el perfil académico de los 4 estudiantes: tres de la UPC y uno de la
-- PUCP, entre el primer y el cuarto ciclo.
INSERT INTO Estudiante (id_usuario, universidad, ciclo_actual) VALUES
(1, 'UPC', 3),
(2, 'UPC', 2),
(3, 'PUCP', 4),
(4, 'UPC', 1);

-- Carga de tutores. Crea el perfil de los 3 tutores con su tarifa por hora, de S/ 30 a S/ 40, y
-- su biografía.
INSERT INTO Tutor (id_usuario, tarifa_hora, biografia) VALUES
(5, 35.00, 'Estudiante de 8vo ciclo de Ing. de Software. Especialista en POO y Estructuras de Datos.'),
(6, 40.00, 'Egresada de Ing. Civil con tercio superior. 3 años enseñando Cálculo y Física.'),
(7, 30.00, 'Estudiante de 9no ciclo de Ciencias de la Computación. Monitor de Algoritmos y Base de Datos.');

-- Carga de cursos. Registra 5 cursos: Cálculo II, Física I, Programación Orientada a Objetos,
-- Estructuras de Datos y Algoritmos, y Diseño de Base de Datos.
INSERT INTO Curso (nombre_curso, area_academica) VALUES
('Cálculo II', 'Ciencias Básicas'),
('Física I', 'Ciencias Básicas'),
('Programación Orientada a Objetos', 'Ingeniería de Software'),
('Estructuras de Datos y Algoritmos', 'Ciencias de la Computación'),
('Diseño de Base de Datos', 'Ingeniería de Software');

-- Carga de especialidades. Asigna a cada tutor los cursos que dicta: Renzo Salazar dicta 3
-- cursos, Sofía Castro 2 y Andrés Huamán 2.
INSERT INTO Especialidad_Tutor (id_tutor, id_curso) VALUES
(1, 3), (1, 4), (1, 5),
(2, 1), (2, 2),
(3, 4), (3, 5);

-- Carga de disponibilidad. Registra 5 bloques horarios: Renzo Salazar los lunes y miércoles,
-- Sofía Castro los martes y sábados, y Andrés Huamán los jueves.
INSERT INTO Disponibilidad (id_tutor, dia_semana, hora_inicio, hora_fin) VALUES
(1, 'Lunes', '18:00', '21:00'),
(1, 'Miercoles', '19:00', '22:00'),
(2, 'Martes', '16:00', '20:00'),
(2, 'Sabado', '09:00', '13:00'),
(3, 'Jueves', '17:00', '21:00');

-- Carga de materiales. Registra 3 materiales de estudio para Cálculo II, Programación Orientada a
-- Objetos y Diseño de Base de Datos.
INSERT INTO Material_Estudio (id_curso, titulo, url_archivo) VALUES
(1, 'Guía Resuelta Integrales Múltiples 2026-1', 'https://cdn.edumatch.pe/docs/calc2_guia1.pdf'),
(3, 'Patrones de Diseño en C# y Java - Ejemplos', 'https://cdn.edumatch.pe/docs/poo_patrones.pdf'),
(5, 'Normalización hasta 3FN y SQL Server', 'https://cdn.edumatch.pe/docs/bd_3fn.pdf');

-- Carga de sesiones. Registra 6 sesiones de tutoría: 4 completadas en octubre, 1 pendiente y 1
-- confirmada en noviembre.
INSERT INTO Sesion_Tutoria (id_estudiante, id_tutor, id_curso, fecha_hora, estado) VALUES
(1, 1, 3, '2026-10-10 18:00:00', 'Completada'),
(2, 2, 1, '2026-10-12 16:00:00', 'Completada'),
(3, 3, 5, '2026-10-15 17:00:00', 'Completada'),
(1, 2, 2, '2026-10-18 10:00:00', 'Completada'),
(4, 1, 4, '2026-11-22 19:00:00', 'Pendiente'),
(2, 3, 5, '2026-11-23 18:00:00', 'Confirmada');

-- Carga de pagos. Registra el pago de cada sesión: los 4 pagos de sesiones completadas ya se
-- liberaron al tutor y los 2 de sesiones futuras siguen retenidos.
INSERT INTO Pago (id_sesion, monto, metodo_pago, fecha_pago, estado_pago) VALUES
(1, 35.00, 'Yape', '2026-10-10 17:30:00', 'Liberado'),
(2, 40.00, 'Tarjeta', '2026-10-12 15:00:00', 'Liberado'),
(3, 30.00, 'Plin', '2026-10-15 16:15:00', 'Liberado'),
(4, 40.00, 'Yape', '2026-10-18 09:00:00', 'Liberado'),
(5, 35.00, 'Tarjeta', '2026-11-20 12:00:00', 'Retenido'),
(6, 30.00, 'Plin', '2026-11-21 10:00:00', 'Retenido');

-- Carga de reseñas. Registra 4 reseñas de las sesiones completadas, con puntuaciones de 4 y 5.
INSERT INTO Resena (id_sesion, puntuacion, comentario, fecha_resena) VALUES
(1, 5, 'Excelente explicación de herencia y polimorfismo.', '2026-10-10 19:10:00'),
(2, 5, 'Muy paciente, logré aprobar mi PC2 de Cálculo.', '2026-10-12 17:05:00'),
(3, 4, 'Buen dominio de SQL Server y consultas complejas.', '2026-10-15 18:15:00'),
(4, 5, 'Resolvió todos mis ejercicios de dinámica.', '2026-10-18 11:20:00');
GO
