// EduMatch App - Base de datos
// Curso: 1ASI0400 Base de Datos | NRC 8983 | UPC 2026-10
// Motor: MongoDB (ejecutar en MongoDB for VS Code o mongosh)

// ======================================================================
// Creación de colecciones con validación JSON Schema
// ======================================================================

// Colección usuarios. Crea la colección con su validación JSON Schema. Exige id_usuario_sql,
// nombre, correo, rol y fecha_registro; revisa el formato del correo, que el ciclo esté entre 1 y
// 12, que la tarifa sea al menos 1 y que rol y dia_semana usen solo los valores permitidos. Las
// disponibilidades y las insignias se guardan como arrays de documentos.
use('edumatch');
db.createCollection("usuarios", {
    "capped": false,
    "validator": {
        "$jsonSchema": {
            "bsonType": "object",
            "title": "usuarios",
            "required": ["id_usuario_sql", "nombre", "correo", "rol", "fecha_registro"],
            "properties": {
                "_id": {
                    "bsonType": "objectId"
                },
                "id_usuario_sql": {
                    "bsonType": "number"
                },
                "nombre": {
                    "bsonType": "string"
                },
                "correo": {
                    "bsonType": "string", "pattern": "^[^@]+@[^@]+\\.[a-z]+$"
                },
                "rol": {
                    "bsonType": "string",
                    "enum": [
                        "Estudiante",
                        "Tutor",
                        "Apoderado",
                        "Admin"
                    ]
                },
                "universidad": {
                    "bsonType": "string"
                },
                "ciclo_actual": {
                    "bsonType": "number", "minimum": 1, "maximum": 12
                },
                "tarifa_hora": {
                    "bsonType": "number", "minimum": 1
                },
                "disponibilidades": {
                    "bsonType": "array",
                    "additionalItems": true,
                    "items": {
                        "bsonType": "object",
                        "properties": {
                            "dia_semana": {
                                "bsonType": "string",
                                "enum": [
                                    "Lunes",
                                    "Martes",
                                    "Miercoles",
                                    "Jueves",
                                    "Viernes",
                                    "Sabado",
                                    "Domingo"
                                ]
                            },
                            "hora_inicio": {
                                "bsonType": "string"
                            },
                            "hora_fin": {
                                "bsonType": "string"
                            }
                        },
                        "additionalProperties": false
                    }
                },
                "insignias_usuario": {
                    "bsonType": "array",
                    "additionalItems": true,
                    "items": {
                        "bsonType": "object",
                        "properties": {
                            "nombre_insignia": {
                                "bsonType": "string"
                            },
                            "nivel": {
                                "bsonType": "string"
                            },
                            "fecha_obtenida": {
                                "bsonType": "date"
                            }
                        },
                        "additionalProperties": false
                    }
                },
                "fecha_registro": {
                    "bsonType": "date"
                }
            },
            "additionalProperties": false
        }
    },
    "validationLevel": "strict",
    "validationAction": "error"
});

// Colección reportes_incidencias. Exige el usuario, la sesión de SQL Server, el tipo de
// incidencia, el estado y la fecha. El tipo y el estado solo admiten los valores de la lista y la
// descripción tiene como máximo 500 caracteres.
use('edumatch');
db.createCollection("reportes_incidencias", {
    "capped": false,
    "validator": {
        "$jsonSchema": {
            "bsonType": "object",
            "title": "reportes_incidencias",
            "required": ["id_usuario", "id_sesion_sql", "tipo_incidencia", "estado", "fecha"],
            "properties": {
                "_id": {
                    "bsonType": "objectId"
                },
                "id_usuario": {
                    "bsonType": "number"
                },
                "id_sesion_sql": {
                    "bsonType": "number"
                },
                "tipo_incidencia": {
                    "bsonType": "string",
                    "description": "Referencia a SQL Server: Sesion_Tutoria.id_sesion",
                    "enum": [
                        "Retraso",
                        "Material Incompleto",
                        "Problema Tecnico",
                        "Reembolso"
                    ]
                },
                "descripcion": {
                    "bsonType": "string", "maxLength": 500
                },
                "estado": {
                    "bsonType": "string",
                    "enum": [
                        "Abierto",
                        "En Revision",
                        "Resuelto"
                    ]
                },
                "fecha": {
                    "bsonType": "date"
                }
            },
            "additionalProperties": false
        }
    },
    "validationLevel": "strict",
    "validationAction": "error"
});

