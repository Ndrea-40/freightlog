-- FreightLog database schema
-- PostgreSQL 17
-- Documented in docs/FreightLog_Data_Dictionary.html
--
-- Run this script while connected to the EXISTING database: freightlog
--
-- This script creates the tables, foreign keys, lookup data and the stock
-- view (v_cargo_stock).
--
-- WARNING: it starts by DROPPING the whole "public" schema, so every table,
-- view and row in this database is deleted and rebuilt from scratch.
-- Run it only to create or reset the database, never on data you want to keep.
-- Everything runs in one transaction: if any statement fails, nothing changes.

BEGIN;

-- Start from an empty database (makes the script safe to run again).
DROP SCHEMA IF EXISTS public CASCADE;
CREATE SCHEMA public;

SET search_path TO public;

-- ============================================================
-- 1. LOOKUP / CONTROLLED-VALUE TABLES
-- ============================================================

CREATE TABLE vehicle_type (
    vehicle_type_id SMALLINT PRIMARY KEY,
    code VARCHAR(30) NOT NULL UNIQUE,
    note TEXT
);

CREATE TABLE package_type (
    package_type_id SMALLINT PRIMARY KEY,
    code VARCHAR(32) NOT NULL UNIQUE,
    note TEXT
);

CREATE TABLE trip_status (
    trip_status_id SMALLINT PRIMARY KEY,
    code VARCHAR(32) NOT NULL UNIQUE,
    note TEXT
);

CREATE TABLE shipment_status (
    shipment_status_id SMALLINT PRIMARY KEY,
    code VARCHAR(32) NOT NULL UNIQUE,
    note TEXT
);

-- Countries (ISO 3166-1 alpha-2). The standard code itself is the primary
-- key, so address tables keep a readable country_code column (IT, NL...).
CREATE TABLE country (
    country_code CHAR(2) PRIMARY KEY,
    name TEXT NOT NULL
);

-- Fixed IDs make defaults and simple CHECK constraints predictable.
INSERT INTO vehicle_type (vehicle_type_id, code, note) VALUES
    (1, 'VAN',                NULL),
    (2, 'RIGID_TRUCK',        NULL),
    (3, 'ARTICULATED_TRUCK',  NULL),
    (4, 'OTHER',              NULL);

INSERT INTO package_type (package_type_id, code, note) VALUES
    (1, 'PALLET', NULL),
    (2, 'CARTON', NULL),
    (3, 'CRATE',  NULL),
    (4, 'BAG',    NULL),
    (5, 'OTHER',  NULL);

INSERT INTO trip_status (trip_status_id, code, note) VALUES
    (1, 'PLANNED',     NULL),
    (2, 'READY',       NULL),
    (3, 'IN_PROGRESS', NULL),
    (4, 'COMPLETED',   NULL),
    (5, 'CANCELLED',   NULL);

INSERT INTO shipment_status (shipment_status_id, code, note) VALUES
    (1, 'PLANNED',    NULL),
    (2, 'READY',      NULL),
    (3, 'IN_TRANSIT', NULL),
    (4, 'DELIVERED',  NULL),
    (5, 'CANCELLED',  NULL);

