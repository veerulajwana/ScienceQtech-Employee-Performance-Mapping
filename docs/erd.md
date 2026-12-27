# Entity relationship diagram

```mermaid
erDiagram
    PROJECT ||--o{ EMP_RECORD : assigned_to
    EMP_RECORD ||--o{ EMP_RECORD : manages
    EMP_RECORD ||--o| DATA_SCIENCE_TEAM : member_profile

    PROJECT {
        varchar PROJECT_ID PK
        varchar PROJ_NAME
        varchar DOMAIN
        date START_DATE
        date CLOSURE_DATE
        varchar DEV_QTR
        varchar STATUS
    }
    EMP_RECORD {
        varchar EMP_ID PK
        varchar FIRST_NAME
        varchar LAST_NAME
        varchar GENDER
        varchar ROLE
        varchar DEPT
        decimal EXP
        varchar COUNTRY
        varchar CONTINENT
        decimal SALARY
        tinyint EMP_RATING
        varchar MANAGER_ID FK
        varchar PROJ_ID FK
    }
    DATA_SCIENCE_TEAM {
        varchar EMP_ID PK_FK
        varchar FIRST_NAME
        varchar LAST_NAME
        varchar GENDER
        varchar ROLE
        varchar DEPT
        decimal EXP
        varchar COUNTRY
        varchar CONTINENT
    }
```

`emp_record_table.PROJ_ID` references `proj_table.PROJECT_ID`; employees without a project have `NULL`. `emp_record_table.MANAGER_ID` references another employee's `EMP_ID`; the president has no manager. `data_science_team.EMP_ID` is a subset of employee IDs and is unique in both tables. The source files do not contain separate department or manager tables, so neither is invented here.
