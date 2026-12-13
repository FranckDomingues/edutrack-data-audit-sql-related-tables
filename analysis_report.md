# Informe de análisis — Auditoría de Datos en EduTrack (Tablas Relacionadas)

**Para:** Responsable de Operaciones, EduTrack  
**De:** Francisco García, analista de datos  
**Base de datos:** esquema normalizado `edutrack_v2.sql` en Supabase (PostgreSQL)

## Modelo de datos

![Diagrama entidad-relación](diagram.png)

| Tabla | Clave primaria | Claves foráneas |
|---|---|---|
| `students` | `id` | — |
| `courses` | `id` | — |
| `enrollments` | `id` | `student_id` → `students.id`, `course_id` → `courses.id` |

**Relaciones:**

- `students` **1:n** `enrollments`: un estudiante puede tener muchas inscripciones; cada inscripción pertenece a un estudiante.
- `courses` **1:n** `enrollments`: un curso puede tener muchas inscripciones; cada inscripción es de un curso.
- Por lo tanto, `students` **n:m** `courses`, a través de la tabla intermedia `enrollments`.

**Datos cargados:** 8 estudiantes, 7 cursos y 16 inscripciones.

Todas las consultas usan al menos un JOIN y ninguna usa subconsultas. El código completo está en [`queries.sql`](queries.sql).

## 1. Inscripciones con estudiante, curso y porcentaje de completado

**Tipo:** INNER JOIN  
**Pregunta:** Listar todas las inscripciones mostrando el nombre completo del estudiante, el título del curso y su porcentaje de completado.

```sql
SELECT
    s.name AS student_name,
    c.title AS course_title,
    e.completion_percentage
FROM enrollments e
INNER JOIN students s ON e.student_id = s.id
INNER JOIN courses c ON e.course_id = c.id;
```

**Resultado:**

| student_name | course_title | completion_percentage |
|---|---|---|
| Emily Watson | Intro to Python | 85 |
| Emily Watson | Web Design Basics | 60 |
| Klaus Weber | Intro to Python | 92 |
| Klaus Weber | Data Analysis with SQL | 78 |
| Lucia Fernandes | Web Design Basics | 5 |
| Lucia Fernandes | Digital Marketing 101 | 3 |
| Marco Rossi | Advanced Python | 95 |
| Marco Rossi | Intro to Python | 88 |
| Yuki Nakamura | Data Analysis with SQL | 45 |
| Yuki Nakamura | UI/UX Fundamentals | 0 |
| Pierre Dubois | UI/UX Fundamentals | 0 |
| Priya Sharma | Digital Marketing 101 | 70 |
| Priya Sharma | Intro to Python | 55 |
| Pierre Dubois | Data Analysis with SQL | 20 |
| Emily Watson | Advanced Python | 40 |
| Lucia Fernandes | Advanced Python | 0 |

_16 fila(s)._

**Lectura:** Hay **16 inscripciones**, todas con estudiante y curso válidos. El avance es muy desigual: desde 95 % (Marco Rossi en Advanced Python) hasta 0 % en tres inscripciones (UI/UX Fundamentals de Yuki Nakamura y de Pierre Dubois, y Advanced Python de Lucia Fernandes).

## 2. Estudiantes que aprobaron al menos un curso

**Tipo:** INNER JOIN  
**Pregunta:** Mostrar el nombre y email de los estudiantes que han aprobado al menos un curso, junto con el título del curso que aprobaron.

```sql
SELECT DISTINCT
    s.name AS student_name,
    s.email,
    c.title AS course_title
FROM enrollments e
INNER JOIN students s ON e.student_id = s.id
INNER JOIN courses c ON e.course_id = c.id
WHERE e.passed = TRUE;
```

**Resultado:**

| student_name | email | course_title |
|---|---|---|
| Marco Rossi | marco.rossi@student.edutrack.com | Advanced Python |
| Emily Watson | emily.watson@student.edutrack.com | Intro to Python |
| Klaus Weber | klaus.weber@student.edutrack.com | Intro to Python |
| Marco Rossi | marco.rossi@student.edutrack.com | Intro to Python |
| Priya Sharma | priya.sharma@student.edutrack.com | Digital Marketing 101 |
| Klaus Weber | klaus.weber@student.edutrack.com | Data Analysis with SQL |

_6 fila(s)._

**Lectura:** Hay **6 aprobaciones de 4 estudiantes distintos**. Marco Rossi y Klaus Weber aprobaron dos cursos cada uno; Emily Watson y Priya Sharma, uno. Intro to Python concentra 3 de las 6 aprobaciones.

