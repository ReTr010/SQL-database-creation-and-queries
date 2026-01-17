-- Создаем базу данных
USE master;
GO

ALTER DATABASE Company
SET MULTI_USER;

ALTER DATABASE Company SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
DROP DATABASE IF EXISTS Company;
CREATE DATABASE Company;

ALTER DATABASE Company
SET MULTI_USER;
GO

USE Company;
GO

-- 1. ОТНОШЕНИЕ "один-ко-многим" (1:N)
-- Таблица Департаментов (родительская)
CREATE TABLE Departments (
    DepartmentID int IDENTITY(1,1) PRIMARY KEY,
    DepartmentName nvarchar(50) NOT NULL UNIQUE,
    Budget decimal(15,2) NOT NULL CHECK (Budget > 0),
    Location nvarchar(100)
);
GO
-- Таблица Сотрудников (дочерняя)
CREATE TABLE Employees (
    EmployeeID int IDENTITY(1,1) PRIMARY KEY,
    FirstName nvarchar(50) NOT NULL,
    LastName nvarchar(50) NOT NULL,
    Position nvarchar(50) NOT NULL,
    Salary decimal(10,2) CHECK (Salary > 0),
    DepartmentID int NOT NULL,
    -- Внешний ключ для связи "один-ко-многим"
    FOREIGN KEY (DepartmentID) REFERENCES Departments(DepartmentID)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- 2. ОТНОШЕНИЕ "один-к-одному" (1:1)
-- Таблица Паспортных данных сотрудников
CREATE TABLE EmployeePassports (
    EmployeeID int PRIMARY KEY, -- Тот же ключ, что и в Employees
    PassportNumber nvarchar(20) NOT NULL UNIQUE,
    IssueDate date NOT NULL,
    ExpiryDate date NOT NULL,
    IssuingAuthority nvarchar(100) NOT NULL,
    -- Проверка: срок действия должен быть после даты выдачи
    CONSTRAINT CHK_PassportDates CHECK (ExpiryDate > IssueDate),
    -- Внешний ключ для связи "один-к-одному"
    FOREIGN KEY (EmployeeID) REFERENCES Employees(EmployeeID)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- 3. ОТНОШЕНИЕ "многие-ко-многим" (N:M)
-- Таблица Проектов
CREATE TABLE Projects (
    ProjectID int IDENTITY(1,1) PRIMARY KEY,
    ProjectName nvarchar(150) NOT NULL,
    Budget decimal(15,2) NOT NULL CHECK (Budget > 0),
    StartDate date NOT NULL,
    Deadline date NOT NULL,
    -- Проверка: дедлайн должен быть после даты начала
    CONSTRAINT CHK_ProjectDeadline CHECK (Deadline > StartDate)
);

-- Junction-таблица для связи "многие-ко-многим" между Employees и Projects
CREATE TABLE EmployeeProjectAssignments (
    EmployeeID int NOT NULL,
    ProjectID int NOT NULL,
    AssignmentDate date DEFAULT GETDATE(),
    Role nvarchar(50) NOT NULL,
    HoursPerWeek int NOT NULL CHECK (HoursPerWeek > 0 AND HoursPerWeek <= 40),
    -- Составной первичный ключ
    PRIMARY KEY (EmployeeID, ProjectID),
    -- Два внешних ключа
    FOREIGN KEY (EmployeeID) REFERENCES Employees(EmployeeID)
        ON DELETE CASCADE,
    FOREIGN KEY (ProjectID) REFERENCES Projects(ProjectID)
        ON DELETE CASCADE
);
GO

-- Заполняем базу данных тестовыми данными

-- 1. Сначала вставляем отделы (родительская таблица)
INSERT INTO Departments (DepartmentName, Budget, Location) VALUES 
(N'ИТ отдел', 500000.00, N'3 этаж'),
(N'Отдел продаж', 300000.00, N'2 этаж'),
(N'Бухгалтерия', 200000.00, N'1 этаж'),
(N'Отдел маркетинга', 150000.00, N'4 этаж'),
(N'Отдел разработки', 800000.00, N'5 этаж');

-- 2. Затем вставляем сотрудников (дочерняя таблица для 1:N)
INSERT INTO Employees (FirstName, LastName, Position, Salary, DepartmentID) VALUES 
(N'Иван', N'Петров', N'Разработчик', 120000.00, 1),     -- ИТ отдел
(N'Мария', N'Сидорова', N'Тестировщик', 90000.00, 1),   -- ИТ отдел
(N'Алексей', N'Козлов', N'Менеджер проектов', 150000.00, 2),  -- Отдел продаж
(N'Ольга', N'Николаева', N'Бухгалтер', 80000.00, 3),    -- Бухгалтерия
(N'Дмитрий', N'Васильев', N'Архитектор', 110000.00, 5), -- Отдел разработки
(N'Елена', N'Фёдорова', N'Аналитик', 95000.00, 4),      -- Отдел маркетинга
(N'Артем', N'Копущу', N'Главный координатор', 180000.00, 1);

-- Вставляем паспортные данные (1:1 связь)
INSERT INTO EmployeePassports (EmployeeID, PassportNumber, IssueDate, ExpiryDate, IssuingAuthority) VALUES 
(1, N'4501 123456', '2020-01-15', '2030-01-15', N'ОУФМС России по г. Москве'),
(2, N'4501 123457', '2019-03-20', '2029-03-20', N'ОУФМС России по г. Санкт-Петербургу'),
(3, N'4501 123458', '2021-06-10', '2031-06-10', N'ОУФМС России по г. Москве'),
(4, N'4501 123459', '2018-11-05', '2028-11-05', N'ОУФМС России по г. Новосибирску'),
(5, N'4501 123460', '2022-02-28', '2032-02-28', N'ОУФМС России по г. Екатеринбургу'),
(6, N'4501 123461', '2020-09-12', '2030-09-12', N'ОУФМС России по г. Казани'),
(7, N'4501 123462', '2021-09-12', '2030-09-11', N'ОУФМС России по г. Волгоград');

-- Вставляем проекты
INSERT INTO Projects (ProjectName, Budget, StartDate, Deadline) VALUES 
(N'Разработка мобильного приложения', 5000000.00, '2024-01-10', '2024-12-31'),
(N'Реконструкция бизнес-центра', 25000000.00, '2024-03-01', '2025-06-30'),
(N'Автоматизация финансовой отчетности', 3000000.00, '2024-02-15', '2024-11-30'),
(N'Создание корпоративного портала', 2000000.00, '2024-04-01', '2024-10-15');

-- Связываем сотрудников с проектами (N:M связь)
INSERT INTO EmployeeProjectAssignments (EmployeeID, ProjectID, Role, HoursPerWeek) VALUES 
-- Проект 1: Разработка мобильного приложения
(1, 1, N'Ведущий разработчик', 35),
(2, 1, N'Тестировщик', 25),
(3, 1, N'Менеджер проекта', 20),

-- Проект 2: Реконструкция бизнес-центра
(3, 2, N'Координатор', 15),
(4, 2, N'Финансовый контролер', 20),
(5, 2, N'Главный архитектор', 40),

-- Проект 3: Автоматизация финансовой отчетности
(4, 3, N'Бизнес-аналитик', 30),
(6, 3, N'Системный аналитик', 25),

-- Проект 4: Создание корпоративного портала
(1, 4, N'Full-stack разработчик', 20),
(2, 4, N'QA инженер', 15),
(6, 4, N'Аналитик требований', 18),

(7, 1, N'Супервайзер', 10),
(7, 2, N'Супервайзер', 10),
(7, 3, N'Супервайзер', 10),
(7, 4, N'Супервайзер', 10);


GO

--=====================================================================================
-- 3.1. Создание запросов, выражающих операции реляционной алгебры

-- 3.1.1. Объединение (uniunea)
-- Найти все уникальные должности, которые существуют в отделах "ИТ отдел" и "Отдел разработки"
SELECT Position FROM Employees WHERE DepartmentID = 1 -- ИТ отдел
UNION
SELECT Position FROM Employees WHERE DepartmentID = 5; -- Отдел разработки

-- 3.1.2. Пересечение (intersecţie)
-- Найти сотрудников, которые работают и над проектом 1, и над проектом 4
SELECT EmployeeID FROM EmployeeProjectAssignments WHERE ProjectID = 1
INTERSECT
SELECT EmployeeID FROM EmployeeProjectAssignments WHERE ProjectID = 4;

-- 3.1.3. Разность (diferenţă)
-- Найти сотрудников IT-отдела (ID=1), которые не назначены на проект 2
SELECT EmployeeID FROM Employees WHERE DepartmentID = 1
EXCEPT
SELECT EmployeeID FROM EmployeeProjectAssignments WHERE ProjectID = 2;

-- 3.1.4. Активное дополнение (complement activ)
-- Найти отделы, в которых нет сотрудников с зарплатой выше 100000
SELECT DepartmentID, DepartmentName FROM Departments
WHERE DepartmentID NOT IN ( -- IN
    SELECT DISTINCT DepartmentID 
    FROM Employees 
    WHERE Salary > 100000
);

-- 3.1.5. Декартово произведение (produs cartezian)
-- Создать все возможные комбинации отделов и позиций (для анализа структуры)
SELECT d.DepartmentName, e.Position
FROM Departments d
CROSS JOIN (
    SELECT DISTINCT Position 
    FROM Employees
) e;

-- 3.1.6. Выборка (selecţie) + проекция (proiecţie)
-- Найти имена, фамилии и должности сотрудников с зарплатой более 100000
SELECT FirstName, LastName, Position
FROM Employees
WHERE Salary > 100000 AND DepartmentID = 1; -- AND

-- 3.1.7. Тета-соединение (joncţiune theta)
-- Найти сотрудников и проекты, где бюджет проекта больше годового оклада сотрудника в 20 раз
SELECT e.FirstName, e.LastName, e.Salary, p.ProjectName, p.Budget
FROM Employees e
INNER JOIN EmployeeProjectAssignments epa ON e.EmployeeID = epa.EmployeeID
INNER JOIN Projects p ON epa.ProjectID = p.ProjectID
WHERE p.Budget > (e.Salary * 20) OR e.Salary < 50000; -- OR

-- 3.1.8. Естественное соединение (joncţiune naturală)
-- Получить информацию о сотрудниках и их паспортных данных (соединение по EmployeeID)
SELECT e.EmployeeID, e.FirstName, e.LastName, ep.PassportNumber, ep.IssueDate
FROM Employees e
INNER JOIN EmployeePassports ep ON e.EmployeeID = ep.EmployeeID
WHERE ep.IssueDate BETWEEN '2020-01-01' AND '2021-12-31'; -- BETWEEN

-- 3.1.9. Полусоединение (semi joncţiune)
-- Найти отделы, в которых есть хотя бы один сотрудник
SELECT d.*
FROM Departments d
WHERE EXISTS (
    SELECT 1 
    FROM Employees e 
    WHERE e.DepartmentID = d.DepartmentID
) AND d.Location IS NOT NULL; -- IS NOT NULL

-- 3.1.10. Левое внешнее соединение (joncţiune externă de stânga)
-- Показать всех сотрудников и их проекты (если есть)
SELECT TOP 5 WITH TIES e.FirstName, e.LastName, p.ProjectName, epa.Role -- TOP WITH TIES
FROM Employees e
LEFT JOIN EmployeeProjectAssignments epa ON e.EmployeeID = epa.EmployeeID
LEFT JOIN Projects p ON epa.ProjectID = p.ProjectID
ORDER BY e.LastName; -- ORDER BY

-- 3.1.11. Правое внешнее соединение (joncţiune externă de dreapta)
-- Показать все проекты связанные с разработкой приложений и назначенных на них сотрудников (если есть)
SELECT p.ProjectName, e.FirstName, e.LastName, epa.Role
FROM Employees e
RIGHT JOIN EmployeeProjectAssignments epa ON e.EmployeeID = epa.EmployeeID
RIGHT JOIN Projects p ON epa.ProjectID = p.ProjectID
WHERE p.ProjectName LIKE N'%прилож%'; -- LIKE

-- 3.1.12. Полное внешнее соединение (joncţiune externă completă)
-- Показать все возможные связи между сотрудниками и проектами
SELECT 
    ISNULL(e.FirstName + ' ' + e.LastName, 'Нет сотрудника') AS EmployeeName,
    ISNULL(p.ProjectName, 'Нет проекта') AS ProjectName
FROM Employees e
FULL JOIN EmployeeProjectAssignments epa ON e.EmployeeID = epa.EmployeeID
FULL JOIN Projects p ON epa.ProjectID = p.ProjectID;

-- 3.1.13. Деление (diviziune)
-- Найти сотрудников, которые работают над ВСЕМИ проектами с бюджетом более 1,000,000
SELECT e.EmployeeID, e.FirstName, e.LastName
FROM Employees e
WHERE NOT EXISTS (
    -- Все проекты с бюджетом > 1,000,000
    SELECT p.ProjectID 
    FROM Projects p 
    WHERE p.Budget > 1000000
    EXCEPT
    -- Проекты, на которых работает данный сотрудник
    SELECT epa.ProjectID 
    FROM EmployeeProjectAssignments epa 
    WHERE epa.EmployeeID = e.EmployeeID
);

--=================================================================================
-- 3.2. Создание запросов с функциями агрегации

-- 3.2.1. MIN, MAX, AVG
-- Найти минимальную, максимальную и среднюю зарплату в компании
SELECT 
    MIN(Salary) AS МинимальнаяЗарплата,
    MAX(Salary) AS МаксимальнаяЗарплата,
    AVG(Salary) AS СредняяЗарплата
FROM Employees;

-- 3.2.2. SUM
-- Найти общий бюджет всех проектов и общий фонд зарплат по отделам
SELECT 
    d.DepartmentName,
    SUM(e.Salary) AS ОбщийФондЗарплат,
    SUM(p.Budget) AS ОбщийБюджетПроектовОтдела
FROM Departments d
INNER JOIN Employees e ON d.DepartmentID = e.DepartmentID
INNER JOIN EmployeeProjectAssignments epa ON e.EmployeeID = epa.EmployeeID
INNER JOIN Projects p ON epa.ProjectID = p.ProjectID
GROUP BY d.DepartmentID, d.DepartmentName;

-- 3.2.3. COUNT
-- Посчитать количество сотрудников в каждом отделе и количество проектов на сотрудника
SELECT 
    d.DepartmentName,
    COUNT(DISTINCT e.EmployeeID) AS КоличествоСотрудников,
    COUNT(epa.ProjectID) AS ОбщееКоличествоНазначенийНаПроекты
FROM Departments d
LEFT JOIN Employees e ON d.DepartmentID = e.DepartmentID
LEFT JOIN EmployeeProjectAssignments epa ON e.EmployeeID = epa.EmployeeID
GROUP BY d.DepartmentID, d.DepartmentName;

--========================================================================
-- 3.3. Создание запросов с группировкой

-- 3.3.1. Одна связь
-- Группировка сотрудников по отделам с подсчетом средней зарплаты
SELECT 
    d.DepartmentName,
    COUNT(e.EmployeeID) AS КоличествоСотрудников,
    AVG(e.Salary) AS СредняяЗарплатаВОтделе
FROM Departments d
INNER JOIN Employees e ON d.DepartmentID = e.DepartmentID
GROUP BY d.DepartmentID, d.DepartmentName;

-- 3.3.2. Две или более связи (включая WHERE, HAVING)
-- Найти проекты, где работает более 2 сотрудников, и посчитать общие затраты на зарплаты
SELECT 
    p.ProjectName,
    COUNT(DISTINCT e.EmployeeID) AS КоличествоСотрудников,
    SUM(e.Salary) AS ОбщиеЗатратыНаЗарплаты,
    AVG(e.Salary) AS СредняяЗарплатаНаПроекте
FROM Projects p
INNER JOIN EmployeeProjectAssignments epa ON p.ProjectID = epa.ProjectID
INNER JOIN Employees e ON epa.EmployeeID = e.EmployeeID
WHERE p.Budget > 1000000  -- WHERE: только проекты с бюджетом более 1 млн
GROUP BY p.ProjectID, p.ProjectName
HAVING COUNT(DISTINCT e.EmployeeID) > 2;  -- HAVING: только где более 2 сотрудников


--========================================================================================
-- 3.4. Подзапросы (Subinterogări)

-- 3.4.1. с операторами сравнения (в WHERE)
-- Найти сотрудников, чья зарплата выше средней по компании
SELECT FirstName, LastName, Position, Salary
FROM Employees
WHERE Salary > (SELECT AVG(Salary) FROM Employees);

-- 3.4.2. с оператором IN (в WHERE)
-- Найти сотрудников, которые работают в отделах с бюджетом более 300000
SELECT EmployeeID, FirstName, LastName, Position
FROM Employees
WHERE DepartmentID IN (
    SELECT DepartmentID 
    FROM Departments 
    WHERE Budget > 300000
);

-- 3.4.3. с ALL (в WHERE)
-- Найти сотрудников, чья зарплата больше ВСЕХ зарплат в отделе продаж (ID=2)
SELECT FirstName, LastName, Salary
FROM Employees
WHERE Salary > ALL (
    SELECT Salary 
    FROM Employees 
    WHERE DepartmentID = 2
);

-- 3.4.4. с ANY (в WHERE)
-- Найти сотрудников, чья зарплата больше ЛЮБОЙ зарплаты в отделе маркетинга (ID=4)
SELECT FirstName, LastName, Salary, DepartmentID
FROM Employees
WHERE Salary > ANY (
    SELECT Salary 
    FROM Employees 
    WHERE DepartmentID = 4
);

-- 3.4.5. с EXISTS (в HAVING)
-- Найти отделы, где средняя зарплата выше, чем в отделе маркетинга (ID=4)
SELECT 
    d.DepartmentName,
    AVG(e.Salary) AS СредняяЗарплата
FROM Departments d
INNER JOIN Employees e ON d.DepartmentID = e.DepartmentID
GROUP BY d.DepartmentID, d.DepartmentName
HAVING AVG(e.Salary) > (
    SELECT AVG(Salary) 
    FROM Employees 
    WHERE DepartmentID = 4
);

-- 3.4.6. коррелированный подзапрос (в BETWEEN)
-- Найти сотрудников с зарплатой в диапазоне от минимальной до средней в их отделе
SELECT 
    e1.FirstName,
    e1.LastName,
    e1.Salary,
    d.DepartmentName
FROM Employees e1
INNER JOIN Departments d ON e1.DepartmentID = d.DepartmentID
WHERE e1.Salary BETWEEN (
    SELECT MIN(e2.Salary) 
    FROM Employees e2 
    WHERE e2.DepartmentID = e1.DepartmentID
) AND (
    SELECT AVG(e3.Salary) 
    FROM Employees e3 
    WHERE e3.DepartmentID = e1.DepartmentID
);

-- 3.2.7. Написать команду с подзапросом после FROM
-- Получить среднюю зарплату по каждому отделу с дополнительной информацией об отделе
SELECT 
    dept_info.DepartmentName,
    dept_info.СредняяЗарплата,
    d.Budget,
    d.Location
FROM (
    -- Подзапрос после FROM: расчет средней зарплаты по отделам
    SELECT 
        d.DepartmentID,
        d.DepartmentName,
        AVG(e.Salary) AS СредняяЗарплата
    FROM Departments d
    INNER JOIN Employees e ON d.DepartmentID = e.DepartmentID
    GROUP BY d.DepartmentID, d.DepartmentName
) AS dept_info
INNER JOIN Departments d ON dept_info.DepartmentID = d.DepartmentID;

-- 3.2.8. Написать команду с подзапросом после SELECT
-- Вывести информацию о сотрудниках с указанием средней зарплаты в их отделе
SELECT 
    e.FirstName,
    e.LastName,
    e.Position,
    e.Salary,
    d.DepartmentName,
    -- Подзапрос после SELECT: средняя зарплата в отделе сотрудника
    (SELECT AVG(e2.Salary) 
     FROM Employees e2 
     WHERE e2.DepartmentID = e.DepartmentID) AS СредняяВОтделе
FROM Employees e
INNER JOIN Departments d ON e.DepartmentID = d.DepartmentID;


--==========================================================================
