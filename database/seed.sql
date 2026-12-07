-- FreightLog sample data
-- PostgreSQL 17
--
-- Fills every table with a small, consistent set of FICTIONAL data:
-- all companies, people, addresses, VAT numbers, driving licence numbers,
-- phone numbers and references are invented. Email addresses use the reserved ".example"
-- domain, so they can never belong to anyone.
--
-- Run it right after database/schema.sql, on the empty database:
--   podman exec -i postgres psql -U postgres -d freightlog -v ON_ERROR_STOP=1 < database/schema.sql
--   podman exec -i postgres psql -U postgres -d freightlog -v ON_ERROR_STOP=1 < database/seed.sql
--
-- Everything runs in one transaction: if any statement fails (for example
-- because the data is already there), nothing is inserted.
--
-- IDs are written explicitly (OVERRIDING SYSTEM VALUE) so that the foreign
-- keys below are easy to read. At the end, every ID counter is moved past
-- the highest ID used, so new rows created by the app get the next number.
--
-- The story in short:
--   * Larkspur Freight Services (our company) stores goods for its customers
--     in Milan and Rotterdam; the Lyon depot is closed (inactive).
--   * Inbound: trucks arrived with wine and olive oil (Milan) and with
--     ceramics and marine parts (Rotterdam).
--   * Outbound: some of the goods were reserved, loaded and delivered.
--   * Expected stock (v_cargo_stock), on hand / available:
--       red wine 28 / 28, white wine 20 / 20, olive oil 30 / 20,
--       ceramics 4 / 2, marine parts 3 / 3, steel fittings 50 / 50.

BEGIN;

SET search_path TO public;


-- ============================================================
-- 1. PARTIES
-- ============================================================
-- party_type_id: 1 = ORGANIZATION, 2 = PERSON

INSERT INTO party (party_id, party_type_id, company_name, first_name, last_name,
                   vat_number, tax_identifier, phone, email, is_active, created_at)
OVERRIDING SYSTEM VALUE VALUES
    -- Our own company (see app_settings below)
    (1,  1, 'Larkspur Freight Services S.r.l.', NULL, NULL,
         'IT00000000101', NULL, '+39 02 0000 1100', 'office@larkspur-freight.example', true, '2024-01-15 09:00+01'),

    -- Customers (storage customers / goods owners)
    (2,  1, 'Alder & Finch Wines Ltd', NULL, NULL,
         'GB000000202', NULL, '+44 20 7946 0123', 'orders@alderfinch.example', true, '2024-03-02 10:30+01'),
    (3,  1, 'Sakura Home Goods K.K.', NULL, NULL,
         NULL, 'JP-0000000303', '+81 45 000 0303', 'export@sakura-home.example', true, '2024-05-20 08:15+02'),
    (4,  1, 'Oliveira Azeites Lda', NULL, NULL,
         'PT000000404', NULL, NULL, 'geral@oliveira-azeites.example', true, '2024-09-11 14:00+02'),
    (5,  1, 'Nordvik Marine Parts AS', NULL, NULL,
         'NO000000505', NULL, '+47 00 00 05 05', NULL, true, '2025-02-03 11:45+01'),
    (6,  1, 'Vega Textiles S.L.', NULL, NULL,
         'ES00000606B', NULL, '+34 960 000 606', 'logistics@vegatextiles.example', true, '2025-04-28 09:20+02'),

    -- Carrier (external hauler)
    (7,  1, 'TransAlpine Haulage GmbH', NULL, NULL,
         'DE000000707', NULL, '+49 89 0000 0707', 'dispatch@transalpine.example', true, '2024-02-10 16:00+01'),

    -- A former customer: deactivated, but still referenced by an old shipment
    (8,  1, 'Kestrel Electronics Ltd', NULL, NULL,
         'IE000000808', NULL, NULL, NULL, false, '2024-06-01 12:00+02'),

    -- People (recipients). Lucas Moreau and Lucia Moretti help to test
    -- partial search ("Luc" finds both).
    (9,  2, NULL, 'Amara', 'Okafor',
         NULL, NULL, '+41 44 000 0909', 'amara.okafor@mail.example', true, '2025-07-14 18:10+02'),
    (10, 2, NULL, 'Lucas', 'Moreau',
         NULL, NULL, '+33 4 00 00 10 10', NULL, true, '2025-10-02 09:05+02'),
    (11, 2, NULL, 'Lucia', 'Moretti',
         NULL, NULL, NULL, 'lucia.moretti@mail.example', true, '2026-01-19 15:30+01');