-- All ISO 3166-1 countries, English short names
-- (generated from the iso-codes package: /usr/share/iso-codes/json/iso_3166-1.json).
INSERT INTO country (country_code, name) VALUES
    ('AD', 'Andorra'),
    ('AE', 'United Arab Emirates'),
    ('AF', 'Afghanistan'),
    ('AG', 'Antigua and Barbuda'),
    ('AI', 'Anguilla'),
    ('AL', 'Albania'),
    ('AM', 'Armenia'),
    ('AO', 'Angola'),
    ('AQ', 'Antarctica'),
    ('AR', 'Argentina'),
    ('AS', 'American Samoa'),
    ('AT', 'Austria'),
    ('AU', 'Australia'),
    ('AW', 'Aruba'),
    ('AX', 'Åland Islands'),
    ('AZ', 'Azerbaijan'),
    ('BA', 'Bosnia and Herzegovina'),
    ('BB', 'Barbados'),
    ('BD', 'Bangladesh'),
    ('BE', 'Belgium'),
    ('BF', 'Burkina Faso'),
    ('BG', 'Bulgaria'),
    ('BH', 'Bahrain'),
    ('BI', 'Burundi'),
    ('BJ', 'Benin'),
    ('BL', 'Saint Barthélemy'),
    ('BM', 'Bermuda'),
    ('BN', 'Brunei Darussalam'),
    ('BO', 'Bolivia'),
    ('BQ', 'Bonaire, Sint Eustatius and Saba'),
    ('BR', 'Brazil'),
    ('BS', 'Bahamas'),
    ('BT', 'Bhutan'),
    ('BV', 'Bouvet Island'),
    ('BW', 'Botswana'),
    ('BY', 'Belarus'),
    ('BZ', 'Belize'),
    ('CA', 'Canada'),
    ('CC', 'Cocos (Keeling) Islands'),
    ('CD', 'Congo, The Democratic Republic of the'),
    ('CF', 'Central African Republic'),
    ('CG', 'Congo'),
    ('CH', 'Switzerland'),
    ('CI', 'Côte d''Ivoire'),
    ('CK', 'Cook Islands'),
    ('CL', 'Chile'),
    ('CM', 'Cameroon'),
    ('CN', 'China'),
    ('CO', 'Colombia'),
    ('CR', 'Costa Rica'),
    ('CU', 'Cuba'),
    ('CV', 'Cabo Verde'),
    ('CW', 'Curaçao'),
    ('CX', 'Christmas Island'),
    ('CY', 'Cyprus'),
    ('CZ', 'Czechia'),
    ('DE', 'Germany'),
    ('DJ', 'Djibouti'),
    ('DK', 'Denmark'),
    ('DM', 'Dominica'),
    ('DO', 'Dominican Republic'),
    ('DZ', 'Algeria'),
    ('EC', 'Ecuador'),
    ('EE', 'Estonia'),
    ('EG', 'Egypt'),
    ('EH', 'Western Sahara'),
    ('ER', 'Eritrea'),
    ('ES', 'Spain'),
    ('ET', 'Ethiopia'),
    ('FI', 'Finland'),
    ('FJ', 'Fiji'),
    ('FK', 'Falkland Islands (Malvinas)'),
    ('FM', 'Micronesia, Federated States of'),
    ('FO', 'Faroe Islands'),
    ('FR', 'France'),
    ('GA', 'Gabon'),
    ('GB', 'United Kingdom'),
    ('GD', 'Grenada'),
    ('GE', 'Georgia'),
    ('GF', 'French Guiana'),
    ('GG', 'Guernsey'),
    ('GH', 'Ghana'),
    ('GI', 'Gibraltar'),
    ('GL', 'Greenland'),
    ('GM', 'Gambia'),
    ('GN', 'Guinea'),
    ('GP', 'Guadeloupe'),
    ('GQ', 'Equatorial Guinea'),
    ('GR', 'Greece'),
    ('GS', 'South Georgia and the South Sandwich Islands'),
    ('GT', 'Guatemala'),
    ('GU', 'Guam'),
    ('GW', 'Guinea-Bissau'),
    ('GY', 'Guyana'),
    ('HK', 'Hong Kong'),
    ('HM', 'Heard Island and McDonald Islands'),
    ('HN', 'Honduras'),
    ('HR', 'Croatia'),
    ('HT', 'Haiti'),
    ('HU', 'Hungary'),
    ('ID', 'Indonesia'),
    ('IE', 'Ireland'),
    ('IL', 'Israel'),
    ('IM', 'Isle of Man'),
    ('IN', 'India'),
    ('IO', 'British Indian Ocean Territory'),
    ('IQ', 'Iraq'),
    ('IR', 'Iran'),
    ('IS', 'Iceland'),
    ('IT', 'Italy'),
    ('JE', 'Jersey'),
    ('JM', 'Jamaica'),
    ('JO', 'Jordan'),
    ('JP', 'Japan'),
    ('KE', 'Kenya'),
    ('KG', 'Kyrgyzstan'),
    ('KH', 'Cambodia'),
    ('KI', 'Kiribati'),
    ('KM', 'Comoros'),
    ('KN', 'Saint Kitts and Nevis'),
    ('KP', 'North Korea'),
    ('KR', 'South Korea'),
    ('KW', 'Kuwait'),
    ('KY', 'Cayman Islands'),
    ('KZ', 'Kazakhstan'),
    ('LA', 'Laos'),
    ('LB', 'Lebanon'),
    ('LC', 'Saint Lucia'),
    ('LI', 'Liechtenstein'),
    ('LK', 'Sri Lanka'),
    ('LR', 'Liberia'),
    ('LS', 'Lesotho'),
    ('LT', 'Lithuania'),
    ('LU', 'Luxembourg'),
    ('LV', 'Latvia'),
    ('LY', 'Libya'),
    ('MA', 'Morocco'),
    ('MC', 'Monaco'),
    ('MD', 'Moldova'),
    ('ME', 'Montenegro'),
    ('MF', 'Saint Martin (French part)'),
    ('MG', 'Madagascar'),
    ('MH', 'Marshall Islands'),
    ('MK', 'North Macedonia'),
    ('ML', 'Mali'),
    ('MM', 'Myanmar'),
    ('MN', 'Mongolia'),
    ('MO', 'Macao'),
    ('MP', 'Northern Mariana Islands'),
    ('MQ', 'Martinique'),
    ('MR', 'Mauritania'),
    ('MS', 'Montserrat'),
    ('MT', 'Malta'),
    ('MU', 'Mauritius'),
    ('MV', 'Maldives'),
    ('MW', 'Malawi'),
    ('MX', 'Mexico'),
    ('MY', 'Malaysia'),
    ('MZ', 'Mozambique'),
    ('NA', 'Namibia'),
    ('NC', 'New Caledonia'),
    ('NE', 'Niger'),
    ('NF', 'Norfolk Island'),
    ('NG', 'Nigeria'),
    ('NI', 'Nicaragua'),
    ('NL', 'Netherlands'),
    ('NO', 'Norway'),
    ('NP', 'Nepal'),
    ('NR', 'Nauru'),
    ('NU', 'Niue'),
    ('NZ', 'New Zealand'),
    ('OM', 'Oman'),
    ('PA', 'Panama'),
    ('PE', 'Peru'),
    ('PF', 'French Polynesia'),
    ('PG', 'Papua New Guinea'),
    ('PH', 'Philippines'),
    ('PK', 'Pakistan'),
    ('PL', 'Poland'),
    ('PM', 'Saint Pierre and Miquelon'),
    ('PN', 'Pitcairn'),
    ('PR', 'Puerto Rico'),
    ('PS', 'Palestine, State of'),
    ('PT', 'Portugal'),
    ('PW', 'Palau'),
    ('PY', 'Paraguay'),
    ('QA', 'Qatar'),
    ('RE', 'Réunion'),
    ('RO', 'Romania'),
    ('RS', 'Serbia'),
    ('RU', 'Russian Federation'),
    ('RW', 'Rwanda'),
    ('SA', 'Saudi Arabia'),
    ('SB', 'Solomon Islands'),
    ('SC', 'Seychelles'),
    ('SD', 'Sudan'),
    ('SE', 'Sweden'),
    ('SG', 'Singapore'),
    ('SH', 'Saint Helena, Ascension and Tristan da Cunha'),
    ('SI', 'Slovenia'),
    ('SJ', 'Svalbard and Jan Mayen'),
    ('SK', 'Slovakia'),
    ('SL', 'Sierra Leone'),
    ('SM', 'San Marino'),
    ('SN', 'Senegal'),
    ('SO', 'Somalia'),
    ('SR', 'Suriname'),
    ('SS', 'South Sudan'),
    ('ST', 'Sao Tome and Principe'),
    ('SV', 'El Salvador'),
    ('SX', 'Sint Maarten (Dutch part)'),
    ('SY', 'Syria'),
    ('SZ', 'Eswatini'),
    ('TC', 'Turks and Caicos Islands'),
    ('TD', 'Chad'),
    ('TF', 'French Southern Territories'),
    ('TG', 'Togo'),
    ('TH', 'Thailand'),
    ('TJ', 'Tajikistan'),
    ('TK', 'Tokelau'),
    ('TL', 'Timor-Leste'),
    ('TM', 'Turkmenistan'),
    ('TN', 'Tunisia'),
    ('TO', 'Tonga'),
    ('TR', 'Türkiye'),
    ('TT', 'Trinidad and Tobago'),
    ('TV', 'Tuvalu'),
    ('TW', 'Taiwan'),
    ('TZ', 'Tanzania'),
    ('UA', 'Ukraine'),
    ('UG', 'Uganda'),
    ('UM', 'United States Minor Outlying Islands'),
    ('US', 'United States'),
    ('UY', 'Uruguay'),
    ('UZ', 'Uzbekistan'),
    ('VA', 'Holy See (Vatican City State)'),
    ('VC', 'Saint Vincent and the Grenadines'),
    ('VE', 'Venezuela'),
    ('VG', 'Virgin Islands, British'),
    ('VI', 'Virgin Islands, U.S.'),
    ('VN', 'Vietnam'),
    ('VU', 'Vanuatu'),
    ('WF', 'Wallis and Futuna'),
    ('WS', 'Samoa'),
    ('YE', 'Yemen'),
    ('YT', 'Mayotte'),
    ('ZA', 'South Africa'),
    ('ZM', 'Zambia'),
    ('ZW', 'Zimbabwe');

