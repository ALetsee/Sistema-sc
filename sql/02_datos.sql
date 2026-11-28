\connect sistema_escolar

INSERT INTO escolar.alumnos
    (matricula, nombre, apellido_paterno, apellido_materno, fecha_nacimiento, curp, correo, telefono)
VALUES
    ('A2026001', 'Alejandro', 'Hernández', 'García', '2004-02-14',
     seguridad.cifrar('HEGA040214HTCRRLA7'), seguridad.cifrar('alejandro.hernandez@correo.edu.mx'), seguridad.cifrar('9930000001')),
    ('A2026002', 'Guadalupe', 'Martínez', 'López', '2003-08-05',
     seguridad.cifrar('MALG030805MCSRPDA9'), seguridad.cifrar('guadalupe.martinez@correo.edu.mx'), seguridad.cifrar('9610000002')),
    ('A2026003', 'Fernando', 'Ramírez', 'Torres', '2004-06-21',
     seguridad.cifrar('RATF040621HVZMRRA2'), seguridad.cifrar('fernando.ramirez@correo.edu.mx'), seguridad.cifrar('2290000003')),
    ('A2026004', 'Valeria', 'Núñez', 'Castro', '2004-01-09',
     seguridad.cifrar('NUCV040109MYNXSLA5'), seguridad.cifrar('valeria.nunez@correo.edu.mx'), seguridad.cifrar('9990000004')),
    ('A2026005', 'Daniela', 'González', 'Morales', '2003-10-30',
     seguridad.cifrar('GOMD031030MDFNRNA6'), seguridad.cifrar('daniela.gonzalez@correo.edu.mx'), seguridad.cifrar('5500000005')),
    ('A2026006', 'Eduardo', 'Rodríguez', 'Sánchez', '2004-04-17',
     seguridad.cifrar('ROSE040417HJCDNDA1'), seguridad.cifrar('eduardo.rodriguez@correo.edu.mx'), seguridad.cifrar('3300000006')),
    ('A2026007', 'Itzel', 'Gutiérrez', 'Flores', '2003-12-03',
     seguridad.cifrar('GUFI031203MNLTLTA8'), seguridad.cifrar('itzel.gutierrez@correo.edu.mx'), seguridad.cifrar('8100000007')),
    ('A2026008', 'Ricardo', 'Vázquez', 'Jiménez', '2004-07-26',
     seguridad.cifrar('VAJR040726HPLZMCA9'), seguridad.cifrar('ricardo.vazquez@correo.edu.mx'), seguridad.cifrar('2220000008')),
    ('A2026009', 'Ximena', 'Cruz', 'Mendoza', '2004-09-12',
     seguridad.cifrar('CUMX040912MOCRNMA5'), seguridad.cifrar('ximena.cruz@correo.edu.mx'), seguridad.cifrar('9510000009')),
    ('A2026010', 'Héctor', 'Domínguez', 'Reyes', '2003-05-08',
     seguridad.cifrar('DORH030508HCCMYCA4'), seguridad.cifrar('hector.dominguez@correo.edu.mx'), seguridad.cifrar('9810000010')),
    ('A2026011', 'Brenda', 'Chávez', 'Ortega', '2004-03-28',
     seguridad.cifrar('CAOB040328MGTHRRA3'), seguridad.cifrar('brenda.chavez@correo.edu.mx'), seguridad.cifrar('4770000011')),
    ('A2026012', 'Arturo', 'Luna', 'Delgado', '2003-11-19',
     seguridad.cifrar('LUDA031119HSRNLRA4'), seguridad.cifrar('arturo.luna@correo.edu.mx'), seguridad.cifrar('6620000012'));

INSERT INTO escolar.materias (clave, nombre, creditos, cuatrimestre) VALUES
    ('BD101',  'Bases de Datos',                 8, 4),
    ('SEG201', 'Seguridad en Bases de Datos',    8, 7),
    ('RED102', 'Redes de Computadoras',          6, 5),
    ('PRO103', 'Programación Segura',            8, 6),
    ('CRI204', 'Criptografía',                   6, 7);

INSERT INTO escolar.calificaciones (id_alumno, id_materia, parcial, calificacion, fecha_registro)
SELECT a.id_alumno,
       m.id_materia,
       p.parcial,
       ROUND((6 + ((a.id_alumno * 7 + m.id_materia * 3 + p.parcial * 5) % 41) / 10.0)::NUMERIC, 2),
       DATE '2026-09-15' + (p.parcial - 1) * 30
FROM escolar.alumnos a
CROSS JOIN escolar.materias m
CROSS JOIN (VALUES (1), (2)) AS p(parcial);

INSERT INTO escolar.asistencias (id_alumno, id_materia, fecha, estado)
SELECT a.id_alumno,
       m.id_materia,
       DATE '2026-11-02' + s.sesion,
       CASE (a.id_alumno + m.id_materia + s.sesion) % 7
            WHEN 0 THEN 'AUSENTE'
            WHEN 1 THEN 'RETARDO'
            WHEN 2 THEN 'JUSTIFICADA'
            ELSE 'PRESENTE'
       END
FROM escolar.alumnos a
CROSS JOIN escolar.materias m
CROSS JOIN generate_series(0, 4) AS s(sesion);

SELECT seguridad.registrar_usuario('admin',           'Admin123',    'ADMINISTRADOR');
SELECT seguridad.registrar_usuario('control_escolar', 'Control123',  'CONTROL_ESCOLAR');
SELECT seguridad.registrar_usuario('docente',         'Docente123',  'DOCENTE');
SELECT seguridad.registrar_usuario('consulta',        'Consulta123', 'CONSULTA');
