USE olist_ecommerce;

-- ============================================================================
-- 1. VERİ DOĞRULAMA: Yüklü Tabloların Satır Sayıları
-- ============================================================================
SELECT 'customers' AS tablo, COUNT(*) AS satir_sayisi FROM olist_customers_dataset
UNION ALL SELECT 'sellers', COUNT(*) FROM olist_sellers_dataset
UNION ALL SELECT 'translation', COUNT(*) FROM product_category_name_translation
UNION ALL SELECT 'products', COUNT(*) FROM olist_products_dataset
UNION ALL SELECT 'orders', COUNT(*) FROM olist_orders_dataset
UNION ALL SELECT 'order_items', COUNT(*) FROM olist_order_items_dataset
UNION ALL SELECT 'payments', COUNT(*) FROM olist_order_payments_dataset;


-- ============================================================================
-- 2. GENEL SATIŞ ÖZETİ (KPI): Toplam Sipariş, Benzersiz Müşteri ve Ciro
-- ============================================================================
SELECT 
    COUNT(DISTINCT o.order_id) AS toplam_siparis,
    COUNT(DISTINCT c.customer_unique_id) AS benzersiz_musteri,
    ROUND(SUM(oi.price), 2) AS toplam_urun_cirosu,
    ROUND(SUM(oi.freight_value), 2) AS toplam_kargo_geliri,
    ROUND(SUM(oi.price) / COUNT(DISTINCT o.order_id), 2) AS ortalama_sepet_tutari
FROM olist_orders_dataset o
JOIN olist_customers_dataset c ON o.customer_id = c.customer_id
JOIN olist_order_items_dataset oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered';


-- ============================================================================
-- 3. EN ÇOK SATAN KATEGORİLER (Çoklu JOIN - İlk 10 Kategori)
-- ============================================================================
SELECT 
    COALESCE(t.product_category_name_english, p.product_category_name, 'Uncategorized') AS kategori,
    COUNT(DISTINCT oi.order_id) AS siparis_sayisi,
    COUNT(oi.order_item_id) AS satilan_urun_adedi,
    ROUND(SUM(oi.price), 2) AS toplam_ciro,
    ROUND(AVG(oi.price), 2) AS ortalama_urun_fiyati
FROM olist_order_items_dataset oi
JOIN olist_orders_dataset o ON oi.order_id = o.order_id
JOIN olist_products_dataset p ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation t 
    ON p.product_category_name = t.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY kategori
ORDER BY toplam_ciro DESC
LIMIT 10;


-- ============================================================================
-- 4. EN ÇOK CİRO GETİREN İLK 15 ÜRÜN (JOIN + Aggregations)
-- ============================================================================
SELECT 
    oi.product_id,
    COALESCE(t.product_category_name_english, p.product_category_name) AS kategori,
    COUNT(oi.order_item_id) AS satis_adedi,
    ROUND(SUM(oi.price), 2) AS toplam_ciro
FROM olist_order_items_dataset oi
JOIN olist_orders_dataset o ON oi.order_id = o.order_id
JOIN olist_products_dataset p ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation t 
    ON p.product_category_name = t.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY oi.product_id, kategori
ORDER BY toplam_ciro DESC
LIMIT 15;


-- ============================================================================
-- 5. AYLIK CİRO TRENDİ VE BİR ÖNCEKİ AYA GÖRE BÜYÜME ORANI (CTE + LAG)
-- ============================================================================
WITH aylik_satis AS (
    SELECT 
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS ay,
        COUNT(DISTINCT o.order_id) AS siparis_sayisi,
        ROUND(SUM(oi.price), 2) AS aylik_ciro
    FROM olist_orders_dataset o
    JOIN olist_order_items_dataset oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY ay
)
SELECT 
    ay,
    siparis_sayisi,
    aylik_ciro,
    LAG(aylik_ciro) OVER (ORDER BY ay) AS onceki_ay_ciro,
    ROUND(
        (aylik_ciro - LAG(aylik_ciro) OVER (ORDER BY ay)) 
        / LAG(aylik_ciro) OVER (ORDER BY ay) * 100, 2
    ) AS aylik_buyume_yuzdesi
FROM aylik_satis
ORDER BY ay;


-- ============================================================================
-- 6. HER KATEGORİNİN EN ÇOK SATAN İLK 3 ÜRÜNÜ (CTE + ROW_NUMBER)
-- ============================================================================
WITH urun_ciro AS (
    SELECT 
        COALESCE(t.product_category_name_english, p.product_category_name) AS kategori,
        oi.product_id,
        COUNT(oi.order_item_id) AS satis_adedi,
        ROUND(SUM(oi.price), 2) AS toplam_ciro
    FROM olist_order_items_dataset oi
    JOIN olist_orders_dataset o ON oi.order_id = o.order_id
    JOIN olist_products_dataset p ON oi.product_id = p.product_id
    LEFT JOIN product_category_name_translation t 
        ON p.product_category_name = t.product_category_name
    WHERE o.order_status = 'delivered'
      AND p.product_category_name IS NOT NULL
    GROUP BY kategori, oi.product_id
),
sirali_urunler AS (
    SELECT 
        kategori,
        product_id,
        satis_adedi,
        toplam_ciro,
        ROW_NUMBER() OVER (PARTITION BY kategori ORDER BY toplam_ciro DESC) AS kategori_sirasi
    FROM urun_ciro
)
SELECT 
    kategori,
    kategori_sirasi,
    product_id,
    satis_adedi,
    toplam_ciro