## 3. Porcentaje de completado medio por instructor

**Tipo:** INNER JOIN + agregación  
**Pregunta:** Calcular el porcentaje de completado medio por instructor, ordenado de mayor a menor.

```sql
SELECT
    c.instructor_name,
    ROUND(AVG(e.completion_percentage), 2) AS avg_completion
FROM courses c
INNER JOIN enrollments e ON c.id = e.course_id
GROUP BY c.instructor_name
ORDER BY avg_completion DESC;
```

**Resultado:**

| instructor_name | avg_completion |
|---|---|
| Marta López | 66.14 |
| Carlos Vega | 40.00 |
| Lucia Prades | 36.50 |
| Pending assignment | 0.00 |

_4 fila(s)._

**Lectura:** Marta López lidera con **66,14 %** de completado medio, seguida de Carlos Vega (40,00 %) y Lucia Prades (36,50 %). "Pending assignment" no es un instructor real: es el valor que tienen los cursos sin instructor asignado, y sus alumnos están en **0 %** de avance, lo que sugiere que asignar instructor es urgente.

## 4. Estudiantes sin ninguna inscripción

**Tipo:** LEFT JOIN  
**Pregunta:** Encontrar todos los estudiantes que no tienen ninguna inscripción.

```sql
SELECT
    s.id,
    s.name,
    s.email
FROM students s
LEFT JOIN enrollments e ON s.id = e.student_id
WHERE e.id IS NULL;
```

**Resultado:**

| id | name | email |
|---|---|---|
| 8 | Giulia Romano | giulia.romano@student.edutrack.com |

_1 fila(s)._

**Lectura:** **1 estudiante**, Giulia Romano, se registró pero nunca se apuntó a un curso. Es una oportunidad de reactivación comercial.

## 5. Cursos sin ninguna inscripción

**Tipo:** LEFT JOIN  
**Pregunta:** Encontrar todos los cursos que no tienen ninguna inscripción.

```sql
SELECT
    c.id,
    c.title,
    c.category,
    c.instructor_name
FROM courses c
LEFT JOIN enrollments e ON c.id = e.course_id
WHERE e.id IS NULL;
```

**Resultado:**

| id | title | category | instructor_name |
|---|---|---|---|
| 7 | Email Campaigns | Marketing | Lucia Prades |

_1 fila(s)._

**Lectura:** **1 curso**, Email Campaigns (Marketing, Lucia Prades), no tiene inscritos. Es el candidato a archivar o a promocionar que menciona la responsable de operaciones.

## 6. Estudiantes inscritos en más de un curso

**Tipo:** Agregación (GROUP BY + HAVING)  
**Pregunta:** Contar cuántos cursos tiene inscrito cada estudiante; mostrar solo los inscritos en más de un curso.

```sql
SELECT
    s.name AS student_name,
    COUNT(DISTINCT e.course_id) AS total_courses
FROM students s
INNER JOIN enrollments e ON s.id = e.student_id
GROUP BY s.id, s.name
HAVING COUNT(DISTINCT e.course_id) > 1
ORDER BY total_courses DESC, s.name;
```

**Resultado:**

| student_name | total_courses |
|---|---|
| Emily Watson | 3 |
| Lucia Fernandes | 3 |
| Klaus Weber | 2 |
| Marco Rossi | 2 |
| Pierre Dubois | 2 |
| Priya Sharma | 2 |
| Yuki Nakamura | 2 |

_7 fila(s)._

**Lectura:** **7 de los 8 estudiantes** cursan más de un curso: Emily Watson y Lucia Fernandes llevan 3, y el resto 2. El filtro "más de uno" se aplica con `HAVING` porque actúa sobre grupos ya formados, no sobre filas.

## 7. Ingresos totales por categoría (precio actual del curso)

**Tipo:** Agregación  
**Pregunta:** Calcular los ingresos totales por categoría usando monthly_fee de courses, no el pago histórico de enrollments.

```sql
SELECT
    c.category,
    COUNT(e.id) AS total_enrollments,
    SUM(c.monthly_fee) AS total_revenue
FROM courses c
INNER JOIN enrollments e ON c.id = e.course_id
GROUP BY c.category
ORDER BY total_revenue DESC;
```

**Resultado:**

| category | total_enrollments | total_revenue |
|---|---|---|
| Programming | 7 | 409.93 |
| Data | 3 | 179.97 |
| Design | 4 | 169.96 |
| Marketing | 2 | 59.98 |

_4 fila(s)._