// Colección chats. Exige el tutor, el estudiante, la fecha de actualización y el array de
// mensajes. Cada mensaje guarda quién lo envió, el texto, la fecha y si ya fue leído.
use('edumatch');
db.createCollection("chats", {
    "capped": false,
    "validator": {
        "$jsonSchema": {
            "bsonType": "object",
            "title": "chats",
            "required": ["id_tutor", "id_estudiante", "mensajes", "fecha_actualizacion"],
            "properties": {
                "_id": {
                    "bsonType": "objectId"
                },
                "id_tutor": {
                    "bsonType": "number"
                },
                "curso_interes": {
                    "bsonType": "string"
                },
                "ultimo_mensaje": {
                    "bsonType": "string"
                },
                "fecha_actualizacion": {
                    "bsonType": "date"
                },
                "mensajes": {
                    "bsonType": "array",
                    "additionalItems": true,
                    "items": {
                        "bsonType": "object",
                        "properties": {
                            "id_emisor": {
                                "bsonType": "number"
                            },
                            "texto": {
                                "bsonType": "string"
                            },
                            "fecha": {
                                "bsonType": "date"
                            },
                            "leido": {
                                "bsonType": "bool"
                            }
                        },
                        "additionalProperties": false
                    }
                },
                "id_estudiante": {
                    "bsonType": "number"
                }
            },
            "additionalProperties": false
        }
    },
    "validationLevel": "strict",
    "validationAction": "error"
});

// ======================================================================
// Inserciones y consultas
// ======================================================================

// Consulta 1.1: Chats activos de un tutor. Muestra las conversaciones del tutor 5 con el
// estudiante, el curso de interés y el último mensaje, de la más reciente a la más antigua.
db.chats.find(
  { id_tutor: 5 },
  { _id: 0, id_estudiante: 1, curso_interes: 1, ultimo_mensaje: 1,
    fecha_actualizacion: 1 }
).sort({ fecha_actualizacion: -1 });

// Consulta 1.2: Mensajes totales y no leídos por tutor. Separa cada mensaje con $unwind y luego
// los agrupa por tutor para contar cuántos mensajes tiene y cuántos aún no se han leído.
db.chats.aggregate([
  { $unwind: "$mensajes" },
  {
    $group: {
      _id: "$id_tutor",
      total_mensajes: { $sum: 1 },
      mensajes_no_leidos: {
        $sum: { $cond: [{ $eq: ["$mensajes.leido", false] }, 1, 0] }
      }
    }
  }
]);

// Consulta 2.1: Insertar un estudiante. Crea el perfil documental del estudiante con
// id_usuario_sql = 1 (Mateo Vargas en SQL Server).
use('edumatch');

db.usuarios.insertOne({
  id_usuario_sql: 1,
  nombre: "Mateo Vargas",
  correo: "mateo.vargas@upc.edu.pe",
  rol: "Estudiante",
  universidad: "UPC",
  ciclo_actual: 3,
  insignias_usuario: [
    { nombre_insignia: "Primera tutoría", nivel: "Bronce",
      fecha_obtenida: new Date("2026-10-10") }
  ],
  fecha_registro: new Date("2026-09-15")
});

// Consulta 2.2: Insertar varios estudiantes. Carga masiva con insertMany de los demás estudiantes
// registrados en SQL Server.
db.usuarios.insertMany([
  { id_usuario_sql: 2, nombre: "Camila Mendoza", correo: "camila.mendoza@upc.edu.pe",
    rol: "Estudiante", universidad: "UPC", ciclo_actual: 2,
    fecha_registro: new Date("2026-09-16") },
  { id_usuario_sql: 3, nombre: "Diego Quispe", correo: "diego.quispe@upc.edu.pe",
    rol: "Estudiante", universidad: "PUCP", ciclo_actual: 4,
    fecha_registro: new Date("2026-09-18") },
  { id_usuario_sql: 4, nombre: "Valeria Paredes",
    correo: "valeria.paredes@upc.edu.pe",
    rol: "Estudiante", universidad: "UPC", ciclo_actual: 1,
    fecha_registro: new Date("2026-09-20") }
]);

