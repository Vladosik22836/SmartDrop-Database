--CREATE DATABASE SmartDropDB;
--GO
--USE SmartDropDB;
--GO
---- 2. Таблиця користувачів
--CREATE TABLE dbo.Users (
--UserId INT IDENTITY(1,1) CONSTRAINT PK_Users PRIMARY KEY,
--FullName NVARCHAR(100) NOT NULL,
--City NVARCHAR(50) NOT NULL,
--Balance DECIMAL(18,2) NOT NULL
--CONSTRAINT DF_Users_Balance DEFAULT 0.00,
--BloodStatus_Demo NVARCHAR(50) NULL
--);
---- 3. Таблиця транзакцій
--CREATE TABLE dbo.Transactions (
--TransactionId INT IDENTITY(1,1) CONSTRAINT PK_Transactions PRIMARY KEY,
--UserId INT NOT NULL
--CONSTRAINT FK_Transactions_Users
--FOREIGN KEY REFERENCES dbo.Users(UserId),
--Amount DECIMAL(18,2) NOT NULL,
--TransactionDate DATETIME NOT NULL
--CONSTRAINT DF_Transactions_Date DEFAULT GETDATE(),
--MerchantId INT NOT NULL
--);
---- 4. Таблиця доставок
--CREATE TABLE dbo.Deliveries (
--DeliveryId INT IDENTITY(1,1) CONSTRAINT PK_Deliveries PRIMARY KEY,
--UserId INT NOT NULL
--CONSTRAINT FK_Deliveries_Users
--FOREIGN KEY REFERENCES dbo.Users(UserId),
--CourierName NVARCHAR(100) NOT NULL,
--DeliveryCost DECIMAL(10,2) NOT NULL
--CONSTRAINT CK_Deliveries_Cost CHECK (DeliveryCost >= 0),
--DistanceKm DECIMAL(5,2) NOT NULL,
--CurrentStatus NVARCHAR(30) NOT NULL,
--DeliveryDate DATETIME NOT NULL
--);
--GO
---- 5. Тестові дані: Users
--INSERT INTO dbo.Users (FullName, City, Balance, BloodStatus_Demo) VALUES
--(N'Олексій Коваленко', N'Київ', 15400.50, 'Pure-blood'),
--(N'Марія Петренко', N'Львів', 850.00, 'Muggle-born'),
--(N'Іван Шевченко', N'Київ', 45000.00, 'Half-blood'),
--(N'Анна Бондар', N'Одеса', 320.00, 'Pure-blood'),
--(N'Дмитро Ткаченко', N'Львів', 1200.00, 'Unknown');
---- 6. Тестові дані: Transactions
--INSERT INTO dbo.Transactions (UserId, Amount, TransactionDate, MerchantId) VALUES
--(1, 4500.00, '2026-06-01 10:30:00', 101),
--(1, 6000.00, '2026-06-02 14:15:00', 102), -- > 10 000 сума Коваленка
--(2, 500.00, '2026-06-01 11:00:00', 101),
--(3, 12000.00, '2026-06-03 09:00:00', 103), -- > 10 000 сума Шевченка
--(4, 150.00, '2026-05-15 18:20:00', 101), -- минулий місяць
--(5, 900.00, '2026-06-04 16:45:00', 102);
---- 7. Тестові дані: Deliveries
--INSERT INTO dbo.Deliveries
--(UserId, CourierName, DeliveryCost, DistanceKm, CurrentStatus, DeliveryDate)
--VALUES
--(1, N'Віталій Кличко', 250.00, 18.50, 'Delivered', '2026-06-01'),
--(3, N'Віталій Кличко', 90.00, 3.20, 'Delivered', '2026-06-02'),
--(2, N'Олег Скрипка', 300.00, 22.00, 'Cancelled', '2026-06-02'),
--(4, N'Олена Кравець', 120.00, 5.00, 'Delivered', '2026-06-03'),
--(5, N'Олег Скрипка', 180.00, 12.00, 'In Progress', '2026-06-04');
--GO

                                -- TASK 1 --

--SELECT 
--    u.FullName,
--    SUM(t.Amount) AS TotalAmount
--FROM 
--    dbo.Users u
--JOIN 
--    dbo.Transactions t ON u.UserId = t.UserId
--WHERE 
--    t.TransactionDate >= '2026-06-01 00:00:00' 
--    AND t.TransactionDate < '2026-07-01 00:00:00'
--GROUP BY 
--    u.FullName
--HAVING 
--    SUM(t.Amount) > 10000
--ORDER BY 
--    TotalAmount DESC;

                                -- TASK 2 --

--SELECT 
--    DeliveryId, 
--    CourierName, 
--    DeliveryCost,
--    CASE 
--        WHEN DeliveryCost > 200 AND DistanceKm > 15 THEN 'Premium'
--        WHEN CurrentStatus = 'Cancelled' THEN 'Loss'
--        ELSE 'Standard'
--    END AS DeliveryCategory
--FROM 
--    dbo.Deliveries;

                                -- TASK 3 --

--SELECT 
--    u.City,
--    d.CourierName,
--    d.DeliveryCost,
--    DENSE_RANK() OVER (
--        PARTITION BY u.City 
--        ORDER BY d.DeliveryCost DESC
--    ) AS CourierRank
--FROM 
--    dbo.Deliveries d
--JOIN 
--    dbo.Users u ON d.UserId = u.UserId;

                                 -- TASK 4 --

CREATE OR ALTER PROCEDURE dbo.sp_ProcessPayment
    @UserId INT,
    @Amount DECIMAL(18,2),
    @MerchantId INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @CurrentBalance DECIMAL(18,2);

    SELECT @CurrentBalance = Balance 
    FROM dbo.Users 
    WHERE UserId = @UserId;

    IF @CurrentBalance IS NULL OR @CurrentBalance < @Amount
    BEGIN
        ;THROW 50001, N'Недостатньо коштів на балансі користувача або користувача не знайдено!', 1;
        RETURN;
    END

    BEGIN TRANSACTION;

    BEGIN TRY
        UPDATE dbo.Users
        SET Balance = Balance - @Amount
        WHERE UserId = @UserId;

        INSERT INTO dbo.Transactions (UserId, Amount, TransactionDate, MerchantId)
        VALUES (@UserId, @Amount, GETDATE(), @MerchantId);

        COMMIT TRANSACTION;
        PRINT N'Платіж успішно проведено!';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;

SELECT FullName, Balance FROM dbo.Users WHERE UserId = 1;

EXEC dbo.sp_ProcessPayment @UserId = 1, @Amount = 400.50, @MerchantId = 777;

SELECT FullName, Balance FROM dbo.Users WHERE UserId = 1;
SELECT * FROM dbo.Transactions WHERE UserId = 1 AND MerchantId = 777;