-- Reusable addresses of some parties (Vega Textiles has two).
INSERT INTO saved_address (saved_address_id, party_id, street, postal_code, city,
                           province, country_code, is_default, created_at)
OVERRIDING SYSTEM VALUE VALUES
    (1, 1,  'Via dei Trasporti 18',        '20138',    'Milan',     'MI',          'IT', true,  '2024-01-15 09:00+01'),
    (2, 2,  '14 Harbour Road',             'E14 0AA',  'London',    NULL,          'GB', true,  '2024-03-02 10:30+01'),
    (3, 3,  '2-14 Minato Mirai',           '220-0012', 'Yokohama',  'Kanagawa',    'JP', true,  '2024-05-20 08:15+02'),
    (4, 4,  'Rua das Oliveiras 22',        '4000-000', 'Porto',     NULL,          'PT', true,  '2024-09-11 14:00+02'),
    (5, 6,  'Calle del Telar 8',           '46000',    'Valencia',  'Valencia',    'ES', true,  '2025-04-28 09:20+02'),
    (6, 6,  'Poligono Industrial Norte 3', '46980',    'Paterna',   'Valencia',    'ES', false, '2025-06-03 10:00+02'),
    (7, 9,  'Seestrasse 41',               '8002',     'Zurich',    NULL,          'CH', true,  '2025-07-14 18:10+02'),
    (8, 10, '27 Rue des Canuts',           '69004',    'Lyon',      'Rhone',       'FR', true,  '2025-10-02 09:05+02');


-- Our company is party 1.
INSERT INTO app_settings (settings_id, self_party_id, updated_at)
VALUES (1, 1, '2024-01-15 09:00+01');


-- ============================================================
-- 2. WAREHOUSES, VEHICLES, DRIVERS
-- ============================================================

INSERT INTO warehouse (warehouse_id, name, street, postal_code, city,
                       province, country_code, is_active, created_at)
OVERRIDING SYSTEM VALUE VALUES
    (1, 'Milan Hub',        'Via dei Trasporti 18', '20138',   'Milan',     'MI',           'IT', true,  '2024-01-15 09:00+01'),
    (2, 'Rotterdam Port',   'Waalhaven Oostzijde 7', '3087 BM', 'Rotterdam', 'Zuid-Holland', 'NL', true,  '2024-08-01 09:00+02'),
    (3, 'Lyon Depot',       '5 Rue du Depot',        '69007',   'Lyon',      'Rhone',        'FR', false, '2024-04-10 09:00+02');


-- vehicle_type_id: 1 = VAN, 2 = RIGID_TRUCK, 3 = ARTICULATED_TRUCK, 4 = OTHER
-- Three plates start with "AB" to test partial search; created_at values
-- differ to test "newest" / "oldest" sorting.
INSERT INTO vehicle (vehicle_id, plate_number, vehicle_type_id, is_active, created_at)
OVERRIDING SYSTEM VALUE VALUES
    (1, 'AB123CD',  1, true,  '2025-03-10 08:00+01'),
    (2, 'AB987ZZ',  3, true,  '2025-06-02 08:00+02'),
    (3, 'AB456EF',  2, true,  '2025-09-15 08:00+02'),
    (4, 'CD321GH',  1, false, '2024-11-20 08:00+01'),
    (5, 'EF654JK',  3, true,  '2026-01-12 08:00+01'),
    (6, 'GH789LM',  4, true,  '2026-04-05 08:00+02'),
    (7, 'FG-482-KT', 2, true, '2026-07-21 08:00+02'),
    (8, 'VZ-881-B', 1, false, '2026-10-01 08:00+02');


