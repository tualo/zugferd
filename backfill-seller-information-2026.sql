-- Einmalige Nachpflege im Mandantenschema. Rechnungskoepfe bleiben unveraendert.
-- Vor COMMIT die gemeldeten Aenderungen pruefen; bei Bedarf ROLLBACK ausfuehren.
START TRANSACTION;

INSERT INTO blg_taxregistration_rechnung (`id`, `key`, `val`)
SELECT source.id, source.`key`, source.val
FROM (
    SELECT r.id, k.`key`,
           CASE k.`key` WHEN 'VA' THEN b.vat_id WHEN 'FC' THEN b.tax_id END AS val
    FROM blg_hdr_rechnung AS r
    JOIN buchungskreise AS b ON b.id = COALESCE(NULLIF(r.buchungskreis, ''), '0000')
    CROSS JOIN (SELECT 'VA' AS `key` UNION ALL SELECT 'FC') AS k
    WHERE r.datum >= '2026-01-01' AND r.datum < '2027-01-01'
) AS source
WHERE NULLIF(TRIM(source.val), '') IS NOT NULL
ON DUPLICATE KEY UPDATE
    `val` = IF(NULLIF(TRIM(blg_taxregistration_rechnung.val), '') IS NULL,
               VALUES(`val`), blg_taxregistration_rechnung.val);

SELECT ROW_COUNT() AS steuerkennungen_betroffene_zeilen;

INSERT INTO blg_seller_rechnung (`id`, `key`, `val`)
SELECT source.id, source.`key`, source.val
FROM (
    SELECT r.id, k.`key`,
           CASE k.`key`
               WHEN 'line1' THEN b.firmen_name
               WHEN 'line3' THEN b.firmen_strasse
               WHEN 'postcode' THEN b.firmen_plz
               WHEN 'city' THEN b.firmen_ort
           END AS val
    FROM blg_hdr_rechnung AS r
    JOIN buchungskreise AS b ON b.id = COALESCE(NULLIF(r.buchungskreis, ''), '0000')
    CROSS JOIN (
        SELECT 'line1' AS `key` UNION ALL SELECT 'line3'
        UNION ALL SELECT 'postcode' UNION ALL SELECT 'city'
    ) AS k
    WHERE r.datum >= '2026-01-01' AND r.datum < '2027-01-01'
) AS source
WHERE NULLIF(TRIM(source.val), '') IS NOT NULL
ON DUPLICATE KEY UPDATE
    `val` = IF(NULLIF(TRIM(blg_seller_rechnung.val), '') IS NULL,
               VALUES(`val`), blg_seller_rechnung.val);

SELECT ROW_COUNT() AS verkaeuferdaten_betroffene_zeilen;

-- COMMIT;
-- ROLLBACK;
