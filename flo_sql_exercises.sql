-- FLO SQL Alıştırmaları
-- PostgreSQL


-- 1. Customers isimli bir veritabanı ve verilen veri setindeki değişkenleri
--    içerecek FLO isimli bir tablo oluşturunuz.

CREATE DATABASE customers;

\c customers

DROP TABLE IF EXISTS flo;

CREATE TABLE flo (
    master_id TEXT,
    order_channel TEXT,
    last_order_channel TEXT,
    first_order_date DATE,
    last_order_date DATE,
    last_order_date_online DATE,
    last_order_date_offline DATE,
    order_num_total_ever_online NUMERIC,
    order_num_total_ever_offline NUMERIC,
    customer_value_total_ever_offline NUMERIC,
    customer_value_total_ever_online NUMERIC,
    interested_in_categories_12 TEXT,
    store_type TEXT
);

\copy flo FROM 'flo_data_20k.csv' DELIMITER ',' CSV HEADER;

SELECT COUNT(*) FROM flo;


-- 2. Kaç farklı müşterinin alışveriş yaptığını gösterecek sorguyu yazınız.

SELECT COUNT(DISTINCT master_id) AS musteri_sayisi
FROM flo;


-- 3. Toplam yapılan alışveriş sayısı ve ciroyu getirecek sorguyu yazınız.

SELECT
    SUM(order_num_total_ever_online + order_num_total_ever_offline) AS toplam_alisveris,
    ROUND(SUM(customer_value_total_ever_online + customer_value_total_ever_offline), 2) AS toplam_ciro
FROM flo;


-- 4. Alışveriş başına ortalama ciroyu getirecek sorguyu yazınız.

SELECT
    ROUND(
        SUM(customer_value_total_ever_online + customer_value_total_ever_offline)
        / SUM(order_num_total_ever_online + order_num_total_ever_offline), 2
    ) AS alisveris_basina_ortalama_ciro
FROM flo;


-- 5. En son alışveriş yapılan kanal (last_order_channel) üzerinden yapılan
--    alışverişlerin toplam ciro ve alışveriş sayılarını getirecek sorguyu yazınız.

SELECT
    last_order_channel,
    SUM(order_num_total_ever_online + order_num_total_ever_offline) AS alisveris_sayisi,
    ROUND(SUM(customer_value_total_ever_online + customer_value_total_ever_offline), 2) AS toplam_ciro
FROM flo
GROUP BY last_order_channel
ORDER BY toplam_ciro DESC;


-- 6. Store type kırılımında elde edilen toplam ciroyu getiren sorguyu yazınız.

SELECT
    store_type,
    ROUND(SUM(customer_value_total_ever_online + customer_value_total_ever_offline), 2) AS toplam_ciro
FROM flo
GROUP BY store_type
ORDER BY toplam_ciro DESC;


-- 7. Yıl kırılımında alışveriş sayılarını getirecek sorguyu yazınız
--    (Yıl olarak müşterinin ilk alışveriş tarihi (first_order_date) yılını baz alınız)

SELECT
    EXTRACT(YEAR FROM first_order_date)::INT AS yil,
    SUM(order_num_total_ever_online + order_num_total_ever_offline) AS alisveris_sayisi
FROM flo
GROUP BY yil
ORDER BY yil;


-- 8. En son alışveriş yapılan kanal kırılımında alışveriş başına ortalama
--    ciroyu hesaplayacak sorguyu yazınız.

SELECT
    last_order_channel,
    ROUND(
        SUM(customer_value_total_ever_online + customer_value_total_ever_offline)
        / SUM(order_num_total_ever_online + order_num_total_ever_offline), 2
    ) AS ortalama_ciro
FROM flo
GROUP BY last_order_channel
ORDER BY ortalama_ciro DESC;


-- 9. Son 12 ayda en çok ilgi gören kategoriyi getiren sorguyu yazınız.
-- kategoriler [KADIN, AKTIFSPOR] gibi tek hücrede duruyor, köşeli parantezi
-- atıp virgülden bölüyoruz

SELECT
    TRIM(kategori) AS kategori,
    COUNT(*) AS musteri_sayisi
FROM flo,
     UNNEST(STRING_TO_ARRAY(TRIM(BOTH '[]' FROM interested_in_categories_12), ',')) AS kategori
WHERE TRIM(kategori) <> ''
GROUP BY TRIM(kategori)
ORDER BY musteri_sayisi DESC
LIMIT 1;


-- 10. En çok tercih edilen store_type bilgisini getiren sorguyu yazınız.

SELECT
    store_type,
    COUNT(*) AS musteri_sayisi
FROM flo
GROUP BY store_type
ORDER BY musteri_sayisi DESC
LIMIT 1;