-- Tomasz and Ewa Nowak share a last name to test search.
INSERT INTO driver (driver_id, first_name, last_name, license_number, phone, is_active, created_at)
OVERRIDING SYSTEM VALUE VALUES
    (1, 'Jonas',  'Weber',     'DE-000000101', '+39 333 000 0101', true,  '2024-02-01 08:00+01'),
    (2, 'Sofia',  'Lindqvist', 'SE-000000202', '+39 333 000 0202', true,  '2024-07-15 08:00+02'),
    (3, 'Mateo',  'Garcia',    'ES-000000303', NULL,               true,  '2025-01-20 08:00+01'),
    (4, 'Aisha',  'Rahman',    'GB-000000404', '+39 333 000 0404', true,  '2025-05-05 08:00+02'),
    (5, 'Tomasz', 'Nowak',     'PL-000000505', '+39 333 000 0505', true,  '2025-11-03 08:00+01'),
    (6, 'Ewa',    'Nowak',     'PL-000000606', NULL,               true,  '2026-03-09 08:00+01'),
    (7, 'Kenji',  'Watanabe',  'JP-000000707', NULL,               false, '2024-04-22 08:00+02');


-- ============================================================
-- 3. WAREHOUSE VISITS
-- ============================================================
-- warehouse_visit_status_id: 1 = PLANNED, 2 = ARRIVED, 3 = OPERATING,
--                            4 = COMPLETED, 5 = CANCELLED
-- ARRIVED / OPERATING / COMPLETED need actual_arrival and a plate.

INSERT INTO warehouse_visit (visit_id, warehouse_id, carrier_party_id, vehicle_id,
                             plate_number_snapshot, planned_arrival, actual_arrival,
                             warehouse_visit_status_id, created_at)
OVERRIDING SYSTEM VALUE VALUES
    -- 1. External truck (TransAlpine) unloads wine and olive oil in Milan
    (1, 1, 7,    NULL, 'M-TA 4821', '2026-11-23 08:00+01', '2026-11-23 08:10+01', 4, '2026-11-20 10:00+01'),
    -- 2. Our articulated truck unloads ceramics and marine parts in Rotterdam
    (2, 2, NULL, 2,    'AB987ZZ',   '2026-11-25 14:00+01', '2026-11-25 14:05+01', 4, '2026-11-24 09:00+01'),
    -- 3. Our van is unloading in Milan right now (unload not completed yet)
    (3, 1, NULL, 1,    'AB123CD',   NULL,                  '2026-12-03 09:30+01', 3, '2026-12-03 09:30+01'),
    -- 4. A TransAlpine truck is expected in Milan (no plate yet)
    (4, 1, 7,    NULL, NULL,        '2026-12-05 09:00+01', NULL,                  1, '2026-12-02 11:00+01'),
    -- 5. A visit to Rotterdam that was cancelled
    (5, 2, 7,    NULL, NULL,        '2026-11-28 10:00+01', NULL,                  5, '2026-11-21 15:00+01'),
    -- 6. Our truck loads wine for a delivery to Lyon (completed)
    (6, 1, NULL, 5,    'EF654JK',   '2026-11-28 09:00+01', '2026-11-28 09:05+01', 4, '2026-11-27 16:00+01'),
    -- 7. An external truck is loading ceramics in Rotterdam (not finished)
    (7, 2, 7,    NULL, 'HH-TA 1934', '2026-12-04 08:00+01', '2026-12-04 08:20+01', 3, '2026-12-03 12:00+01');


-- ============================================================
-- 4. UNLOADING AND INBOUND CARGO
-- ============================================================

INSERT INTO warehouse_unload (unload_id, visit_id, started_at, completed_at, is_completed, created_at)
OVERRIDING SYSTEM VALUE VALUES
    (1, 1, '2026-11-23 08:30+01', '2026-11-23 09:40+01', true,  '2026-11-23 08:30+01'),
    (2, 2, '2026-11-25 14:20+01', '2026-11-25 15:30+01', true,  '2026-11-25 14:20+01'),
    (3, 3, '2026-12-03 09:45+01', NULL,                  false, '2026-12-03 09:45+01');


