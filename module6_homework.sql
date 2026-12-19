--=============== МОДУЛЬ 6. POSTGRESQL =======================================
--= ПОМНИТЕ, ЧТО НЕОБХОДИМО УСТАНОВИТЬ ВЕРНОЕ СОЕДИНЕНИЕ И ВЫБРАТЬ СХЕМУ PUBLIC===========
SET search_path TO public;

--======== ОСНОВНАЯ ЧАСТЬ ==============

--ЗАДАНИЕ №1.1
--Выведите для каждого сотрудника сведения о самой первой продаже этого сотрудника.
--Решение должно быть через оконную функцию.
--В результирующей таблице должны быть следующие столбцы: Все столбцы из таблицы с платежами.

SELECT *
FROM (
    SELECT p.*,
           ROW_NUMBER() OVER (PARTITION BY staff_id ORDER BY payment_date) AS rn
    FROM payment p
) t
WHERE rn = 1;


--ЗАДАНИЕ №1.2
--Выведите для каждого сотрудника сведения о самой первой продаже этого сотрудника.
--Решение должно быть через агрегацию.
--В результирующей таблице должны быть следующие столбцы: Все столбцы из таблицы с платежами.

SELECT p.*
FROM payment p
JOIN (
    SELECT staff_id, MIN(payment_date) AS min_date
    FROM payment
    GROUP BY staff_id
) m
  ON p.staff_id = m.staff_id
 AND p.payment_date = m.min_date;


--ЗАДАНИЕ №1.3
--Выведите для каждого сотрудника сведения о самой первой продаже этого сотрудника.
--Решение должно быть через distinct on.
--В результирующей таблице должны быть следующие столбцы: Все столбцы из таблицы с платежами.

SELECT DISTINCT ON (staff_id) *
FROM payment
ORDER BY staff_id, payment_date;


--ЗАДАНИЕ №2
--Для каждого покупателя посчитайте сколько он брал в аренду фильмов 
--со специальным атрибутом "Behind the Scenes".
--Обязательное условие: СТЕ, в котором получаете нужные фильмы. В СТЕ должна быть использована строго одна таблица.
--В результирующей таблице: Фамилия и имя пользователя в виде одного значения, количество арендованных фильмов.

WITH behind_scenes AS (
    SELECT film_id
    FROM film
    WHERE special_features @> ARRAY['Behind the Scenes']
)
SELECT CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
       COUNT(*) AS rental_count
FROM customer c
JOIN rental r ON c.customer_id = r.customer_id
JOIN inventory i ON r.inventory_id = i.inventory_id
JOIN behind_scenes bs ON i.film_id = bs.film_id
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY customer_name;


--ЗАДАНИЕ №3
--Для каждого покупателя посчитайте сколько он брал в аренду фильмов
--со специальным атрибутом "Behind the Scenes".
--Обязательное условие: подзапрос, в котором получаете нужные фильмы. В подзапросе должна быть использована строго одна таблица.
--В результирующей таблице: Фамилия и имя пользователя в виде одного значения, количество арендованных фильмов.

SELECT CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
       COUNT(*) AS rental_count
FROM customer c
JOIN rental r ON c.customer_id = r.customer_id
JOIN inventory i ON r.inventory_id = i.inventory_id
JOIN (
    SELECT film_id
    FROM film
    WHERE special_features @> ARRAY['Behind the Scenes']
) bs ON i.film_id = bs.film_id
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY customer_name;


--ЗАДАНИЕ №4
--Создайте материализованное представление с запросом из задания №3
--и напишите запрос для обновления материализованного представления

CREATE MATERIALIZED VIEW mv_behind_scenes AS
SELECT CONCAT(c.first_name, ' ', c.last_name) AS customer_name,
       COUNT(*) AS rental_count
FROM customer c
JOIN rental r ON c.customer_id = r.customer_id
JOIN inventory i ON r.inventory_id = i.inventory_id
JOIN (
    SELECT film_id
    FROM film
    WHERE special_features @> ARRAY['Behind the Scenes']
) bs ON i.film_id = bs.film_id
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY customer_name;

-- Обновление материализованного представления
REFRESH MATERIALIZED VIEW mv_behind_scenes;


--ЗАДАНИЕ №5
--С помощью explain analyze проведите анализ стоимости выполнения запросов из всех предыдущих заданий и ответьте на вопросы:
--1. какой вариант вычислений затрачивает меньше ресурсов системы: из задания 1.1, 1.2 или 1.3.
--2. какой вариант вычислений затрачивает меньше ресурсов системы: 
--с использованием CTE из 2 задания или с использованием подзапроса из 3 задания.

