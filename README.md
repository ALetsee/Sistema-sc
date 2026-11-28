# Sistema Escolar Seguro con PostgreSQL y Docker

- **Repositorio:** https://github.com/ALetsee/Sistema-sc
- **Imagen en Docker Hub:** https://hub.docker.com/r/aletsee/sistema_escolar
- **Reporte:** [documentacion/reporte.pdf](documentacion/reporte.pdf)
- **Evidencias:** [evidencias/](evidencias/)

## Descripción del proyecto

Sistema escolar básico en PostgreSQL que almacena alumnos, materias, calificaciones y asistencias, protegiendo la información sensible conforme a la legislación de protección de datos. El proyecto se despliega con Docker y queda listo con un solo comando.

## Explicación general del sistema

- **Base de datos:** `sistema_escolar`, con el esquema `escolar` (tablas del sistema) y el esquema `seguridad` (clave y funciones de protección).
- **Tablas:** `alumnos`, `materias`, `calificaciones`, `asistencias` y `usuarios`.
- **Cifrado:** la CURP, el correo y el teléfono de los alumnos se guardan cifrados con `pgcrypto` (`pgp_sym_encrypt`, AES-256). Solo los roles autorizados pueden descifrarlos mediante la función `seguridad.descifrar()` o la vista `v_alumnos_descifrados`; la clave no es visible para ningún usuario de la aplicación.
- **Hash de contraseñas:** las contraseñas de la tabla `usuarios` se guardan con bcrypt (`crypt()` + `gen_salt('bf')`) y se validan con `seguridad.verificar_usuario()`. Las contraseñas de los usuarios de PostgreSQL se guardan con SCRAM-SHA-256.
- **Control de acceso:** cuatro roles con mínimo privilegio (administrador, control escolar, docente y consulta).

### Scripts SQL (se ejecutan en orden al iniciar el contenedor)

| Archivo | Contenido |
|---|---|
| `sql/01_esquema.sql` | Creación de la base de datos, extensión `pgcrypto`, tablas, funciones de cifrado y hash |
| `sql/02_datos.sql` | Registros de prueba (datos ficticios) |
| `sql/03_seguridad.sql` | Roles, usuarios y permisos |

## Instrucciones de despliegue

```bash
git clone https://github.com/ALetsee/Sistema-sc.git
cd Sistema-sc
docker compose up -d
```

Comprobar que el contenedor está en ejecución (debe aparecer `healthy` después de unos segundos):

```bash
docker ps
```

Conectarse a la base de datos:

```bash
docker exec -it sistema_escolar psql -U admin -d sistema_escolar
```

### Imagen en Docker Hub

Página: https://hub.docker.com/r/aletsee/sistema_escolar

```text
docker.io/aletsee/sistema_escolar:v1
```

También se puede usar sin clonar el repositorio:

```bash
docker run -d --name sistema_escolar -p 5432:5432 aletsee/sistema_escolar:v1
```

> Los scripts solo se ejecutan la primera vez. Para reiniciar desde cero: `docker compose down -v` y después `docker compose up -d`.
>
> Si el puerto 5432 ya está ocupado (por ejemplo, por un PostgreSQL instalado en el equipo), detén ese servicio o cambia el puerto en `docker-compose.yml` a `"5433:5432"`.

## Credenciales de prueba

| Tipo de usuario | Usuario | Contraseña |
|---|---|---|
| Superusuario (contenedor) | `postgres` | `Postgres123` |
| Administrador | `admin` | `Admin123` |
| Control escolar | `control_escolar` | `Control123` |
| Docente | `docente` | `Docente123` |
| Consulta | `consulta` | `Consulta123` |

### Permisos por rol

| Rol | Permisos |
|---|---|
| Administrador | Control total de las tablas; cifra, descifra y registra usuarios |
| Control escolar | Consulta, inserta y actualiza alumnos y materias; ve datos descifrados |
| Docente | Ve alumnos sin datos sensibles; registra calificaciones y asistencias |
| Consulta | Solo lectura de materias, calificaciones y asistencias |

## Pruebas de funcionamiento

Con el contenedor en ejecución, estos comandos comprueban el cifrado, el hash de contraseñas y los permisos. Las capturas de cada prueba están en la carpeta [evidencias/](evidencias/) y se explican en la sección 8 del [reporte](documentacion/reporte.pdf).

> Si un comando falla justo después de levantar el contenedor, espera unos 15 segundos: los scripts de inicialización todavía se están ejecutando.

### 1. Base de datos, extensión y tablas

