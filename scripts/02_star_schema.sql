USE Ecommerce
GO 

-- Bảng Dim_Customer
CREATE TABLE Dim_Customer
(
    Customer_ID NVARCHAR(50) PRIMARY KEY,
    Customer_Age TINYINT NOT NULL,
    Account_Age_Days SMALLINT NOT NULL
);

INSERT INTO Dim_Customer
(Customer_ID, Customer_Age, Account_Age_Days)
SELECT DISTINCT
    Customer_ID,
    Customer_Age,
    Account_Age_Days
FROM ecommerce;

-- Bảng Dim_Device
CREATE TABLE Dim_Device
(
    Device_ID INT IDENTITY(1,1) PRIMARY KEY,
    Device_Name NVARCHAR(100) NOT NULL
);

INSERT INTO Dim_Device (Device_Name)
SELECT DISTINCT Device_Used
FROM ecommerce;

-- Bảng Dim_Location: Chuẩn hóa khu vực và sinh ID tự động
CREATE TABLE Dim_Location
(
    Location_ID INT IDENTITY(1,1) PRIMARY KEY,
    Location_Name NVARCHAR(100) NOT NULL
);

INSERT INTO Dim_Location (Location_Name)
SELECT DISTINCT Customer_Location
FROM ecommerce;

-- Bảng Fact
CREATE TABLE Fact_Transactions
(
    Transaction_ID NVARCHAR(50) PRIMARY KEY,
    Customer_ID NVARCHAR(50),
    Device_ID INT,
    Location_ID INT,
    Transaction_Date DATE,
    Transaction_Hour TINYINT,
    Payment_Method NVARCHAR(50),
    Product_Category NVARCHAR(100),
    Transaction_Amount DECIMAL(12,2),
    Is_Fraudulent BIT,
    Is_Address_Mismatch BIT,
    Time_Risk_Zone NVARCHAR(20),
    High_Risk_New_Account BIT
);

INSERT INTO Fact_Transactions
(
    Transaction_ID,
    Customer_ID,
    Device_ID,
    Location_ID,
    Transaction_Date,
    Transaction_Hour,
    Payment_Method,
    Product_Category,
    Transaction_Amount,
    Is_Fraudulent,
    Is_Address_Mismatch,
    Time_Risk_Zone,
    High_Risk_New_Account
)
SELECT
    s.Transaction_ID,
    s.Customer_ID,
    d.Device_ID,
    l.Location_ID,
    s.Transaction_Date,
    s.Transaction_Hour,
    s.Payment_Method,
    s.Product_Category,
    s.Transaction_Amount,
    s.Is_Fraudulent,
    s.Is_Address_Mismatch,
    s.Time_Risk_Zone,
    s.High_Risk_New_Account
FROM ecommerce s
LEFT JOIN Dim_Device d
    ON s.Device_Used = d.Device_Name
LEFT JOIN Dim_Location l
    ON s.Customer_Location = l.Location_Name;

-- Tạo Foreign Keys (Khóa ngoại)
ALTER TABLE Fact_Transactions
ADD CONSTRAINT FK_Fact_Device
FOREIGN KEY (Device_ID)
REFERENCES Dim_Device(Device_ID);

ALTER TABLE Fact_Transactions
ADD CONSTRAINT FK_Fact_Location
FOREIGN KEY (Location_ID)
REFERENCES Dim_Location(Location_ID);

ALTER TABLE Fact_Transactions
ADD CONSTRAINT FK_Fact_Customer
FOREIGN KEY (Customer_ID)
REFERENCES Dim_Customer(Customer_ID);