-- One cargo = the goods of ONE storage customer in one unload (the "header").
INSERT INTO warehouse_cargo (cargo_id, unload_id, storage_customer_party_id, goods_owner_party_id,
                             inbound_reference, received_at, created_at)
OVERRIDING SYSTEM VALUE VALUES
    (1, 1, 2, 2, 'DN-2026-1101', '2026-11-23 09:40+01', '2026-11-23 09:00+01'),  -- Alder & Finch: wine
    (2, 1, 4, 4, 'GR-OA-3115',   '2026-11-23 09:40+01', '2026-11-23 09:20+01'),  -- Oliveira: olive oil
    (3, 2, 3, 3, 'SK-EXP-0458',  '2026-11-25 15:30+01', '2026-11-25 14:40+01'),  -- Sakura: ceramics
    (4, 2, 5, 5, 'NMP-77120',    '2026-11-25 15:30+01', '2026-11-25 15:00+01');  -- Nordvik: marine parts


-- The "lines" of each cargo: one goods / lot / package type each.
-- package_type_id: 1 = PALLET, 2 = CARTON, 3 = CRATE, 4 = BAG, 5 = OTHER
INSERT INTO cargo_line (cargo_line_id, cargo_id, goods_description, gtin, lot_number,
                        package_type_id, package_count, inner_carton_count, weight_kg,
                        is_unit_tracked, created_at)
OVERRIDING SYSTEM VALUE VALUES
    (1, 1, 'Red wine, 6 x 75 cl',              '5000000000011', 'AF-RW-2411', 2, 40, NULL, 360.000,  false, '2026-11-23 09:00+01'),
    (2, 1, 'White wine, 6 x 75 cl',            '5000000000028', 'AF-WW-2411', 2, 20, NULL, 180.000,  false, '2026-11-23 09:05+01'),
    (3, 2, 'Extra virgin olive oil, 4 x 5 L',  '5600000000035', 'OA-2411-07', 2, 30, NULL, 630.000,  false, '2026-11-23 09:20+01'),
    -- Ceramics are tracked pallet by pallet (see logistic_unit)
    (4, 3, 'Ceramic tableware sets',           '4900000000042', 'SK-CT-118',  1, 4,  24,   1120.000, true,  '2026-11-25 14:40+01'),
    (5, 4, 'Marine engine spare parts',        NULL,            'NMP-2025-Q4', 3, 3, NULL, 540.000,  false, '2026-11-25 15:00+01'),
    (6, 4, 'Stainless steel fittings',         NULL,            'NMP-SS-0091', 4, 50, NULL, 250.000, false, '2026-11-25 15:05+01');


-- External references printed on the inbound documents.
INSERT INTO cargo_line_reference (cargo_line_reference_id, cargo_line_id, reference_type, reference_value)
OVERRIDING SYSTEM VALUE VALUES
    (1, 1, 'PURCHASE_ORDER', 'PO-AF-77812'),
    (2, 1, 'CUSTOMS_DOC',    'T1-26-000123'),
    (3, 3, 'INVOICE',        'INV-OA-2026-311'),
    (4, 4, 'PACKING_LIST',   'PL-SK-0458');


-- ============================================================
-- 5. SHIPMENTS (OUTBOUND CONSIGNMENTS)
-- ============================================================
-- shipment_status_id: 1 = PLANNED, 2 = READY, 3 = IN_TRANSIT,
--                     4 = DELIVERED (needs delivered_at), 5 = CANCELLED

INSERT INTO shipment (shipment_id, external_shipment_reference, service_customer_party_id,
                      sender_party_id, receiver_party_id,
                      sender_name_snapshot, receiver_name_snapshot,
                      pickup_address_snapshot, delivery_address_snapshot,
                      planned_delivery, delivered_at, shipment_status_id, created_at)
