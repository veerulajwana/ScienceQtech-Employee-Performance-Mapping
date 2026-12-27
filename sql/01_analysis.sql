-- ScienceQtech Employee Performance Mapping
-- MySQL 8.0. Execute after sql/00_setup_and_load.sql.
USE employee;

-- Task 02: employee identity and department
SELECT EMP_ID, FIRST_NAME, LAST_NAME, GENDER, DEPT AS DEPARTMENT
FROM emp_record_table
ORDER BY EMP_ID;

-- Task 03a: rating below 2
SELECT EMP_ID, FIRST_NAME, LAST_NAME, GENDER, DEPT AS DEPARTMENT, EMP_RATING
FROM emp_record_table
WHERE EMP_RATING < 2
ORDER BY EMP_ID;

-- Task 03b: rating above 4
SELECT EMP_ID, FIRST_NAME, LAST_NAME, GENDER, DEPT AS DEPARTMENT, EMP_RATING
FROM emp_record_table
WHERE EMP_RATING > 4
ORDER BY EMP_ID;

-- Task 03c: rating from 2 through 4 inclusive
SELECT EMP_ID, FIRST_NAME, LAST_NAME, GENDER, DEPT AS DEPARTMENT, EMP_RATING
FROM emp_record_table
WHERE EMP_RATING BETWEEN 2 AND 4
ORDER BY EMP_ID;

-- Task 04: full name for Finance employees
SELECT CONCAT(FIRST_NAME, ' ', LAST_NAME) AS NAME
FROM emp_record_table
WHERE DEPT = 'FINANCE'
ORDER BY LAST_NAME, FIRST_NAME;

-- Task 05: managers with direct reports, including the President
SELECT manager.EMP_ID AS MANAGER_ID,
       CONCAT(manager.FIRST_NAME, ' ', manager.LAST_NAME) AS MANAGER_NAME,
       manager.ROLE,
       COUNT(report.EMP_ID) AS REPORTER_COUNT
FROM emp_record_table AS manager
JOIN emp_record_table AS report
  ON report.MANAGER_ID = manager.EMP_ID
GROUP BY manager.EMP_ID, manager.FIRST_NAME, manager.LAST_NAME, manager.ROLE
ORDER BY REPORTER_COUNT DESC, manager.EMP_ID;

-- Task 06: employees in Healthcare or Finance (UNION removes duplicates)
SELECT EMP_ID, FIRST_NAME, LAST_NAME, ROLE, DEPT AS DEPARTMENT
FROM emp_record_table
WHERE DEPT = 'HEALTHCARE'
UNION
SELECT EMP_ID, FIRST_NAME, LAST_NAME, ROLE, DEPT AS DEPARTMENT
FROM emp_record_table
WHERE DEPT = 'FINANCE'
ORDER BY DEPARTMENT, EMP_ID;

-- Task 07: each employee rating beside the maximum rating for that department
SELECT EMP_ID, FIRST_NAME, LAST_NAME, ROLE, DEPT AS DEPARTMENT, EMP_RATING,
       MAX(EMP_RATING) OVER (PARTITION BY DEPT) AS DEPT_MAX_RATING
FROM emp_record_table
ORDER BY DEPT, EMP_ID;

-- Task 08: salary range by role
SELECT ROLE,
       MIN(SALARY) AS MIN_SALARY,
       MAX(SALARY) AS MAX_SALARY
FROM emp_record_table
GROUP BY ROLE
ORDER BY ROLE;

-- Task 09: experience rank (ties share a rank)
SELECT EMP_ID, FIRST_NAME, LAST_NAME, EXP,
       RANK() OVER (ORDER BY EXP DESC) AS EXPERIENCE_RANK
FROM emp_record_table
ORDER BY EXPERIENCE_RANK, EMP_ID;

-- Task 10: view of employees earning more than 6000, across countries
CREATE OR REPLACE VIEW employees_salary_over_6000 AS
SELECT EMP_ID, FIRST_NAME, LAST_NAME, ROLE, DEPT, COUNTRY, CONTINENT, SALARY
FROM emp_record_table
WHERE SALARY > 6000;

SELECT * FROM employees_salary_over_6000
ORDER BY COUNTRY, LAST_NAME, FIRST_NAME;