// Consulta 2.3: Insertar un tutor (docente) con disponibilidades e insignias. Las
// disponibilidades y las insignias se guardan como arrays de documentos embebidos (Embedded
// Document Pattern).
db.usuarios.insertOne({
  id_usuario_sql: 5,
  nombre: "Renzo Salazar",
  correo: "renzo.salazar@upc.edu.pe",
  rol: "Tutor",
  universidad: "UPC",
  ciclo_actual: 8,
  tarifa_hora: 35.00,
  disponibilidades: [
    { dia_semana: "Lunes", hora_inicio: "18:00", hora_fin: "21:00" },
    { dia_semana: "Miercoles", hora_inicio: "19:00", hora_fin: "22:00" }
  ],
  insignias_usuario: [
    { nombre_insignia: "Tutor verificado", nivel: "Oro",
      fecha_obtenida: new Date("2026-09-20") }
  ],
  fecha_registro: new Date("2026-09-10")
});

// Consulta 2.4: Insertar varios tutores. Registra a los demás tutores con su tarifa y bloques
// horarios.
db.usuarios.insertMany([
  { id_usuario_sql: 6, nombre: "Sofía Castro", correo: "sofia.castro@upc.edu.pe",
    rol: "Tutor", universidad: "UPC", ciclo_actual: 10, tarifa_hora: 40.00,
    disponibilidades: [
      { dia_semana: "Martes", hora_inicio: "16:00", hora_fin: "20:00" },
      { dia_semana: "Sabado", hora_inicio: "09:00", hora_fin: "13:00" }
    ],
    fecha_registro: new Date("2026-09-11") },
  { id_usuario_sql: 7, nombre: "Andrés Huamán", correo: "andres.huaman@upc.edu.pe",
    rol: "Tutor", universidad: "UPC", ciclo_actual: 9, tarifa_hora: 30.00,
    disponibilidades: [
      { dia_semana: "Jueves", hora_inicio: "17:00", hora_fin: "21:00" }
    ],
    fecha_registro: new Date("2026-09-12") }
]);

// Consulta 2.5: Crear un chat entre estudiante y tutor. Inicia la conversación con su primer
// mensaje dentro del array mensajes (Bucket Pattern).
db.chats.insertOne({
  id_tutor: 5,
  id_estudiante: 1,
  curso_interes: "Programación Orientada a Objetos",
  ultimo_mensaje: "Hola, ¿tienes horario el lunes para repasar herencia?",
  fecha_actualizacion: new Date("2026-11-20T18:05:00"),
  mensajes: [
    { id_emisor: 1, texto: "Hola, ¿tienes horario el lunes para repasar herencia?",
      fecha: new Date("2026-11-20T18:05:00"), leido: false }
  ]
});

// Consulta 2.6: Enviar un mensaje en un chat existente. $push agrega el mensaje al final del
// array y $set actualiza el resumen del chat en la misma operación.
db.chats.updateOne(
  { id_tutor: 5, id_estudiante: 1 },
  {
    $push: { mensajes: { id_emisor: 5, texto: "Sí, el lunes a las 18:00 tengo libre.",
                         fecha: new Date("2026-11-20T18:12:00"), leido: false } },
    $set: { ultimo_mensaje: "Sí, el lunes a las 18:00 tengo libre.",
            fecha_actualizacion: new Date("2026-11-20T18:12:00") }
  }
);

// Consulta 2.7: Marcar como leídos los mensajes recibidos. arrayFilters actualiza solo los
// mensajes del otro participante que aún no se han leído.
db.chats.updateOne(
  { id_tutor: 5, id_estudiante: 1 },
  { $set: { "mensajes.$[m].leido": true } },
  { arrayFilters: [ { "m.id_emisor": 5, "m.leido": false } ] }
);

// Consulta 2.8: Ver los últimos mensajes de una conversación. $slice devuelve solo los 5 mensajes
// más recientes para no cargar todo el historial.
db.chats.find(
  { id_tutor: 5, id_estudiante: 1 },
  { _id: 0, curso_interes: 1, mensajes: { $slice: -5 } }
);