OVERRIDING SYSTEM VALUE VALUES
    -- 1. Wine from Milan stock to Lucas Moreau in Lyon: delivered
    (1, 'AF-ORD-5541', 2, 2, 10,
        'Alder & Finch Wines Ltd', 'Lucas Moreau',
        'Milan Hub, Via dei Trasporti 18, 20138 Milan, IT', '27 Rue des Canuts, 69004 Lyon, FR',
        '2026-11-29 17:00+01', '2026-11-29 16:40+01', 4, '2026-11-26 10:00+01'),
    -- 2. Ceramics from Rotterdam stock to a one-off shop (no party record): loading now
    (2, 'SK-ORD-0912', 3, 3, NULL,
        'Sakura Home Goods K.K.', 'Hanako Kitchen Store',
        'Rotterdam Port, Waalhaven Oostzijde 7, 3087 BM Rotterdam, NL', 'Kaiserstrasse 12, 60311 Frankfurt, DE',
        '2026-12-05 12:00+01', NULL, 2, '2026-12-01 09:00+01'),
    -- 3. Olive oil reserved from Milan stock for Amara Okafor in Zurich: planned
    (3, 'OA-ORD-2207', 4, 4, 9,
        'Oliveira Azeites Lda', 'Amara Okafor',
        'Milan Hub, Via dei Trasporti 18, 20138 Milan, IT', 'Seestrasse 41, 8002 Zurich, CH',
        '2026-12-09 12:00+01', NULL, 1, '2026-12-02 14:00+01'),
    -- 4. Fabric picked up directly at Vega Textiles (never enters our warehouses): on the road
    (4, 'VT-ORD-4410', 6, 6, 10,
        'Vega Textiles S.L.', 'Lucas Moreau',
        'Poligono Industrial Norte 3, 46980 Paterna, ES', '27 Rue des Canuts, 69004 Lyon, FR',
        '2026-12-04 18:00+01', NULL, 3, '2026-11-30 11:00+01'),
    -- 5. An old order of the former customer Kestrel: cancelled
    (5, 'KE-ORD-0031', 8, 8, NULL,
        'Kestrel Electronics Ltd', 'Dublin Retail Unit 4',
        NULL, 'Unit 4, Docklands Retail Park, D01 0000 Dublin, IE',
        '2025-03-15 12:00+01', NULL, 5, '2025-03-01 10:00+01');


-- What each shipment contains.
INSERT INTO shipment_goods_line (shipment_goods_line_id, shipment_id, goods_description, gtin, lot_number,
                                 package_type_id, package_count, inner_carton_count, weight_kg)
OVERRIDING SYSTEM VALUE VALUES
    (1, 1, 'Red wine, 6 x 75 cl',             '5000000000011', 'AF-RW-2411', 2, 12, NULL, 108.000),
    (2, 2, 'Ceramic tableware sets',          '4900000000042', 'SK-CT-118',  1, 2,  24,   560.000),
    (3, 3, 'Extra virgin olive oil, 4 x 5 L', '5600000000035', 'OA-2411-07', 2, 10, NULL, 210.000),
    (4, 4, 'Cotton fabric rolls',             NULL,            'VT-CF-3302', 1, 1,  NULL, 480.000),
    (5, 5, 'Computer power supplies',         NULL,            NULL,         2, 25, NULL, 75.000);


INSERT INTO shipment_goods_reference (shipment_goods_reference_id, shipment_goods_line_id,
                                      reference_type, reference_value)
OVERRIDING SYSTEM VALUE VALUES
    (1, 1, 'CUSTOMER_ORDER', 'AF-ORD-5541'),
    (2, 3, 'INVOICE',        'INV-OA-2026-340');


-- ============================================================
-- 6. LOADING (STOCK LEAVES WHEN released_at IS SET)
-- ============================================================

