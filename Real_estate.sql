/* Data analysis for a real estate agency
 * Ad hoc tasks
 *
 * Author: Harbunova Aliaksandra
 * Date:
*/

-- Task 1: Listing activity time
-- Identify anomalous values (outliers) using percentiles:
--hjhjhjh
-- Find the ids of listings that do not contain outliers; also keep missing data:

-- Identify anomalous values (outliers) using percentiles:

--name: Query 1
WITH limits AS (
    SELECT
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_DISC(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats
),
-- Find the ids of listings that do not contain outliers:
filtered_id AS(
    SELECT *
    FROM real_estate.flats
    WHERE
        total_area < (SELECT total_area_limit FROM limits)
        AND (rooms < (SELECT rooms_limit FROM limits) OR rooms IS NULL)
        AND (balcony < (SELECT balcony_limit FROM limits) OR balcony IS NULL)
        AND ((ceiling_height < (SELECT ceiling_height_limit_h FROM limits)
            AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)) OR ceiling_height IS NULL)
    ),
 --Split by Saint Petersburg / region, by period, and filter by city type
prep_data AS (
SELECT *,
    CASE
       WHEN city='Saint Petersburg'  THEN 'Saint Petersburg'
       ELSE 'Leningrad Oblast'
       END AS ct_obl,
    CASE
       WHEN days_exposition BETWEEN 1 AND 30  THEN 'up to a month'
       WHEN days_exposition BETWEEN 31 AND 90  THEN 'up to three months'
       WHEN days_exposition BETWEEN 91 AND 180  THEN 'up to six months'
       WHEN days_exposition >180  THEN 'more than six months'
       ELSE 'non category'
       END AS active_categoty,
       last_price/total_area AS cost_per_sq_metr
FROM filtered_id AS f_i
LEFT JOIN real_estate.advertisement AS a ON f_i.id= a.id
LEFT JOIN real_estate.city AS c ON c.city_id = f_i.city_id
LEFT JOIN real_estate.type AS t ON t.type_id = f_i.type_id
WHERE t.type = 'city'
    AND EXTRACT(YEAR FROM a.first_day_exposition) BETWEEN 2015 AND 2018
)
SELECT ct_obl,active_categoty,
		COUNT (*) AS total_ads,
		ROUND(COUNT (*)*100/SUM(COUNT(*)) OVER (PARTITION BY ct_obl),2) AS share_per_ct_obl,
		ROUND(AVG(cost_per_sq_metr::numeric),2) AS avg_cost_per_metr,
		ROUND(AVG(total_area::numeric),2) AS avg_total_area,
		PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY rooms) AS mid_rooms,
		PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY ceiling_height) AS mid_ceil,
		PERCENTILE_DISC(0.5) WITHIN GROUP (ORDER BY floors_total) AS mid_floor,
		ROUND(AVG (kitchen_area::numeric),2) AS avg_kitch,
		ROUND(AVG(parks_around3000::numeric),2) AS avg_parks,
		SUM(CASE WHEN rooms = 1 THEN 1 ELSE 0 END)/ COUNT(*)*100 AS studia
FROM prep_data
GROUP BY ct_obl, active_categoty
ORDER BY ct_obl, active_categoty;


-- Task 2: Seasonality of listings
-- Identify anomalous values (outliers) using percentiles:

-- Find the ids of listings that do not contain outliers; also keep missing data:

-- Continue the query here
-- Use the listing ids (CTE filtered_id) that do not contain outliers when analyzing the data

----name: Query 2
set lc_time = 'ru_RU';
WITH limits AS (
    SELECT
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY total_area) AS total_area_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY rooms) AS rooms_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY balcony) AS balcony_limit,
        PERCENTILE_DISC(0.99) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_h,
        PERCENTILE_DISC(0.01) WITHIN GROUP (ORDER BY ceiling_height) AS ceiling_height_limit_l
    FROM real_estate.flats
),
filtered_id AS (
    SELECT id
    FROM real_estate.flats
    WHERE
        total_area < (SELECT total_area_limit FROM limits)
        AND (rooms < (SELECT rooms_limit FROM limits) OR rooms IS NULL)
        AND (balcony < (SELECT balcony_limit FROM limits) OR balcony IS NULL)
        AND ((ceiling_height < (SELECT ceiling_height_limit_h FROM limits)
            AND ceiling_height > (SELECT ceiling_height_limit_l FROM limits)) OR ceiling_height IS NULL)
),
publ AS (
    SELECT
        EXTRACT(MONTH FROM a.first_day_exposition) AS num_month,
        TO_CHAR(a.first_day_exposition, 'TMMonth') AS month_name,
        COUNT(*) AS count_publication,
        AVG(a.last_price / fl.total_area) AS avg_cost_per_metr,
        AVG(fl.total_area) AS avg_total_area
    FROM real_estate.advertisement AS a
    JOIN filtered_id AS f_i ON a.id = f_i.id
    JOIN real_estate.flats AS fl ON f_i.id = fl.id
    JOIN real_estate.type AS t ON t.type_id = fl.type_id
    WHERE EXTRACT(YEAR FROM a.first_day_exposition) BETWEEN 2015 AND 2018
        AND t.type = 'city'
    GROUP BY EXTRACT(MONTH FROM a.first_day_exposition),
             TO_CHAR(a.first_day_exposition, 'TMMonth')
),
sniyat AS (
    SELECT
        EXTRACT(MONTH FROM a.first_day_exposition + a.days_exposition * INTERVAL '1 day') AS num_month_snt,
        TO_CHAR(a.first_day_exposition + a.days_exposition * INTERVAL '1 day', 'TMMonth') AS month_name_snt,
        COUNT(*) AS count_snt_publication,
        AVG(a.last_price / fl.total_area) AS avg_cost_per_metr_snt,
        AVG(fl.total_area) AS avg_total_area_snt
    FROM real_estate.advertisement AS a
    JOIN filtered_id AS f_i ON a.id = f_i.id
    JOIN real_estate.flats AS fl ON f_i.id = fl.id
    JOIN real_estate.type AS t ON t.type_id = fl.type_id
    WHERE EXTRACT(YEAR FROM a.first_day_exposition) BETWEEN 2015 AND 2018  -- filter by publication date!
        AND a.days_exposition IS NOT NULL
        AND t.type = 'city'
    GROUP BY EXTRACT(MONTH FROM a.first_day_exposition + a.days_exposition * INTERVAL '1 day'),
             TO_CHAR(a.first_day_exposition + a.days_exposition * INTERVAL '1 day', 'TMMonth')
)
SELECT
    p.month_name,
    p.count_publication,
    p.avg_cost_per_metr,
    p.avg_total_area,
    s.count_snt_publication,
    s.avg_cost_per_metr_snt,
    s.avg_total_area_snt
FROM publ AS p
JOIN sniyat AS s ON p.num_month = s.num_month_snt
ORDER BY p.num_month;