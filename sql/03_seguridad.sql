\connect sistema_escolar

REVOKE ALL ON DATABASE sistema_escolar FROM PUBLIC;
REVOKE ALL ON SCHEMA public FROM PUBLIC;
REVOKE ALL ON SCHEMA escolar, seguridad FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA escolar, seguridad FROM PUBLIC;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA seguridad FROM PUBLIC;

CREATE ROLE rol_administrador NOLOGIN;
CREATE ROLE rol_control_escolar NOLOGIN;
CREATE ROLE rol_docente NOLOGIN;
CREATE ROLE rol_consulta NOLOGIN;

GRANT CONNECT ON DATABASE sistema_escolar
    TO rol_administrador, rol_control_escolar, rol_docente, rol_consulta;
GRANT USAGE ON SCHEMA escolar
    TO rol_administrador, rol_control_escolar, rol_docente, rol_consulta;
GRANT USAGE ON SCHEMA seguridad
    TO rol_administrador, rol_control_escolar, rol_docente, rol_consulta;

GRANT ALL PRIVILEGES ON ALL TABLES IN SCHEMA escolar TO rol_administrador;
GRANT ALL PRIVILEGES ON ALL SEQUENCES IN SCHEMA escolar TO rol_administrador;
GRANT EXECUTE ON FUNCTION seguridad.cifrar(TEXT),
                          seguridad.descifrar(BYTEA),
                          seguridad.registrar_usuario(TEXT, TEXT, TEXT),
                          seguridad.verificar_usuario(TEXT, TEXT)
    TO rol_administrador;

GRANT SELECT, INSERT, UPDATE ON escolar.alumnos, escolar.materias TO rol_control_escolar;
GRANT SELECT ON escolar.calificaciones, escolar.asistencias TO rol_control_escolar;
GRANT SELECT ON escolar.v_alumnos_descifrados TO rol_control_escolar;
GRANT USAGE ON SEQUENCE escolar.alumnos_id_alumno_seq,
                        escolar.materias_id_materia_seq
    TO rol_control_escolar;
GRANT EXECUTE ON FUNCTION seguridad.cifrar(TEXT),
                          seguridad.descifrar(BYTEA),
                          seguridad.verificar_usuario(TEXT, TEXT)
    TO rol_control_escolar;

GRANT SELECT (id_alumno, matricula, nombre, apellido_paterno, apellido_materno)
    ON escolar.alumnos TO rol_docente;
GRANT SELECT ON escolar.materias TO rol_docente;
GRANT SELECT, INSERT, UPDATE ON escolar.calificaciones, escolar.asistencias TO rol_docente;
GRANT USAGE ON SEQUENCE escolar.calificaciones_id_calificacion_seq,
                        escolar.asistencias_id_asistencia_seq
    TO rol_docente;
GRANT EXECUTE ON FUNCTION seguridad.verificar_usuario(TEXT, TEXT) TO rol_docente;

GRANT SELECT ON escolar.materias, escolar.calificaciones, escolar.asistencias TO rol_consulta;
GRANT SELECT (id_alumno, matricula) ON escolar.alumnos TO rol_consulta;
GRANT EXECUTE ON FUNCTION seguridad.verificar_usuario(TEXT, TEXT) TO rol_consulta;

REVOKE ALL ON seguridad.clave_cifrado FROM rol_administrador, rol_control_escolar, rol_docente, rol_consulta;

SET password_encryption = 'scram-sha-256';

CREATE ROLE admin           LOGIN PASSWORD 'Admin123'    IN ROLE rol_administrador;
CREATE ROLE control_escolar LOGIN PASSWORD 'Control123'  IN ROLE rol_control_escolar;
CREATE ROLE docente         LOGIN PASSWORD 'Docente123'  IN ROLE rol_docente;
CREATE ROLE consulta        LOGIN PASSWORD 'Consulta123' IN ROLE rol_consulta;

ALTER ROLE admin           CONNECTION LIMIT 5;
ALTER ROLE control_escolar CONNECTION LIMIT 5;
ALTER ROLE docente         CONNECTION LIMIT 10;
ALTER ROLE consulta        CONNECTION LIMIT 10;

ALTER DATABASE sistema_escolar SET search_path = escolar, public;