INSERT INTO warehouse_load (load_id, visit_id, started_at, completed_at, released_at, is_completed, created_at)
OVERRIDING SYSTEM VALUE VALUES
    -- Wine for shipment 1: loaded and released (the stock has left)
    (1, 6, '2026-11-28 09:20+01', '2026-11-28 10:15+01', '2026-11-28 10:30+01', true,  '2026-11-28 09:20+01'),
    -- Ceramics for shipment 2: loading started, not released yet
    (2, 7, '2026-12-04 08:40+01', NULL,                  NULL,                  false, '2026-12-04 08:40+01');


INSERT INTO warehouse_load_shipment (load_shipment_id, load_id, shipment_id, actual_loaded_at, created_at)
OVERRIDING SYSTEM VALUE VALUES
    (1, 1, 1, '2026-11-28 10:10+01', '2026-11-28 09:20+01'),
    (2, 2, 2, NULL,                  '2026-12-04 08:40+01');


-- ============================================================
-- 7. INDIVIDUALLY TRACKED UNITS (PALLETS)
-- ============================================================
-- The 4 ceramic pallets of cargo line 4 have their own barcode and SSCC.
-- Unit 5 is the fabric pallet picked up directly for shipment 4.

INSERT INTO logistic_unit (logistic_unit_id, cargo_line_id, direct_shipment_goods_line_id,
                           internal_barcode, sscc, package_type_id, inner_carton_count,
                           weight_kg, raw_scan_value, created_at)
OVERRIDING SYSTEM VALUE VALUES
    (1, 4,    NULL, 'LFS-RTM-000001', '000000000000000011', 1, 24, 280.000, '(00)000000000000000011', '2026-11-25 14:50+01'),
    (2, 4,    NULL, 'LFS-RTM-000002', '000000000000000028', 1, 24, 280.000, '(00)000000000000000028', '2026-11-25 14:51+01'),
    (3, 4,    NULL, 'LFS-RTM-000003', '000000000000000035', 1, 24, 280.000, NULL,                     '2026-11-25 14:52+01'),
    (4, 4,    NULL, 'LFS-RTM-000004', '000000000000000042', 1, 24, 280.000, NULL,                     '2026-11-25 14:53+01'),
    (5, NULL, 4,    'LFS-PU-000005',  NULL,                 1, NULL, 480.000, NULL,                   '2026-12-02 07:30+01');


-- ============================================================
-- 8. ALLOCATIONS: WHICH STOCK LINE SUPPLIES WHICH SHIPMENT LINE
-- ============================================================
-- An allocation reserves stock (available goes down). When its load is
-- released, the goods leave (on hand goes down too).

INSERT INTO shipment_cargo_allocation (allocation_id, shipment_goods_line_id, cargo_line_id,
                                       logistic_unit_id, package_count, warehouse_load_shipment_id,
                                       created_at)
OVERRIDING SYSTEM VALUE VALUES
    -- 12 cartons of red wine for shipment 1, released with load 1
    (1, 1, 1, NULL, 12, 1,    '2026-11-26 10:30+01'),
    -- 2 ceramic pallets for shipment 2, one row per tracked pallet, on load 2 (not released)
    (2, 2, 4, 1,    1,  2,    '2026-12-01 09:30+01'),
    (3, 2, 4, 2,    1,  2,    '2026-12-01 09:31+01'),
    -- 10 cartons of olive oil reserved for shipment 3, not on a load yet
    (4, 3, 3, NULL, 10, NULL, '2026-12-02 14:30+01');


-- ============================================================
-- 9. TRIPS AND STOPS
-- ============================================================
-- trip_status_id: 1 = PLANNED, 2 = READY, 3 = IN_PROGRESS (needs actual_departure),
--                 4 = COMPLETED (needs completed_at), 5 = CANCELLED

INSERT INTO trip (trip_id, carrier_party_id, vehicle_id, plate_number_snapshot, driver_id,
                  planned_departure, actual_departure, completed_at, trip_status_id, created_at)