```bash
docker exec -it sistema_escolar psql -U admin -d sistema_escolar -c "\dx" -c "\dt escolar.*"
```

Resultado esperado: `pgcrypto` instalada y las 5 tablas del esquema `escolar`.

### 2. Datos cifrados en la tabla

```bash
docker exec -it sistema_escolar psql -U admin -d sistema_escolar -c "SELECT matricula, nombre, LEFT(curp::text,40) AS curp_cifrada, LEFT(correo::text,40) AS correo_cifrado FROM alumnos LIMIT 5;"
```

Resultado esperado: la CURP y el correo aparecen como valores binarios (`\xc30d0409...`), no como texto.

### 3. Cifrado y descifrado

```bash
docker exec -it sistema_escolar psql -U admin -d sistema_escolar -c "SELECT seguridad.cifrar('DATO DE PRUEBA');" -c "SELECT seguridad.descifrar(seguridad.cifrar('DATO DE PRUEBA'));"
```

Resultado esperado: primero un valor cifrado y después `DATO DE PRUEBA`.

### 4. Datos descifrados por un usuario autorizado

```bash
docker exec -it sistema_escolar psql -U control_escolar -d sistema_escolar -c "SELECT matricula, nombre, curp, correo, telefono FROM v_alumnos_descifrados;"
```

Resultado esperado: los 12 alumnos con CURP, correo y teléfono en texto claro.

### 5. Hash de contraseñas y validación

```bash
docker exec -it sistema_escolar psql -U admin -d sistema_escolar -c "SELECT usuario, contrasena_hash, rol FROM usuarios;" -c "SELECT seguridad.verificar_usuario('admin','Admin123') AS correcta, seguridad.verificar_usuario('admin','otra') AS incorrecta;"
```

Resultado esperado: hashes que empiezan con `$2a$10$`; la contraseña correcta devuelve `t` y la incorrecta `f`.

### 6. Roles y permisos

```bash
docker exec -it sistema_escolar psql -U admin -d sistema_escolar -c "\du" -c "\dp escolar.*"
```

Resultado esperado: los cuatro usuarios con su límite de conexiones, los cuatro roles sin inicio de sesión y los privilegios por tabla y por columna.

### 7. Accesos autorizados

```bash
docker exec -it sistema_escolar psql -U docente -d sistema_escolar -c "SELECT matricula, nombre, apellido_paterno FROM alumnos LIMIT 5;"
docker exec -it sistema_escolar psql -U docente -d sistema_escolar -c "INSERT INTO calificaciones (id_alumno, id_materia, parcial, calificacion) VALUES (1, 1, 3, 9.5);"
docker exec -it sistema_escolar psql -U consulta -d sistema_escolar -c "SELECT * FROM calificaciones LIMIT 5;"
```

Resultado esperado: las tres operaciones se realizan sin error.

### 8. Accesos denegados

```bash
docker exec -it sistema_escolar psql -U docente -d sistema_escolar -c "SELECT * FROM alumnos;"
docker exec -it sistema_escolar psql -U docente -d sistema_escolar -c "SELECT seguridad.descifrar(curp) FROM alumnos;"
docker exec -it sistema_escolar psql -U docente -d sistema_escolar -c "DELETE FROM calificaciones;"
docker exec -it sistema_escolar psql -U consulta -d sistema_escolar -c "INSERT INTO materias (clave, nombre, creditos, cuatrimestre) VALUES ('X1','Prueba',1,1);"
docker exec -it sistema_escolar psql -U control_escolar -d sistema_escolar -c "SELECT * FROM seguridad.clave_cifrado;"
docker exec -it sistema_escolar psql -U consulta -d sistema_escolar -c "SELECT public.pgp_sym_decrypt(curp,'x') FROM alumnos;"
```

Resultado esperado: todos responden `permission denied`.

### 9. Autenticación por contraseña desde fuera del contenedor

Requiere tener `psql` instalado en el equipo:

```bash
psql -h localhost -U admin -d sistema_escolar
```

Resultado esperado: con una contraseña incorrecta aparece `password authentication failed`; con `Admin123` se establece la conexión.

### 10. El mismo dato cifrado dos veces da resultados distintos

```bash
docker exec -it sistema_escolar psql -U admin -d sistema_escolar -c "SELECT seguridad.cifrar('HOLA') = seguridad.cifrar('HOLA') AS iguales;"
```

Resultado esperado: `f`, porque cada cifrado usa una sal aleatoria.

## Detener el proyecto

```bash
docker compose down      # detiene el contenedor y conserva los datos
docker compose down -v   # detiene el contenedor y borra los datos
```