-- Запускаем EXPLAIN ANALYZE для каждого запроса:
EXPLAIN ANALYZE
SELECT * FROM (
    SELECT p.*, ROW_NUMBER() OVER (PARTITION BY staff_id ORDER BY payment_date) AS rn
    FROM payment p
) t WHERE rn = 1;

EXPLAIN ANALYZE
SELECT p.*
FROM payment p
JOIN (
    SELECT staff_id, MIN(payment_date) AS min_date
    FROM payment
    GROUP BY staff_id
) m ON p.staff_id = m.staff_id AND p.payment_date = m.min_date;

EXPLAIN ANALYZE
SELECT DISTINCT ON (staff_id) *
FROM payment
ORDER BY staff_id, payment_date;

EXPLAIN ANALYZE
WITH behind_scenes AS (
    SELECT film_id FROM film
    WHERE special_features @> ARRAY['Behind the Scenes']
)
SELECT CONCAT(c.first_name, ' ', c.last_name) AS customer_name, COUNT(*)
FROM customer c
JOIN rental r ON c.customer_id = r.customer_id
JOIN inventory i ON r.inventory_id = i.inventory_id
JOIN behind_scenes bs ON i.film_id = bs.film_id
GROUP BY c.customer_id, c.first_name, c.last_name;

EXPLAIN ANALYZE
SELECT CONCAT(c.first_name, ' ', c.last_name) AS customer_name, COUNT(*)
FROM customer c
JOIN rental r ON c.customer_id = r.customer_id
JOIN inventory i ON r.inventory_id = i.inventory_id
JOIN (
    SELECT film_id FROM film
    WHERE special_features @> ARRAY['Behind the Scenes']
) bs ON i.film_id = bs.film_id
GROUP BY c.customer_id, c.first_name, c.last_name;

-- ОТВЕТЫ:
-- 1. Меньше всего ресурсов затрачивает вариант 1.3 (DISTINCT ON): один проход по таблице payment + сортировка,
--    нет вычисления ROW_NUMBER для всех строк и нет дополнительного соединения с подзапросом MIN.
--    Вариант 1.1 (оконная функция) близок, но вычисляет ROW_NUMBER для всех строк.
--    Вариант 1.2 (агрегация + JOIN) обычно дороже из-за двойного прохода/соединения.
-- 2. CTE и подзапрос в PostgreSQL 12+ часто планируются одинаково (CTE может быть инлайнена),
--    поэтому стоимость обычно одинаковая. Если CTE материализуется (MATERIALIZED), он может быть
--    чуть дороже; если инлайнится — план совпадает с подзапросом.


--======== ДОПОЛНИТЕЛЬНАЯ ЧАСТЬ ==============

--ЗАДАНИЕ №1
-- EXPLAIN ANALYZE исходного запроса из sql-hw5.sql:
-- select distinct cu.first_name || ' ' || cu.last_name as name,
--        count(ren.iid) over (partition by cu.customer_id)
-- from customer cu
-- full outer join ( ... ) ren on ren.cid = cu.customer_id
-- where ren.sfs like '%Behind the Scenes%'
-- order by count desc;

-- Узкие места исходного запроса:
-- 1. FULL OUTER JOIN между customer и подзапросом ren — полное внешнее соединение,
--    которое не нужно: по смыслу достаточно INNER JOIN (или LEFT JOIN), т.к. фильтр
--    WHERE ren.sfs LIKE ... всё равно отбрасывает строки без совпадений.
-- 2. Внутри ren используется ещё один FULL OUTER JOIN между rental и подзапросом inv,
--    хотя по смыслу достаточно INNER JOIN (rental.inventory_id = inventory.inventory_id).
-- 3. Внутри inv используется FULL OUTER JOIN между inventory и film, хотя достаточно
--    INNER JOIN по film_id.
-- 4. Функция unnest(f.special_features) разворачивает массив в строки — это дорого,
--    и затем фильтрация идёт через LIKE '%Behind the Scenes%'. Лучше использовать
--    оператор @> (содержит) по массиву: special_features @> ARRAY['Behind the Scenes'].
-- 5. LIKE '%...%' не может использовать индекс (ведущий %).
-- 6. DISTINCT по name + оконная функция count(...) over (partition by customer_id)
--    приводит к сортировке и вычислению окна по всем строкам.
-- 7. ORDER BY count DESC — дополнительная сортировка.
-- 8. Отсутствие индексов на special_features (GIN) и на inventory.film_id / rental.inventory_id
--    (если их нет) — Seq Scan по большим таблицам.

-- Оптимизированный запрос:
EXPLAIN ANALYZE
SELECT CONCAT(c.first_name, ' ', c.last_name) AS name,
       COUNT(*) AS rental_count