-- ============================================================
-- 2. PARTIES, ADDRESSES, COMPANY SETTINGS
-- ============================================================

-- There is no party type column: a party with company_name is a company,
-- a party without it is a person. The CHECK constraints below keep the
-- data consistent with that rule.
CREATE TABLE party (
    party_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    company_name TEXT,
    first_name TEXT,
    last_name TEXT,
    -- One VAT number = one company. It can be edited (for example after a
    -- change of registered office) without touching old shipments, because
    -- shipments keep their own copy of names and addresses (the _snapshot
    -- columns). NULL is allowed many times: people usually have no VAT number.
    vat_number VARCHAR(32) UNIQUE,
    -- Other tax or customs ID (EORI, foreign tax number).
    tax_identifier VARCHAR(40),
    -- Optional contact details. Not unique: two contacts of the same
    -- company may share one phone number or a generic email address.
    phone VARCHAR(32),
    email VARCHAR(254),
    -- Parties are deactivated instead of deleted: other records keep
    -- referencing them (cargo, shipments), so history stays intact.
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    -- A company needs company_name; a person needs first and last name.
    CONSTRAINT party_has_name CHECK (
        company_name IS NOT NULL
        OR (first_name IS NOT NULL AND last_name IS NOT NULL)
    ),
    -- First and last name go together: both filled in or both empty.
    CONSTRAINT party_full_person_name CHECK (
        (first_name IS NULL) = (last_name IS NULL)
    ),
    -- A company needs a VAT number or another tax ID (at least one).
    CONSTRAINT party_company_tax_id CHECK (
        company_name IS NULL OR vat_number IS NOT NULL OR tax_identifier IS NOT NULL
    ),
    -- A VAT number belongs to a business, so only a company can have one.
    -- tax_identifier stays free: people can have one too (EORI, tax code).
    CONSTRAINT party_vat_only_company CHECK (
        vat_number IS NULL OR company_name IS NOT NULL
    )
);

