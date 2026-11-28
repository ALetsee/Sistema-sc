FROM postgres:16

ENV POSTGRES_USER=postgres
ENV POSTGRES_PASSWORD=Postgres123
ENV POSTGRES_DB=postgres
ENV TZ=America/Mexico_City

COPY sql/ /docker-entrypoint-initdb.d/

EXPOSE 5432
