-- ScienceQtech Employee Performance Mapping
-- MySQL 8.0. Run from the project root with LOCAL INFILE enabled.
-- Intended for a fresh employee schema; do not run against production data.

CREATE DATABASE IF NOT EXISTS employee
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;
USE employee;

CREATE TABLE proj_table (
    PROJECT_ID   VARCHAR(10)  NOT NULL,
    PROJ_NAME    VARCHAR(120) NOT NULL,
    DOMAIN       VARCHAR(60)  NOT NULL,
    START_DATE   DATE         NULL,
    CLOSURE_DATE DATE         NULL,
    DEV_QTR      VARCHAR(10)  NULL,
    STATUS       VARCHAR(30)  NULL,
    PRIMARY KEY (PROJECT_ID)
) ENGINE = InnoDB;

CREATE TABLE emp_record_table (
    EMP_ID      VARCHAR(10)   NOT NULL,
    FIRST_NAME  VARCHAR(80)   NOT NULL,
    LAST_NAME   VARCHAR(80)   NOT NULL,
    GENDER      CHAR(1)       NULL,
    ROLE        VARCHAR(80)   NOT NULL,
    DEPT        VARCHAR(60)   NOT NULL,
    EXP         DECIMAL(4,1)  NULL,
    COUNTRY     VARCHAR(80)   NULL,
    CONTINENT   VARCHAR(40)   NULL,
    SALARY      DECIMAL(12,2) NULL,
    EMP_RATING  TINYINT       NULL,
    MANAGER_ID  VARCHAR(10)   NULL,
    PROJ_ID     VARCHAR(10)   NULL,
    PRIMARY KEY (EMP_ID),
    CONSTRAINT chk_emp_rating CHECK (EMP_RATING IS NULL OR EMP_RATING BETWEEN 1 AND 5),
    CONSTRAINT chk_emp_exp CHECK (EXP IS NULL OR EXP >= 0),
    CONSTRAINT chk_emp_salary CHECK (SALARY IS NULL OR SALARY >= 0)
) ENGINE = InnoDB;

CREATE TABLE data_science_team (
    EMP_ID     VARCHAR(10)  NOT NULL,
    FIRST_NAME VARCHAR(80)  NOT NULL,
    LAST_NAME  VARCHAR(80)  NOT NULL,
    GENDER     CHAR(1)      NULL,
    ROLE       VARCHAR(80)  NOT NULL,
    DEPT       VARCHAR(60)  NOT NULL,
    EXP        DECIMAL(4,1) NULL,
    COUNTRY    VARCHAR(80)  NULL,
    CONTINENT  VARCHAR(40)  NULL,
    PRIMARY KEY (EMP_ID)
) ENGINE = InnoDB;

-- Project dates occur as both MM-DD-YYYY and MM/DD/YYYY in the source.
LOAD DATA LOCAL INFILE 'data/proj_table.csv'
INTO TABLE proj_table
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(@project_id, @proj_name, @domain, @start_date, @closure_date, @dev_qtr, @status)
SET PROJECT_ID = TRIM(@project_id),
    PROJ_NAME = TRIM(@proj_name),
    DOMAIN = TRIM(@domain),
    START_DATE = CASE
        WHEN TRIM(@start_date) LIKE '%-%' THEN STR_TO_DATE(TRIM(@start_date), '%m-%d-%Y')
        ELSE STR_TO_DATE(TRIM(@start_date), '%m/%d/%Y')
    END,
    CLOSURE_DATE = CASE
        WHEN TRIM(@closure_date) LIKE '%-%' THEN STR_TO_DATE(TRIM(@closure_date), '%m-%d-%Y')
        ELSE STR_TO_DATE(TRIM(@closure_date), '%m/%d/%Y')
    END,
    DEV_QTR = NULLIF(TRIM(@dev_qtr), ''),
    STATUS = NULLIF(TRIM(@status), '');

LOAD DATA LOCAL INFILE 'data/emp_record_table.csv'
INTO TABLE emp_record_table
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(@emp_id, @first_name, @last_name, @gender, @role, @dept, @exp, @country,
 @continent, @salary, @emp_rating, @manager_id, @proj_id)
SET EMP_ID = TRIM(@emp_id),
    FIRST_NAME = TRIM(@first_name),
    LAST_NAME = TRIM(@last_name),
    GENDER = NULLIF(TRIM(@gender), ''),
    ROLE = TRIM(@role),
    DEPT = TRIM(@dept),
    EXP = NULLIF(TRIM(@exp), ''),
    COUNTRY = NULLIF(TRIM(@country), ''),
    CONTINENT = NULLIF(TRIM(@continent), ''),
    SALARY = NULLIF(TRIM(@salary), ''),
    EMP_RATING = NULLIF(TRIM(@emp_rating), ''),
    MANAGER_ID = NULLIF(NULLIF(UPPER(TRIM(@manager_id)), 'NULL'), ''),
    PROJ_ID = NULLIF(NULLIF(UPPER(TRIM(@proj_id)), 'NA'), 'NULL');

LOAD DATA LOCAL INFILE 'data/data_science_team.csv'
INTO TABLE data_science_team
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(@emp_id, @first_name, @last_name, @gender, @role, @dept, @exp, @country, @continent)
SET EMP_ID = TRIM(@emp_id),
    FIRST_NAME = TRIM(@first_name),
    LAST_NAME = TRIM(@last_name),
    GENDER = NULLIF(TRIM(@gender), ''),
    ROLE = TRIM(@role),
    DEPT = TRIM(@dept),
    EXP = NULLIF(TRIM(@exp), ''),
    COUNTRY = NULLIF(TRIM(@country), ''),
    CONTINENT = NULLIF(TRIM(@continent), '');

-- Add relationships after import: employee rows are not ordered by manager.
ALTER TABLE emp_record_table
    ADD CONSTRAINT fk_emp_manager FOREIGN KEY (MANAGER_ID)
        REFERENCES emp_record_table (EMP_ID)
        ON UPDATE CASCADE ON DELETE SET NULL,
    ADD CONSTRAINT fk_emp_project FOREIGN KEY (PROJ_ID)
        REFERENCES proj_table (PROJECT_ID)
        ON UPDATE CASCADE ON DELETE SET NULL;

ALTER TABLE data_science_team
    ADD CONSTRAINT fk_ds_employee FOREIGN KEY (EMP_ID)
        REFERENCES emp_record_table (EMP_ID)
        ON UPDATE CASCADE ON DELETE CASCADE;

-- Import row counts: 6 projects, 19 employees, 13 Data Science team members.
SELECT 'proj_table' AS imported_table, COUNT(*) AS row_count FROM proj_table
UNION ALL
SELECT 'emp_record_table', COUNT(*) FROM emp_record_table
UNION ALL
SELECT 'data_science_team', COUNT(*) FROM data_science_team;