**Lectura:** **Programming es la categoría que más ingresa (409,93)**, seguida de Data (179,97), Design (169,96) y Marketing (59,98). El cálculo usa el precio actual del curso (`courses.monthly_fee`) por cada inscripción, como pide el enunciado, y no `enrollments.monthly_fee_paid`.

## 8. Estudiantes inscritos por instructor

**Tipo:** Agregación (LEFT JOIN)  
**Pregunta:** Mostrar cada instructor junto con el número de estudiantes inscritos actualmente en sus cursos.

```sql
SELECT
    c.instructor_name,
    COUNT(DISTINCT e.student_id) AS total_students
FROM courses c
LEFT JOIN enrollments e ON c.id = e.course_id
GROUP BY c.instructor_name
ORDER BY total_students DESC;
```

**Resultado:**

| instructor_name | total_students |
|---|---|
| Marta López | 6 |
| Carlos Vega | 3 |
| Lucia Prades | 2 |
| Pending assignment | 2 |

_4 fila(s)._

**Lectura:** Marta López atiende a **6 estudiantes distintos**, Carlos Vega a 3, y Lucia Prades y los cursos sin instructor a 2 cada uno. Se cuentan estudiantes distintos (`COUNT(DISTINCT ...)`), no inscripciones, y se usa `LEFT JOIN` para que aparezca cada instructor aunque no tuviera alumnos.

## 9. Inscripciones huérfanas de estudiante

**Tipo:** Integridad (LEFT JOIN)  
**Pregunta:** Comprobar si hay inscripciones cuyo student_id no corresponde a ningún estudiante existente.

```sql
SELECT
    e.*
FROM enrollments e
LEFT JOIN students s ON e.student_id = s.id
WHERE s.id IS NULL;
```

**Resultado:**

_0 filas: la consulta no devolvió resultados._

**Lectura:** **0 registros huérfanos.** La clave foránea `enrollments.student_id REFERENCES students(id)` impide crear inscripciones que apunten a estudiantes inexistentes. Por eso el INNER JOIN de la consulta 1 devolvió las 16 inscripciones completas.

## 10. Inscripciones huérfanas de curso

**Tipo:** Integridad (LEFT JOIN)  
**Pregunta:** Comprobar si hay inscripciones cuyo course_id no corresponde a ningún curso existente.

```sql
SELECT
    e.*
FROM enrollments e
LEFT JOIN courses c ON e.course_id = c.id
WHERE c.id IS NULL;
```

**Resultado:**

_0 filas: la consulta no devolvió resultados._

**Lectura:** **0 registros huérfanos.** Igual que en la consulta 9, la clave foránea `enrollments.course_id REFERENCES courses(id)` garantiza la integridad referencial.

## Respuestas a las preguntas de Operaciones

1. **¿Qué estudiantes están inscritos en más de un curso?** 7 de 8: Emily Watson y Lucia Fernandes (3 cursos cada una); Klaus Weber, Marco Rossi, Pierre Dubois, Priya Sharma y Yuki Nakamura (2 cada uno). _(Consulta 6)_
2. **¿Qué cursos no tienen ninguna inscripción?** Solo *Email Campaigns* (Marketing). Es candidato a archivar. _(Consulta 5)_
3. **¿Cuál es el porcentaje de completado medio por instructor?** Marta López 66,14 %, Carlos Vega 40,00 %, Lucia Prades 36,50 %; los cursos sin instructor asignado, 0,00 %. _(Consulta 3)_
4. **¿Qué estudiantes han aprobado al menos un curso?** Marco Rossi (Advanced Python e Intro to Python), Klaus Weber (Intro to Python y Data Analysis with SQL), Emily Watson (Intro to Python) y Priya Sharma (Digital Marketing 101). _(Consulta 2)_
5. **¿Hay inscripciones vinculadas a un estudiante o curso que ya no existe?** No: 0 registros huérfanos en ambos casos, garantizado por las claves foráneas. _(Consultas 9 y 10)_
6. **¿Qué categoría genera más ingresos con el precio actual del curso?** Programming, con 409,93. _(Consulta 7)_

## Recomendaciones

- **Asignar instructor a UI/UX Fundamentals**, que figura como "Pending assignment": sus 2 alumnos están en 0 % de avance.
- **Revisar *Email Campaigns***: sin inscripciones, se puede archivar o relanzar con promoción.
- **Contactar a Giulia Romano**: está registrada pero no se ha inscrito en ningún curso.
- **Seguimiento a inscripciones con 0 %** (UI/UX Fundamentals y Advanced Python de Lucia Fernandes) para evitar abandonos.
