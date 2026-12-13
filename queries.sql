-- =====================================================================
-- Auditoría de Datos en EduTrack — Tablas Relacionadas
-- Autor: Francisco García · Base: Supabase (edutrack_v2.sql)
-- Reglas: cada consulta usa al menos un JOIN; sin subconsultas.
-- =====================================================================

-- ---------------------------------------------------------------------
-- INNER JOIN
-- ---------------------------------------------------------------------

-- 1. Todas las inscripciones con el nombre del estudiante, el título del
--    curso y su porcentaje de completado.
SELECT
    s.name AS student_name,
    c.title AS course_title,
    e.completion_percentage
FROM enrollments e
INNER JOIN students s ON e.student_id = s.id
INNER JOIN courses c ON e.course_id = c.id;

-- 2. Nombre y email de los estudiantes que aprobaron al menos un curso,
--    junto con el título del curso que aprobaron.
SELECT DISTINCT
    s.name AS student_name,
    s.email,
    c.title AS course_title
FROM enrollments e
INNER JOIN students s ON e.student_id = s.id
INNER JOIN courses c ON e.course_id = c.id
WHERE e.passed = TRUE;

-- 3. Porcentaje de completado medio por instructor, de mayor a menor.
SELECT
    c.instructor_name,
    ROUND(AVG(e.completion_percentage), 2) AS avg_completion
FROM courses c
INNER JOIN enrollments e ON c.id = e.course_id
GROUP BY c.instructor_name
ORDER BY avg_completion DESC;

-- ---------------------------------------------------------------------
-- LEFT JOIN (detección de datos faltantes)
-- ---------------------------------------------------------------------

-- 4. Estudiantes que no tienen ninguna inscripción (se registraron pero
--    nunca se apuntaron a un curso).
SELECT
    s.id,
    s.name,
    s.email
FROM students s
LEFT JOIN enrollments e ON s.id = e.student_id
WHERE e.id IS NULL;

-- 5. Cursos que no tienen ninguna inscripción (existen en el catálogo
--    pero nadie se ha apuntado).
SELECT
    c.id,
    c.title,
    c.category,
    c.instructor_name
FROM courses c
LEFT JOIN enrollments e ON c.id = e.course_id
WHERE e.id IS NULL;

-- ---------------------------------------------------------------------
-- Agregación entre tablas
-- ---------------------------------------------------------------------

-- 6. Número de cursos en los que está inscrito cada estudiante; solo los
--    estudiantes inscritos en más de un curso (GROUP BY + HAVING).
SELECT
    s.name AS student_name,
    COUNT(DISTINCT e.course_id) AS total_courses
FROM students s
INNER JOIN enrollments e ON s.id = e.student_id
GROUP BY s.id, s.name
HAVING COUNT(DISTINCT e.course_id) > 1
ORDER BY total_courses DESC, s.name;

-- 7. Ingresos totales por categoría usando el precio actual del curso
--    (courses.monthly_fee), no el pago histórico de enrollments.
SELECT
    c.category,
    COUNT(e.id) AS total_enrollments,
    SUM(c.monthly_fee) AS total_revenue
FROM courses c
INNER JOIN enrollments e ON c.id = e.course_id
GROUP BY c.category
ORDER BY total_revenue DESC;

-- 8. Cada instructor junto con el número de estudiantes inscritos
--    actualmente en sus cursos (estudiantes distintos).
SELECT
    c.instructor_name,
    COUNT(DISTINCT e.student_id) AS total_students
FROM courses c
LEFT JOIN enrollments e ON c.id = e.course_id
GROUP BY c.instructor_name
ORDER BY total_students DESC;

-- ---------------------------------------------------------------------
-- Integridad de datos
-- ---------------------------------------------------------------------

-- 9. Inscripciones cuyo student_id no corresponde a ningún estudiante
--    existente (registros huérfanos).
SELECT
    e.*
FROM enrollments e
LEFT JOIN students s ON e.student_id = s.id
WHERE s.id IS NULL;

-- 10. Inscripciones cuyo course_id no corresponde a ningún curso
--     existente (registros huérfanos).
SELECT
    e.*
FROM enrollments e
LEFT JOIN courses c ON e.course_id = c.id
WHERE c.id IS NULL;