OVERRIDING SYSTEM VALUE VALUES
    -- 1. Milan → Lyon with the wine of shipment 1: completed
    (1, NULL, 5, 'EF654JK', 1, '2026-11-28 11:00+01', '2026-11-28 11:05+01', '2026-11-29 17:10+01', 4, '2026-11-27 16:00+01'),
    -- 2. Paterna → Lyon, direct pickup of shipment 4: on the road
    (2, NULL, 2, 'AB987ZZ', 3, '2026-12-02 07:00+01', '2026-12-02 07:15+01', NULL,                  3, '2026-11-30 11:30+01'),
    -- 3. Milan → Zurich with the olive oil of shipment 3: planned
    (3, NULL, 1, 'AB123CD', 2, '2026-12-08 08:00+01', NULL,                  NULL,                  1, '2026-12-02 15:00+01');


INSERT INTO trip_shipment (trip_shipment_id, trip_id, shipment_id, leg_sequence, created_at)
OVERRIDING SYSTEM VALUE VALUES
    (1, 1, 1, 1, '2026-11-27 16:00+01'),
    (2, 2, 4, 1, '2026-11-30 11:30+01'),
    (3, 3, 3, 1, '2026-12-02 15:00+01');


INSERT INTO trip_stop (stop_id, trip_id, stop_sequence, warehouse_id, warehouse_visit_id,
                       location_name_snapshot, street_snapshot, postal_code_snapshot,
                       city_snapshot, province_snapshot, country_code_snapshot,
                       planned_arrival, actual_arrival, actual_completed_at, created_at)
OVERRIDING SYSTEM VALUE VALUES
    -- Trip 1: our Milan warehouse (the same physical visit 6), then the recipient
    (1, 1, 1, 1,    6,    'Milan Hub',           'Via dei Trasporti 18',        '20138', 'Milan',    'MI',       'IT',
        '2026-11-28 09:00+01', '2026-11-28 09:05+01', '2026-11-28 10:30+01', '2026-11-27 16:00+01'),
    (2, 1, 2, NULL, NULL, 'Lucas Moreau',        '27 Rue des Canuts',           '69004', 'Lyon',     'Rhone',    'FR',
        '2026-11-29 16:00+01', '2026-11-29 16:30+01', '2026-11-29 16:40+01', '2026-11-27 16:00+01'),
    -- Trip 2: pickup at the customer's site, then the recipient
    (3, 2, 1, NULL, NULL, 'Vega Textiles S.L.',  'Poligono Industrial Norte 3', '46980', 'Paterna',  'Valencia', 'ES',
        '2026-12-02 07:30+01', '2026-12-02 07:25+01', '2026-12-02 08:00+01', '2026-11-30 11:30+01'),
    (4, 2, 2, NULL, NULL, 'Lucas Moreau',        '27 Rue des Canuts',           '69004', 'Lyon',     'Rhone',    'FR',
        '2026-12-04 17:00+01', NULL,                  NULL,                  '2026-11-30 11:30+01'),
    -- Trip 3: planned stops
    (5, 3, 1, 1,    NULL, 'Milan Hub',           'Via dei Trasporti 18',        '20138', 'Milan',    'MI',       'IT',
        '2026-12-08 07:30+01', NULL,                  NULL,                  '2026-12-02 15:00+01'),
    (6, 3, 2, NULL, NULL, 'Amara Okafor',        'Seestrasse 41',               '8002',  'Zurich',   NULL,       'CH',
        '2026-12-08 13:00+01', NULL,                  NULL,                  '2026-12-02 15:00+01');


-- What happens to each shipment at each stop.
INSERT INTO trip_stop_shipment (stop_shipment_id, stop_id, trip_shipment_id, operation_type,
                                dropoff_kind, planned_at, actual_at, created_at)
OVERRIDING SYSTEM VALUE VALUES
    (1, 1, 1, 'PICKUP',   NULL,    '2026-11-28 09:00+01', '2026-11-28 10:30+01', '2026-11-27 16:00+01'),
    (2, 2, 1, 'DROP_OFF', 'FINAL', '2026-11-29 16:00+01', '2026-11-29 16:40+01', '2026-11-27 16:00+01'),
    (3, 3, 2, 'PICKUP',   NULL,    '2026-12-02 07:30+01', '2026-12-02 08:00+01', '2026-11-30 11:30+01'),
    (4, 4, 2, 'DROP_OFF', 'FINAL', '2026-12-04 17:00+01', NULL,                  '2026-11-30 11:30+01'),
    (5, 5, 3, 'PICKUP',   NULL,    '2026-12-08 07:30+01', NULL,                  '2026-12-02 15:00+01'),
    (6, 6, 3, 'DROP_OFF', 'FINAL', '2026-12-08 13:00+01', NULL,                  '2026-12-02 15:00+01');