FROM sirali_urunler
WHERE kategori_sirasi <= 3
ORDER BY kategori, kategori_sirasi;


-- ============================================================================
-- 7. EYALETLERE GÖRE EN YÜKSEK CİROLU İLK 3 SATICI (ROW_NUMBER + JOIN)
-- ============================================================================
WITH satici_performans AS (
    SELECT 
        s.seller_state AS eyalet,
        s.seller_id,
        COUNT(DISTINCT oi.order_id) AS siparis_sayisi,
        ROUND(SUM(oi.price), 2) AS toplam_ciro
    FROM olist_order_items_dataset oi
    JOIN olist_orders_dataset o ON oi.order_id = o.order_id
    JOIN olist_sellers_dataset s ON oi.seller_id = s.seller_id
    WHERE o.order_status = 'delivered'
    GROUP BY s.seller_state, s.seller_id
),
eyalet_siralamasi AS (
    SELECT 
        eyalet,
        seller_id,
        siparis_sayisi,
        toplam_ciro,
        ROW_NUMBER() OVER (PARTITION BY eyalet ORDER BY toplam_ciro DESC) AS sira
    FROM satici_performans
)
SELECT *
FROM eyalet_siralamasi
WHERE sira <= 3
ORDER BY eyalet, sira;


-- ============================================================================
-- 8. MÜŞTERİ SADAKATİ: Tek Seferlik vs. Tekrar Sipariş Veren Müşteriler
-- ============================================================================
WITH musteri_siparisleri AS (
    SELECT 
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS siparis_adedi,
        ROUND(SUM(oi.price), 2) AS toplam_harcama
    FROM olist_customers_dataset c
    JOIN olist_orders_dataset o ON c.customer_id = o.customer_id
    JOIN olist_order_items_dataset oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
)
SELECT 
    CASE 
        WHEN siparis_adedi = 1 THEN 'Tek Seferlik Müşteri'
        ELSE 'Tekrar Eden Müşteri (2+)'
    END AS musteri_segmenti,
    COUNT(*) AS musteri_sayisi,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS musteri_orani_yuzde,
    ROUND(AVG(toplam_harcama), 2) AS ortalama_musteri_cirosu
FROM musteri_siparisleri
GROUP BY musteri_segmenti;


-- ============================================================================
-- 9. EN ÇOK HARCAMA YAPAN İLK 10 MÜŞTERİ (Customer Lifetime Value)
-- ============================================================================
SELECT 
    c.customer_unique_id,
    c.customer_city AS sehir,
    c.customer_state AS eyalet,
    COUNT(DISTINCT o.order_id) AS toplam_siparis,
    ROUND(SUM(oi.price), 2) AS toplam_harcama
FROM olist_customers_dataset c
JOIN olist_orders_dataset o ON c.customer_id = o.customer_id
JOIN olist_order_items_dataset oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_unique_id, c.customer_city, c.customer_state
ORDER BY toplam_harcama DESC
LIMIT 10;


-- ============================================================================
-- 10. ÖDEME YÖNTEMLERİNE GÖRE CİRO VE TAKSİT ANALİZİ
-- ============================================================================
SELECT 
    p.payment_type AS odeme_yontemi,
    COUNT(DISTINCT p.order_id) AS islem_sayisi,
    ROUND(SUM(p.payment_value), 2) AS toplam_odeme_tutari,
    ROUND(AVG(p.payment_value), 2) AS ortalama_odeme,
    ROUND(AVG(p.payment_installments), 1) AS ortalama_taksit
FROM olist_order_payments_dataset p
JOIN olist_orders_dataset o ON p.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.payment_type
ORDER BY toplam_odeme_tutari DESC;


-- ============================================================================
-- 11. EYALETLERE GÖRE SATIŞ VE KARGO MALİYET ORANI
-- ============================================================================
SELECT 
    c.customer_state AS musteri_eyaleti,
    COUNT(DISTINCT o.order_id) AS siparis_sayisi,
    ROUND(SUM(oi.price), 2) AS urun_cirosu,
    ROUND(SUM(oi.freight_value), 2) AS kargo_tutari,
    ROUND(SUM(oi.freight_value) / SUM(oi.price) * 100, 2) AS kargo_ciro_orani_yuzde
FROM olist_orders_dataset o
JOIN olist_customers_dataset c ON o.customer_id = c.customer_id
JOIN olist_order_items_dataset oi ON o.order_id = oi.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_state
ORDER BY urun_cirosu DESC;


-- ============================================================================
-- 12. TESLİMAT PERFORMANSI: Tahmini ve Gerçekleşen Teslimat Süresi (DATEDIFF)
-- ============================================================================
SELECT 
    c.customer_state AS eyalet,
    COUNT(*) AS teslim_edilen_siparis,
    ROUND(AVG(DATEDIFF(o.order_delivered_customer_date, o.order_purchase_timestamp)), 1) AS ort_teslim_gunu,
    ROUND(AVG(DATEDIFF(o.order_estimated_delivery_date, o.order_delivered_customer_date)), 1) AS ort_erken_teslim_gunu,
    SUM(CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 1 ELSE 0 END) AS geciken_siparis_sayisi
FROM olist_orders_dataset o
JOIN olist_customers_dataset c ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
HAVING teslim_edilen_siparis >= 500
