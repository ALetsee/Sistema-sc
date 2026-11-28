CREATE DATABASE sistema_escolar
    WITH ENCODING 'UTF8'
    TEMPLATE template0;

\connect sistema_escolar

CREATE EXTENSION IF NOT EXISTS pgcrypto;

CREATE SCHEMA escolar;
CREATE SCHEMA seguridad;

CREATE TABLE escolar.alumnos (
    id_alumno         SERIAL PRIMARY KEY,
    matricula         VARCHAR(10)  NOT NULL UNIQUE,
    nombre            VARCHAR(60)  NOT NULL,
    apellido_paterno  VARCHAR(60)  NOT NULL,
    apellido_materno  VARCHAR(60),
    fecha_nacimiento  DATE         NOT NULL,
    curp              BYTEA        NOT NULL,
    correo            BYTEA        NOT NULL,
    telefono          BYTEA,
    fecha_registro    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE escolar.materias (
    id_materia    SERIAL PRIMARY KEY,
    clave         VARCHAR(10)  NOT NULL UNIQUE,
    nombre        VARCHAR(100) NOT NULL,
    creditos      SMALLINT     NOT NULL CHECK (creditos > 0),
    cuatrimestre  SMALLINT     NOT NULL CHECK (cuatrimestre BETWEEN 1 AND 12)
);

CREATE TABLE escolar.calificaciones (
    id_calificacion  SERIAL PRIMARY KEY,
    id_alumno        INTEGER      NOT NULL REFERENCES escolar.alumnos(id_alumno) ON DELETE CASCADE,
    id_materia       INTEGER      NOT NULL REFERENCES escolar.materias(id_materia) ON DELETE RESTRICT,
    parcial          SMALLINT     NOT NULL CHECK (parcial BETWEEN 1 AND 3),
    calificacion     NUMERIC(4,2) NOT NULL CHECK (calificacion BETWEEN 0 AND 10),
    fecha_registro   DATE         NOT NULL DEFAULT CURRENT_DATE,
    UNIQUE (id_alumno, id_materia, parcial)
);

CREATE TABLE escolar.asistencias (
    id_asistencia  SERIAL PRIMARY KEY,
    id_alumno      INTEGER     NOT NULL REFERENCES escolar.alumnos(id_alumno) ON DELETE CASCADE,
    id_materia     INTEGER     NOT NULL REFERENCES escolar.materias(id_materia) ON DELETE RESTRICT,
    fecha          DATE        NOT NULL,
    estado         VARCHAR(12) NOT NULL
                   CHECK (estado IN ('PRESENTE', 'AUSENTE', 'RETARDO', 'JUSTIFICADA')),
    UNIQUE (id_alumno, id_materia, fecha)
);

CREATE TABLE escolar.usuarios (
    id_usuario       SERIAL PRIMARY KEY,
    usuario          VARCHAR(30) NOT NULL UNIQUE,
    contrasena_hash  TEXT        NOT NULL,
    rol              VARCHAR(20) NOT NULL
                     CHECK (rol IN ('ADMINISTRADOR', 'CONTROL_ESCOLAR', 'DOCENTE', 'CONSULTA')),
    activo           BOOLEAN     NOT NULL DEFAULT TRUE,
    fecha_registro   TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE seguridad.clave_cifrado (
    id     SMALLINT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
    clave  TEXT     NOT NULL
);

INSERT INTO seguridad.clave_cifrado (clave)
VALUES ('Cl4v3-S1st3m4-Esc0l4r-2026');

CREATE FUNCTION seguridad.cifrar(dato TEXT)
RETURNS BYTEA
LANGUAGE sql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
    SELECT public.pgp_sym_encrypt(dato, c.clave, 'cipher-algo=aes256')
    FROM seguridad.clave_cifrado c
    WHERE c.id = 1;
$$;

CREATE FUNCTION seguridad.descifrar(dato BYTEA)
RETURNS TEXT
LANGUAGE sql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
    SELECT public.pgp_sym_decrypt(dato, c.clave)
    FROM seguridad.clave_cifrado c
    WHERE c.id = 1;
$$;

CREATE FUNCTION seguridad.registrar_usuario(p_usuario TEXT, p_contrasena TEXT, p_rol TEXT)
RETURNS INTEGER
LANGUAGE sql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
    INSERT INTO escolar.usuarios (usuario, contrasena_hash, rol)
    VALUES (p_usuario, public.crypt(p_contrasena, public.gen_salt('bf', 10)), p_rol)
    RETURNING id_usuario;
$$;

CREATE FUNCTION seguridad.verificar_usuario(p_usuario TEXT, p_contrasena TEXT)
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
SET search_path = pg_catalog, public
AS $$
    SELECT COALESCE(
        (SELECT u.contrasena_hash = public.crypt(p_contrasena, u.contrasena_hash)
         FROM escolar.usuarios u
         WHERE u.usuario = p_usuario AND u.activo),
        FALSE);
$$;

CREATE VIEW escolar.v_alumnos_descifrados AS
SELECT a.id_alumno,
       a.matricula,
       a.nombre,
       a.apellido_paterno,
       a.apellido_materno,
       a.fecha_nacimiento,
       seguridad.descifrar(a.curp)     AS curp,
       seguridad.descifrar(a.correo)   AS correo,
       seguridad.descifrar(a.telefono) AS telefono
FROM escolar.alumnos a;