// Consulta 2.9: Registrar un reporte de incidencia. El reporte se vincula con la sesión de SQL
// Server mediante id_sesion_sql.
db.reportes_incidencias.insertOne({
  id_usuario: 2,
  id_sesion_sql: 6,
  tipo_incidencia: "Retraso",
  descripcion: "El tutor ingresó 20 minutos tarde a la sesión virtual.",
  estado: "Abierto",
  fecha: new Date("2026-11-23T18:25:00")
});

// Consulta 2.10: Actualizar el estado de un reporte. El administrador pasa el reporte a revisión
// y luego lo marca como resuelto.
db.reportes_incidencias.updateOne(
  { id_sesion_sql: 6, estado: "Abierto" },
  { $set: { estado: "En Revision" } }
);

db.reportes_incidencias.updateOne(
  { id_sesion_sql: 6, estado: "En Revision" },
  { $set: { estado: "Resuelto" } }
);

// Consulta 2.11: Buscar tutores disponibles un día y con tarifa máxima. $elemMatch busca dentro
// del array de disponibilidades embebidas.
db.usuarios.find(
  {
    rol: "Tutor",
    tarifa_hora: { $lte: 40 },
    disponibilidades: {
      $elemMatch: { dia_semana: "Lunes", hora_inicio: { $lte: "18:00" } }
    }
  },
  { _id: 0, nombre: 1, tarifa_hora: 1, disponibilidades: 1 }
).sort({ tarifa_hora: 1 });

// Consulta 2.12: Agregar una insignia y un horario a un tutor. $push añade elementos a los arrays
// embebidos sin reescribir el documento completo.
db.usuarios.updateOne(
  { id_usuario_sql: 6 },
  {
    $push: {
      insignias_usuario: { nombre_insignia: "10 sesiones completadas", nivel: "Plata",
                           fecha_obtenida: new Date("2026-11-22") },
      disponibilidades: { dia_semana: "Jueves", hora_inicio: "18:00",
                          hora_fin: "20:00" }
    }
  }
);

// Consulta 2.13: Quitar un horario de la disponibilidad. $pull elimina del array el bloque
// horario que el tutor ya no ofrece.
db.usuarios.updateOne(
  { id_usuario_sql: 6 },
  { $pull: { disponibilidades: { dia_semana: "Sabado" } } }
);

// Consulta 2.14: Reportes agrupados por tipo y estado. Pipeline de agregación para el panel del
// administrador.
db.reportes_incidencias.aggregate([
  { $group: {
      _id: { tipo: "$tipo_incidencia", estado: "$estado" },
      total: { $sum: 1 }
  } },
  { $sort: { "_id.tipo": 1, total: -1 } }
]);

// Consulta 2.15: Tutores con más conversaciones y su nombre. $lookup une chats con usuarios por
// id_usuario_sql para mostrar el nombre del tutor.
db.chats.aggregate([
  { $group: { _id: "$id_tutor", total_chats: { $sum: 1 } } },
  { $lookup: { from: "usuarios", localField: "_id",
               foreignField: "id_usuario_sql", as: "tutor" } },
  { $unwind: "$tutor" },
  { $project: { _id: 0, tutor: "$tutor.nombre", total_chats: 1 } },
  { $sort: { total_chats: -1 } }
]);

// Consulta 2.16: Eliminar reportes resueltos antiguos. Limpia los reportes ya resueltos con más
// de 90 días de antigüedad.
db.reportes_incidencias.deleteMany({
  estado: "Resuelto",
  fecha: { $lt: new Date(Date.now() - 90 * 24 * 60 * 60 * 1000) }
});

// Consulta 2.17: Índices para acelerar las búsquedas. Responde al requisito de rendimiento RNF01:
// búsquedas de tutores y chats en menos de 2 segundos.
db.usuarios.createIndex({ id_usuario_sql: 1 }, { unique: true });
db.usuarios.createIndex({ rol: 1, tarifa_hora: 1 });
db.chats.createIndex({ id_tutor: 1, id_estudiante: 1 });
db.chats.createIndex({ fecha_actualizacion: -1 });
db.reportes_incidencias.createIndex({ estado: 1, fecha: -1 });