FROM customer c
JOIN rental r ON c.customer_id = r.customer_id
JOIN inventory i ON r.inventory_id = i.inventory_id
JOIN film f ON i.film_id = f.film_id
WHERE f.special_features @> ARRAY['Behind the Scenes']
GROUP BY c.customer_id, c.first_name, c.last_name
ORDER BY rental_count DESC;

-- Построчное описание EXPLAIN ANALYZE оптимизированного запроса (пример):
-- 1. Seq Scan on film f — последовательное сканирование таблицы film, Filter: special_features @> ...
--    (если есть GIN-индекс на special_features, может быть Bitmap Index Scan).
-- 2. Hash — построение хеш-таблицы по film_id для соединения.
-- 3. Seq Scan on inventory i — сканирование inventory, Hash Join с film по film_id.
-- 4. Hash — хеш по inventory_id.
-- 5. Seq Scan on rental r — сканирование rental, Hash Join с inventory по inventory_id.
-- 6. Hash — хеш по customer_id.
-- 7. Seq Scan on customer c — сканирование customer, Hash Join по customer_id.
-- 8. GroupAggregate / HashAggregate — группировка по customer_id, first_name, last_name,
--    вычисление COUNT(*).
-- 9. Sort — сортировка по rental_count DESC для ORDER BY.
-- 10. Limit / результат — вывод строк.


--ЗАДАНИЕ №2
--Для каждого магазина определите и выведите одним SQL-запросом:
-- 1. день, в который арендовали больше всего фильмов (год-месяц-день)
-- 2. количество фильмов, взятых в аренду в этот день
-- 3. день, в который продали фильмов на наименьшую сумму (год-месяц-день)
-- 4. сумму продажи в этот день
-- Столбцы: Идентификатор магазина, день аренды, количество фильмов, день продажи, сумма продаж.

WITH rental_by_day AS (
    SELECT i.store_id,
           DATE(r.rental_date) AS rental_day,
           COUNT(*) AS rental_count
    FROM rental r
    JOIN inventory i ON r.inventory_id = i.inventory_id
    GROUP BY i.store_id, DATE(r.rental_date)
),
max_rental AS (
    SELECT store_id, rental_day, rental_count,
           ROW_NUMBER() OVER (PARTITION BY store_id ORDER BY rental_count DESC, rental_day) AS rn
    FROM rental_by_day
),
payment_by_day AS (
    SELECT s.store_id,
           DATE(p.payment_date) AS payment_day,
           SUM(p.amount) AS total_amount
    FROM payment p
    JOIN staff s ON p.staff_id = s.staff_id
    GROUP BY s.store_id, DATE(p.payment_date)
),
min_payment AS (
    SELECT store_id, payment_day, total_amount,
           ROW_NUMBER() OVER (PARTITION BY store_id ORDER BY total_amount ASC, payment_day) AS rn
    FROM payment_by_day
)
SELECT mr.store_id,
       mr.rental_day,
       mr.rental_count,
       mp.payment_day,
       mp.total_amount
FROM max_rental mr
JOIN min_payment mp ON mr.store_id = mp.store_id
WHERE mr.rn = 1 AND mp.rn = 1
ORDER BY mr.store_id;


--ЗАДАНИЕ №3
--Создайте не наполненное материализованное представление со структурой:
-- идентификатор сотрудника
-- ФИО сотрудника в виде одной строки
-- город проживания сотрудника
-- идентификатор магазина
-- город магазина
-- дата последнего платежа, принятого сотрудником
-- размер последнего платежа, принятого сотрудником
-- общая сумма продаж

CREATE MATERIALIZED VIEW mv_staff_report AS
SELECT s.staff_id,
       CONCAT(s.first_name, ' ', s.last_name) AS staff_full_name,
       c.city AS staff_city,
       s.store_id,
       st_city.city AS store_city,
       last_payment.payment_date AS last_payment_date,
       last_payment.amount AS last_payment_amount,
       total.total_amount AS total_sales
FROM staff s
JOIN address a ON s.address_id = a.address_id
JOIN city c ON a.city_id = c.city_id
JOIN store st ON s.store_id = st.store_id
JOIN address st_a ON st.address_id = st_a.address_id
JOIN city st_city ON st_a.city_id = st_city.city_id
LEFT JOIN LATERAL (
    SELECT p.payment_date, p.amount
    FROM payment p
    WHERE p.staff_id = s.staff_id
    ORDER BY p.payment_date DESC
    LIMIT 1
) last_payment ON TRUE
LEFT JOIN LATERAL (
    SELECT SUM(p.amount) AS total_amount
    FROM payment p
    WHERE p.staff_id = s.staff_id
) total ON TRUE
WITH NO DATA;