-- 11. En son alışveriş yapılan kanal (last_order_channel) bazında, en çok ilgi
--     gören kategoriyi ve bu kategoriden ne kadarlık alışveriş yapıldığını
--     getiren sorguyu yazınız.

WITH kategoriler AS (
    SELECT
        last_order_channel,
        TRIM(kategori) AS kategori,
        customer_value_total_ever_online + customer_value_total_ever_offline AS ciro
    FROM flo,
         UNNEST(STRING_TO_ARRAY(TRIM(BOTH '[]' FROM interested_in_categories_12), ',')) AS kategori
    WHERE TRIM(kategori) <> ''
),
siralama AS (
    SELECT
        last_order_channel,
        kategori,
        COUNT(*) AS musteri_sayisi,
        ROUND(SUM(ciro), 2) AS toplam_ciro,
        ROW_NUMBER() OVER (PARTITION BY last_order_channel ORDER BY COUNT(*) DESC) AS sira
    FROM kategoriler
    GROUP BY last_order_channel, kategori
)
SELECT
    last_order_channel,
    kategori,
    musteri_sayisi,
    toplam_ciro
FROM siralama
WHERE sira = 1
ORDER BY toplam_ciro DESC;


-- 12. En çok alışveriş yapan kişinin ID' sini getiren sorguyu yazınız.

SELECT master_id, toplam_alisveris
FROM (
    SELECT
        master_id,
        order_num_total_ever_online + order_num_total_ever_offline AS toplam_alisveris,
        RANK() OVER (ORDER BY order_num_total_ever_online + order_num_total_ever_offline DESC) AS sira
    FROM flo
) t
WHERE sira = 1;


-- 13. En çok alışveriş yapan kişinin alışveriş başına ortalama cirosunu ve
--     alışveriş yapma gün ortalamasını (alışveriş sıklığını) getiren sorguyu yazınız.
-- sıklık = ilk ve son alışveriş arasındaki gün / alışveriş sayısı

SELECT
    master_id,
    order_num_total_ever_online + order_num_total_ever_offline AS toplam_alisveris,
    ROUND(
        (customer_value_total_ever_online + customer_value_total_ever_offline)
        / (order_num_total_ever_online + order_num_total_ever_offline), 2
    ) AS ortalama_ciro,
    ROUND(
        (last_order_date - first_order_date)::NUMERIC
        / (order_num_total_ever_online + order_num_total_ever_offline), 2
    ) AS alisveris_sikligi_gun
FROM flo
ORDER BY toplam_alisveris DESC
LIMIT 1;


-- 14. En çok alışveriş yapan (ciro bazında) ilk 100 kişinin alışveriş yapma gün
--     ortalamasını (alışveriş sıklığını) getiren sorguyu yazınız.
-- burada sıralama ciroya göre, 12-13'teki gibi adet değil

WITH ilk_100 AS (
    SELECT
        master_id,
        first_order_date,
        last_order_date,
        order_num_total_ever_online + order_num_total_ever_offline AS toplam_alisveris,
        customer_value_total_ever_online + customer_value_total_ever_offline AS toplam_ciro
    FROM flo
    ORDER BY toplam_ciro DESC
    LIMIT 100
)
SELECT
    master_id,
    ROUND(toplam_ciro, 2) AS toplam_ciro,
    toplam_alisveris,
    ROUND((last_order_date - first_order_date)::NUMERIC / toplam_alisveris, 2) AS alisveris_sikligi_gun
FROM ilk_100
ORDER BY toplam_ciro DESC;


-- 15. En son alışveriş yapılan kanal (last_order_channel) kırılımında en çok
--     alışveriş yapan müşteriyi getiren sorguyu yazınız.

WITH siralama AS (
    SELECT
        last_order_channel,
        master_id,
        order_num_total_ever_online + order_num_total_ever_offline AS toplam_alisveris,
        customer_value_total_ever_online + customer_value_total_ever_offline AS toplam_ciro,
        ROW_NUMBER() OVER (
            PARTITION BY last_order_channel
            ORDER BY order_num_total_ever_online + order_num_total_ever_offline DESC
        ) AS sira
    FROM flo
)
SELECT
    last_order_channel,
    master_id,
    toplam_alisveris,
    ROUND(toplam_ciro, 2) AS toplam_ciro
FROM siralama
WHERE sira = 1
ORDER BY toplam_alisveris DESC;


-- 16. En son alışveriş yapan kişinin ID' sini getiren sorguyu yazınız.
--     (Max son tarihte birden fazla alışveriş yapan ID bulunmakta. Bunları da getiriniz.)

SELECT
    master_id,
    last_order_date
FROM flo
WHERE last_order_date = (SELECT MAX(last_order_date) FROM flo)
ORDER BY master_id;