CREATE TABLE saved_address (
    saved_address_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    party_id BIGINT NOT NULL REFERENCES party(party_id),
    street TEXT NOT NULL,
    postal_code VARCHAR(20) NOT NULL,
    city TEXT NOT NULL,
    province TEXT,
    country_code CHAR(2) NOT NULL DEFAULT 'IT' REFERENCES country(country_code),
    is_default BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE app_settings (
    settings_id SMALLINT PRIMARY KEY DEFAULT 1,
    self_party_id BIGINT NOT NULL REFERENCES party(party_id),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT app_settings_single_row CHECK (settings_id = 1)
);

-- ============================================================
-- 3. WAREHOUSES AND OWN FLEET
-- ============================================================

CREATE TABLE warehouse (
    warehouse_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name TEXT NOT NULL,
    street TEXT NOT NULL,
    postal_code VARCHAR(20) NOT NULL,
    city TEXT NOT NULL,
    province TEXT,
    country_code CHAR(2) NOT NULL DEFAULT 'IT' REFERENCES country(country_code),
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE vehicle (
    vehicle_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    plate_number VARCHAR(24) NOT NULL UNIQUE,
    vehicle_type_id SMALLINT NOT NULL REFERENCES vehicle_type(vehicle_type_id),
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE driver (
    driver_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    first_name TEXT NOT NULL,
    last_name TEXT NOT NULL,
    -- Driving licence number: tells apart two drivers with the same name.
    license_number VARCHAR(32) NOT NULL UNIQUE,
    -- Optional work phone number.
    phone VARCHAR(32),
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============================================================
-- 4. WAREHOUSE VISITS, UNLOADING AND LOADING
-- ============================================================

CREATE TABLE warehouse_visit (
    visit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    warehouse_id BIGINT NOT NULL REFERENCES warehouse(warehouse_id),
    carrier_party_id BIGINT REFERENCES party(party_id),
    -- One of our vehicles (vehicle_id) or an outside truck (plate_number typed
    -- by hand), never both. Our vehicles' plate is read from the vehicle table.
    vehicle_id BIGINT REFERENCES vehicle(vehicle_id),
    plate_number VARCHAR(24),
    -- No status column: the status is derived from these times.
    -- actual_arrival empty = planned, filled = arrived; cancelled_at filled = cancelled.
    -- The visit is finished when all its unloads have completed_at and all its
    -- loads have released_at, so that is derived too and never stored twice.
    planned_arrival TIMESTAMPTZ,
    actual_arrival TIMESTAMPTZ,
    cancelled_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    -- One truck: either one of our vehicles or a typed plate, not both.
    CONSTRAINT warehouse_visit_one_truck CHECK (
        vehicle_id IS NULL OR plate_number IS NULL
    ),
    -- A visit is either planned or already arrived: at least one of the two times.
    CONSTRAINT warehouse_visit_time_required CHECK (
        planned_arrival IS NOT NULL OR actual_arrival IS NOT NULL
    ),
    -- An arrived visit requires a truck (ours or a typed plate).
    CONSTRAINT warehouse_visit_arrival_truck CHECK (
        actual_arrival IS NULL
        OR vehicle_id IS NOT NULL OR plate_number IS NOT NULL
    ),
    -- Only a planned visit can be cancelled: once the truck has arrived, the visit happened.
    CONSTRAINT warehouse_visit_cancel_not_arrived CHECK (
        cancelled_at IS NULL OR actual_arrival IS NULL
    )
);

CREATE TABLE warehouse_unload (
    unload_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    visit_id BIGINT NOT NULL REFERENCES warehouse_visit(visit_id),
    -- Empty while unloading; filled = the unload is finished.
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE warehouse_load (
    load_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    visit_id BIGINT NOT NULL REFERENCES warehouse_visit(visit_id),
    -- Empty while loading; filled = the truck has left and the goods leave stock.
    released_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ============================================================
-- 5. INBOUND CARGO / STOCK
-- ============================================================

CREATE TABLE warehouse_cargo (
    cargo_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    unload_id BIGINT NOT NULL REFERENCES warehouse_unload(unload_id),
    storage_customer_party_id BIGINT NOT NULL REFERENCES party(party_id),
    goods_owner_party_id BIGINT REFERENCES party(party_id),
    inbound_reference TEXT,
    -- No receipt time here: the goods count as received when the unload is
    -- finished (warehouse_unload.completed_at).
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- source_allocation_id and source_shipment_goods_line_id are added here as
-- plain columns first because their target tables are created later.
CREATE TABLE cargo_line (
    cargo_line_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    cargo_id BIGINT NOT NULL REFERENCES warehouse_cargo(cargo_id),
    goods_description TEXT NOT NULL,
    gtin VARCHAR(14),
    lot_number TEXT,
    package_type_id SMALLINT NOT NULL REFERENCES package_type(package_type_id),
    package_count INTEGER NOT NULL CHECK (package_count > 0),
    inner_carton_count INTEGER CHECK (inner_carton_count >= 0),
    weight_kg NUMERIC(12,3) CHECK (weight_kg >= 0),
    is_unit_tracked BOOLEAN NOT NULL DEFAULT false,
    source_allocation_id BIGINT,
    source_shipment_goods_line_id BIGINT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT cargo_line_one_transfer_source CHECK (
        source_allocation_id IS NULL OR source_shipment_goods_line_id IS NULL
    )
);

CREATE TABLE cargo_line_reference (
    cargo_line_reference_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    cargo_line_id BIGINT NOT NULL REFERENCES cargo_line(cargo_line_id),
    reference_type VARCHAR(32) NOT NULL,
    reference_value TEXT NOT NULL,

    CONSTRAINT cargo_line_reference_unique
        UNIQUE (cargo_line_id, reference_type, reference_value)
);

-- ============================================================
-- 6. SHIPMENTS
-- ============================================================

CREATE TABLE shipment (
    shipment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    external_shipment_reference TEXT,
    service_customer_party_id BIGINT REFERENCES party(party_id),
    sender_party_id BIGINT REFERENCES party(party_id),
    receiver_party_id BIGINT REFERENCES party(party_id),

    -- Snapshot fields allow occasional sender/receiver data without creating
    -- a permanent Party or Saved_address record.
    sender_name_snapshot TEXT,
    receiver_name_snapshot TEXT,
    pickup_address_snapshot TEXT,
    delivery_address_snapshot TEXT,

    planned_delivery TIMESTAMPTZ,
    delivered_at TIMESTAMPTZ,
    shipment_status_id SMALLINT NOT NULL DEFAULT 1
        REFERENCES shipment_status(shipment_status_id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT shipment_delivered_time_required CHECK (
        shipment_status_id <> 4 OR delivered_at IS NOT NULL
    )
);

CREATE TABLE shipment_goods_line (
    shipment_goods_line_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    shipment_id BIGINT NOT NULL REFERENCES shipment(shipment_id),
    goods_description TEXT NOT NULL,
    gtin VARCHAR(14),
    lot_number TEXT,
    package_type_id SMALLINT NOT NULL REFERENCES package_type(package_type_id),
    package_count INTEGER NOT NULL CHECK (package_count > 0),
    inner_carton_count INTEGER CHECK (inner_carton_count >= 0),
    weight_kg NUMERIC(12,3) CHECK (weight_kg >= 0)
);

-- Optional but cheap to keep: multiple external references on an outgoing line.
CREATE TABLE shipment_goods_reference (
    shipment_goods_reference_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    shipment_goods_line_id BIGINT NOT NULL
        REFERENCES shipment_goods_line(shipment_goods_line_id),
    reference_type VARCHAR(32) NOT NULL,
    reference_value TEXT NOT NULL,

    CONSTRAINT shipment_goods_reference_unique
        UNIQUE (shipment_goods_line_id, reference_type, reference_value)
);

-- ============================================================
-- 7. WAREHOUSE LOAD <-> SHIPMENT
-- ============================================================

CREATE TABLE warehouse_load_shipment (
    load_shipment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    load_id BIGINT NOT NULL REFERENCES warehouse_load(load_id),
    shipment_id BIGINT NOT NULL REFERENCES shipment(shipment_id),
    -- No loading time here: the goods leave when the load is released
    -- (warehouse_load.released_at).
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT warehouse_load_shipment_unique UNIQUE (load_id, shipment_id)
);

-- ============================================================
-- 8. OPTIONAL INDIVIDUAL PALLET / PACKAGE TRACKING
-- ============================================================

CREATE TABLE logistic_unit (
    logistic_unit_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    cargo_line_id BIGINT REFERENCES cargo_line(cargo_line_id),
    direct_shipment_goods_line_id BIGINT REFERENCES shipment_goods_line(shipment_goods_line_id),
    internal_barcode VARCHAR(80) NOT NULL UNIQUE,
    sscc CHAR(18) UNIQUE,
    package_type_id SMALLINT NOT NULL REFERENCES package_type(package_type_id),
    inner_carton_count INTEGER CHECK (inner_carton_count >= 0),
    weight_kg NUMERIC(12,3) CHECK (weight_kg >= 0),
    raw_scan_value TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    -- A logistic unit comes either from warehouse stock OR from a direct pickup.
    CONSTRAINT logistic_unit_exactly_one_origin CHECK (
        num_nonnulls(cargo_line_id, direct_shipment_goods_line_id) = 1
    ),
    CONSTRAINT logistic_unit_sscc_format CHECK (
        sscc IS NULL OR sscc ~ '^[0-9]{18}$'
    )
);

-- ============================================================
-- 9. EXACT STOCK ORIGIN OF OUTGOING GOODS
-- ============================================================

CREATE TABLE shipment_cargo_allocation (
    allocation_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    shipment_goods_line_id BIGINT NOT NULL
        REFERENCES shipment_goods_line(shipment_goods_line_id),
    cargo_line_id BIGINT NOT NULL REFERENCES cargo_line(cargo_line_id),
    logistic_unit_id BIGINT REFERENCES logistic_unit(logistic_unit_id),
    package_count INTEGER NOT NULL CHECK (package_count > 0),
    warehouse_load_shipment_id BIGINT
        REFERENCES warehouse_load_shipment(load_shipment_id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT shipment_allocation_unit_is_one CHECK (
        logistic_unit_id IS NULL OR package_count = 1
    )
);

-- Complete the two deferred transfer/source relationships.
ALTER TABLE cargo_line
    ADD CONSTRAINT cargo_line_source_allocation_fk
    FOREIGN KEY (source_allocation_id)
    REFERENCES shipment_cargo_allocation(allocation_id);

ALTER TABLE cargo_line
    ADD CONSTRAINT cargo_line_source_shipment_goods_fk
    FOREIGN KEY (source_shipment_goods_line_id)
    REFERENCES shipment_goods_line(shipment_goods_line_id);

-- ============================================================
-- 10. TRIPS AND STOPS
-- ============================================================

CREATE TABLE trip (
    trip_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    carrier_party_id BIGINT REFERENCES party(party_id),
    -- One of our vehicles (vehicle_id) or an outside truck (plate_number typed
    -- by hand), never both.
    vehicle_id BIGINT REFERENCES vehicle(vehicle_id),
    plate_number VARCHAR(24),
    driver_id BIGINT REFERENCES driver(driver_id),
    planned_departure TIMESTAMPTZ,
    actual_departure TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    trip_status_id SMALLINT NOT NULL DEFAULT 1
        REFERENCES trip_status(trip_status_id),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT trip_one_truck CHECK (
        vehicle_id IS NULL OR plate_number IS NULL
    ),
    CONSTRAINT trip_started_requires_departure CHECK (
        trip_status_id NOT IN (3, 4) OR actual_departure IS NOT NULL
    ),
    CONSTRAINT trip_completed_requires_time CHECK (
        trip_status_id <> 4 OR completed_at IS NOT NULL
    ),
    CONSTRAINT trip_time_order CHECK (
        actual_departure IS NULL OR completed_at IS NULL OR completed_at >= actual_departure
    )
);

CREATE TABLE trip_shipment (
    trip_shipment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    trip_id BIGINT NOT NULL REFERENCES trip(trip_id),
    shipment_id BIGINT NOT NULL REFERENCES shipment(shipment_id),
    leg_sequence SMALLINT CHECK (leg_sequence > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT trip_shipment_unique UNIQUE (trip_id, shipment_id)
);

CREATE TABLE trip_stop (
    stop_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    trip_id BIGINT NOT NULL REFERENCES trip(trip_id),
    stop_sequence INTEGER NOT NULL CHECK (stop_sequence > 0),
    warehouse_id BIGINT REFERENCES warehouse(warehouse_id),
    warehouse_visit_id BIGINT UNIQUE REFERENCES warehouse_visit(visit_id),

    location_name_snapshot TEXT NOT NULL,
    street_snapshot TEXT NOT NULL,
    postal_code_snapshot VARCHAR(20) NOT NULL,
    city_snapshot TEXT NOT NULL,
    province_snapshot TEXT,
    country_code_snapshot CHAR(2) NOT NULL DEFAULT 'IT',

    planned_arrival TIMESTAMPTZ,
    actual_arrival TIMESTAMPTZ,
    actual_completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT trip_stop_sequence_unique UNIQUE (trip_id, stop_sequence),
    CONSTRAINT trip_stop_time_order CHECK (
        actual_arrival IS NULL OR actual_completed_at IS NULL
        OR actual_completed_at >= actual_arrival
    )
);

CREATE TABLE trip_stop_shipment (
    stop_shipment_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    stop_id BIGINT NOT NULL REFERENCES trip_stop(stop_id),
    trip_shipment_id BIGINT NOT NULL REFERENCES trip_shipment(trip_shipment_id),
    operation_type VARCHAR(16) NOT NULL
        CHECK (operation_type IN ('PICKUP', 'DROP_OFF')),
    dropoff_kind VARCHAR(16),
    planned_at TIMESTAMPTZ,
    actual_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now(),

    CONSTRAINT trip_stop_shipment_dropoff_kind CHECK (
        (operation_type = 'PICKUP' AND dropoff_kind IS NULL)
        OR
        (operation_type = 'DROP_OFF' AND dropoff_kind IN ('INTERMEDIATE', 'FINAL'))
    ),
    CONSTRAINT trip_stop_shipment_unique
        UNIQUE (stop_id, trip_shipment_id, operation_type)
);

-- ============================================================
-- 11. USEFUL INDEXES ON COMMON FOREIGN KEYS
-- ============================================================

CREATE INDEX idx_saved_address_party ON saved_address(party_id);
CREATE INDEX idx_visit_warehouse ON warehouse_visit(warehouse_id);
CREATE INDEX idx_visit_carrier ON warehouse_visit(carrier_party_id);
CREATE INDEX idx_unload_visit ON warehouse_unload(visit_id);
CREATE INDEX idx_load_visit ON warehouse_load(visit_id);
CREATE INDEX idx_cargo_unload ON warehouse_cargo(unload_id);
CREATE INDEX idx_cargo_customer ON warehouse_cargo(storage_customer_party_id);
CREATE INDEX idx_cargo_owner ON warehouse_cargo(goods_owner_party_id);
CREATE INDEX idx_cargo_line_cargo ON cargo_line(cargo_id);
CREATE INDEX idx_cargo_line_lot ON cargo_line(lot_number);
CREATE INDEX idx_shipment_status ON shipment(shipment_status_id);
CREATE INDEX idx_shipment_goods_shipment ON shipment_goods_line(shipment_id);
CREATE INDEX idx_allocation_goods_line ON shipment_cargo_allocation(shipment_goods_line_id);
CREATE INDEX idx_allocation_cargo_line ON shipment_cargo_allocation(cargo_line_id);
CREATE INDEX idx_trip_status ON trip(trip_status_id);
CREATE INDEX idx_trip_shipment_trip ON trip_shipment(trip_id);
CREATE INDEX idx_trip_shipment_shipment ON trip_shipment(shipment_id);
CREATE INDEX idx_trip_stop_trip ON trip_stop(trip_id);

-- ============================================================
-- 12. STOCK VIEW
-- ============================================================
-- This view is intentionally simple:
--   received_packages = what entered
--   allocated_packages = what is reserved/assigned to shipments
--   released_packages = what actually left warehouse custody
--   on_hand_packages = physically still in warehouse
--   available_packages = not yet allocated to an outgoing shipment

CREATE VIEW v_cargo_stock AS
SELECT
    cl.cargo_line_id,
    wc.cargo_id,
    w.warehouse_id,
    w.name AS warehouse_name,
    wc.storage_customer_party_id,
    wc.goods_owner_party_id,
    cl.goods_description,
    cl.gtin,
    cl.lot_number,
    cl.package_type_id,
    cl.package_count AS received_packages,
    COALESCE(SUM(sca.package_count), 0)::BIGINT AS allocated_packages,
    COALESCE(SUM(
        CASE WHEN wl.released_at IS NOT NULL THEN sca.package_count ELSE 0 END
    ), 0)::BIGINT AS released_packages,
    cl.package_count - COALESCE(SUM(
        CASE WHEN wl.released_at IS NOT NULL THEN sca.package_count ELSE 0 END
    ), 0)::BIGINT AS on_hand_packages,
    cl.package_count - COALESCE(SUM(sca.package_count), 0)::BIGINT AS available_packages,
    wu.completed_at AS received_at
FROM cargo_line cl
JOIN warehouse_cargo wc
    ON wc.cargo_id = cl.cargo_id
JOIN warehouse_unload wu
    ON wu.unload_id = wc.unload_id
JOIN warehouse_visit wv
    ON wv.visit_id = wu.visit_id
JOIN warehouse w
    ON w.warehouse_id = wv.warehouse_id
LEFT JOIN shipment_cargo_allocation sca
    ON sca.cargo_line_id = cl.cargo_line_id
LEFT JOIN warehouse_load_shipment wls
    ON wls.load_shipment_id = sca.warehouse_load_shipment_id
LEFT JOIN warehouse_load wl
    ON wl.load_id = wls.load_id
GROUP BY
    cl.cargo_line_id,
    wc.cargo_id,
    w.warehouse_id,
    w.name,
    wc.storage_customer_party_id,
    wc.goods_owner_party_id,
    cl.goods_description,
    cl.gtin,
    cl.lot_number,
    cl.package_type_id,
    cl.package_count,
    wu.completed_at;

COMMENT ON VIEW v_cargo_stock IS
'Current warehouse stock derived from received cargo and outgoing allocations.';

-- ============================================================
-- 13. INTENTIONALLY NOT IMPLEMENTED IN THE MVP
-- ============================================================
-- logistic_unit_content:
-- Future extension for one individually identified pallet/package containing
-- multiple cargo lines/lots. For the MVP, a logistic_unit belongs to one
-- cargo_line OR one direct shipment_goods_line.
--
-- Complex cross-table rules such as "do not over-allocate stock" and
-- "Party fields must match Party Type" are intentionally validated by the
-- Flask application rather than by triggers in this first version.

COMMIT;

-- Quick verification: pgAdmin will show the created objects in the result grid.
SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_type = 'BASE TABLE'
ORDER BY table_name;