-- ============================================================
-- 10. MOVE THE ID COUNTERS PAST THE IDS USED ABOVE
-- ============================================================
-- Without this, the next row created by the app would get ID 1 again
-- and fail with a duplicate key error.

SELECT setval(pg_get_serial_sequence('party', 'party_id'),                         (SELECT max(party_id) FROM party));
SELECT setval(pg_get_serial_sequence('saved_address', 'saved_address_id'),         (SELECT max(saved_address_id) FROM saved_address));
SELECT setval(pg_get_serial_sequence('warehouse', 'warehouse_id'),                 (SELECT max(warehouse_id) FROM warehouse));
SELECT setval(pg_get_serial_sequence('vehicle', 'vehicle_id'),                     (SELECT max(vehicle_id) FROM vehicle));
SELECT setval(pg_get_serial_sequence('driver', 'driver_id'),                       (SELECT max(driver_id) FROM driver));
SELECT setval(pg_get_serial_sequence('warehouse_visit', 'visit_id'),               (SELECT max(visit_id) FROM warehouse_visit));
SELECT setval(pg_get_serial_sequence('warehouse_unload', 'unload_id'),             (SELECT max(unload_id) FROM warehouse_unload));
SELECT setval(pg_get_serial_sequence('warehouse_load', 'load_id'),                 (SELECT max(load_id) FROM warehouse_load));
SELECT setval(pg_get_serial_sequence('warehouse_cargo', 'cargo_id'),               (SELECT max(cargo_id) FROM warehouse_cargo));
SELECT setval(pg_get_serial_sequence('cargo_line', 'cargo_line_id'),               (SELECT max(cargo_line_id) FROM cargo_line));
SELECT setval(pg_get_serial_sequence('cargo_line_reference', 'cargo_line_reference_id'), (SELECT max(cargo_line_reference_id) FROM cargo_line_reference));
SELECT setval(pg_get_serial_sequence('shipment', 'shipment_id'),                   (SELECT max(shipment_id) FROM shipment));
SELECT setval(pg_get_serial_sequence('shipment_goods_line', 'shipment_goods_line_id'), (SELECT max(shipment_goods_line_id) FROM shipment_goods_line));
SELECT setval(pg_get_serial_sequence('shipment_goods_reference', 'shipment_goods_reference_id'), (SELECT max(shipment_goods_reference_id) FROM shipment_goods_reference));
SELECT setval(pg_get_serial_sequence('warehouse_load_shipment', 'load_shipment_id'), (SELECT max(load_shipment_id) FROM warehouse_load_shipment));
SELECT setval(pg_get_serial_sequence('logistic_unit', 'logistic_unit_id'),         (SELECT max(logistic_unit_id) FROM logistic_unit));
SELECT setval(pg_get_serial_sequence('shipment_cargo_allocation', 'allocation_id'), (SELECT max(allocation_id) FROM shipment_cargo_allocation));
SELECT setval(pg_get_serial_sequence('trip', 'trip_id'),                           (SELECT max(trip_id) FROM trip));
SELECT setval(pg_get_serial_sequence('trip_shipment', 'trip_shipment_id'),         (SELECT max(trip_shipment_id) FROM trip_shipment));
SELECT setval(pg_get_serial_sequence('trip_stop', 'stop_id'),                      (SELECT max(stop_id) FROM trip_stop));
SELECT setval(pg_get_serial_sequence('trip_stop_shipment', 'stop_shipment_id'),    (SELECT max(stop_shipment_id) FROM trip_stop_shipment));

COMMIT;
