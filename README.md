# EduMatch App – Modelado de base de datos

Proyecto del curso **1ASI0400 Base de Datos** (UPC, periodo 2026-10, NRC 8983).

EduMatch App conecta a estudiantes universitarios con tutores verificados. Los datos transaccionales
(usuarios, sesiones, pagos en custodia y reseñas) se guardan en **SQL Server**. Los chats, los perfiles
con datos variables y los reportes de incidencias se guardan en **MongoDB**.

## Contenido

| Carpeta | Archivo | Qué contiene |
|---|---|---|
| `sql/` | `01_sql_ddl_dml_edumatch.sql` | Creación de la base EduMatchDB, sus 11 tablas y la carga de datos de prueba. |
| `sql/` | `02_sql_consultas_edumatch.sql` | Procedimientos almacenados, trigger de auditoría de pagos, vista y consultas. |
| `mongodb/` | `03_mongodb_colecciones_consultas.js` | Colecciones `usuarios`, `chats` y `reportes_incidencias` con validación JSON Schema, inserciones y consultas. |
| `diagramas/` | `04_erd_fisico_vscode.erd` | Diagrama entidad-relación. Se abre en Visual Studio Code con la extensión **ERD Editor**. |
| `diagramas/` | `erd_logico_ERDEditor.png` | Vista lógica del diagrama (entidades, atributos y relaciones). |
| `diagramas/` | `erd_fisico_ERDEditor.png` | Vista física del diagrama (tipos de SQL Server y restricciones). |
| `diagramas/` | `diagrama_documentos_hackolade.png` | Diagrama de documentos de MongoDB hecho en Hackolade. |

## Cómo ejecutar

### SQL Server
1. Abre SQL Server Management Studio (o la extensión de SQL Server en VS Code).
2. Ejecuta `sql/01_sql_ddl_dml_edumatch.sql` para crear la base y cargar los datos.
3. Ejecuta `sql/02_sql_consultas_edumatch.sql`. Cada consulta tiene arriba un comentario que explica qué hace.

### MongoDB
1. Conéctate a tu servidor de MongoDB con la extensión **MongoDB for VS Code** o con `mongosh`.
2. Abre `mongodb/03_mongodb_colecciones_consultas.js` en un Playground y ejecútalo.
   Primero se crean las colecciones con su validación y luego se insertan y consultan los documentos.

## Integración entre ambas bases

- `usuarios.id_usuario_sql` en MongoDB corresponde a `Usuario.id_usuario` en SQL Server.
- `reportes_incidencias.id_sesion_sql` corresponde a `Sesion_Tutoria.id_sesion`.

## Integrantes

| Código | Apellidos y nombres |
|---|---|
| U202419858 | Legaspi Carrera, Angel Gabriel |
| U20201C453 | Aguirre Rodriguez, Domingo Guillermo |
| U20181D263 | Aylas De la Cruz, Paulo Smit |