-- Task 11: nested query for employees with more than ten years of experience
SELECT EMP_ID, FIRST_NAME, LAST_NAME, ROLE, DEPT, EXP
FROM emp_record_table
WHERE EMP_ID IN (
    SELECT experienced.EMP_ID
    FROM emp_record_table AS experienced
    WHERE experienced.EXP > 10
)
ORDER BY EXP DESC, EMP_ID;

-- Task 12: stored procedure for employees with more than three years' experience
DROP PROCEDURE IF EXISTS get_employees_over_three_years;
DELIMITER $$
CREATE PROCEDURE get_employees_over_three_years()
BEGIN
    SELECT EMP_ID, FIRST_NAME, LAST_NAME, ROLE, DEPT, EXP
    FROM emp_record_table
    WHERE EXP > 3
    ORDER BY EXP DESC, EMP_ID;
END$$
DELIMITER ;

CALL get_employees_over_three_years();

-- Task 13: expected Data Science role by experience and comparison with recorded role
DROP FUNCTION IF EXISTS expected_data_science_role;
DELIMITER $$
CREATE FUNCTION expected_data_science_role(p_exp DECIMAL(4,1))
RETURNS VARCHAR(32)
DETERMINISTIC
NO SQL
BEGIN
    RETURN CASE
        WHEN p_exp IS NULL THEN NULL
        WHEN p_exp <= 2 THEN 'JUNIOR DATA SCIENTIST'
        WHEN p_exp <= 5 THEN 'ASSOCIATE DATA SCIENTIST'
        WHEN p_exp <= 10 THEN 'SENIOR DATA SCIENTIST'
        WHEN p_exp <= 12 THEN 'LEAD DATA SCIENTIST'
        WHEN p_exp <= 16 THEN 'MANAGER'
        ELSE NULL
    END;
END$$
DELIMITER ;

SELECT team.EMP_ID,
       CONCAT(team.FIRST_NAME, ' ', team.LAST_NAME) AS EMPLOYEE_NAME,
       team.EXP,
       team.ROLE AS CURRENT_ROLE,
       expected_data_science_role(team.EXP) AS EXPECTED_ROLE,
       CASE
           WHEN expected_data_science_role(team.EXP) IS NULL THEN 'OUTSIDE STANDARD'
           WHEN UPPER(TRIM(team.ROLE)) = expected_data_science_role(team.EXP) THEN 'MATCH'
           ELSE 'REVIEW ROLE'
       END AS ROLE_CHECK,
       project.PROJ_NAME,
       project.DOMAIN AS PROJECT_DOMAIN
FROM data_science_team AS team
LEFT JOIN emp_record_table AS employee
  ON employee.EMP_ID = team.EMP_ID
LEFT JOIN proj_table AS project
  ON project.PROJECT_ID = employee.PROJ_ID
ORDER BY team.EXP, team.EMP_ID;

-- Task 14: inspect the plan, add the lookup index, then inspect the plan again
EXPLAIN SELECT EMP_ID, FIRST_NAME, LAST_NAME, ROLE, DEPT
FROM emp_record_table
WHERE FIRST_NAME = 'Eric';

CREATE INDEX idx_emp_first_name ON emp_record_table (FIRST_NAME);

EXPLAIN SELECT EMP_ID, FIRST_NAME, LAST_NAME, ROLE, DEPT
FROM emp_record_table
WHERE FIRST_NAME = 'Eric';

SELECT EMP_ID, FIRST_NAME, LAST_NAME, ROLE, DEPT
FROM emp_record_table
WHERE FIRST_NAME = 'Eric';

-- Task 15: employee bonus = 5% of salary multiplied by performance rating
SELECT EMP_ID, FIRST_NAME, LAST_NAME, SALARY, EMP_RATING,
       ROUND(SALARY * 0.05 * EMP_RATING, 2) AS BONUS
FROM emp_record_table
ORDER BY EMP_ID;

-- Task 16: average salary distribution by continent and country
SELECT CONTINENT, COUNTRY,
       COUNT(*) AS EMPLOYEE_COUNT,
       ROUND(AVG(SALARY), 2) AS AVERAGE_SALARY
FROM emp_record_table
GROUP BY CONTINENT, COUNTRY
ORDER BY CONTINENT, COUNTRY;
