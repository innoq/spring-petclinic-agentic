#!/usr/bin/env bash
# Start PetClinic with the generated test data (100 owners, 10 vets, pets, visits)
# in an in-memory H2 database. Every start begins with the same data.
set -euo pipefail
cd "$(dirname "$0")/.."

export SPRING_DATASOURCE_URL="jdbc:h2:mem:petclinic"
export SPRING_SQL_INIT_ENCODING=UTF-8
export SPRING_SQL_INIT_DATA_LOCATIONS="classpath*:db/h2/data.sql,optional:classpath*:db/h2/testdata.sql"
exec ./mvnw -B spring-boot:run
