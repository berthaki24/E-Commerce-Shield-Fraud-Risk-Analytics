USE Ecommerce
GO
-- Tạo Views Phân Tích (Pre-Aggregation)

-- VIEW 1: TOÀN CẢNH RỦI RO THEO PHƯƠNG THỨC & NGÀNH HÀNG
-- Trả lời câu hỏi: Nơi nào đang "chảy máu" tài chính nhiều nhất?
CREATE VIEW vw_Risk_By_Category_Payment AS
SELECT 
    Payment_Method,
    Product_Category,
    COUNT(Transaction_ID) AS Total_Transactions,
    SUM(CAST(Is_Fraudulent AS INT)) AS Fraud_Cases,
    SUM(CASE WHEN Is_Fraudulent = 1 THEN Transaction_Amount ELSE 0 END) AS GMV_At_Risk,
    ROUND(SUM(CAST(Is_Fraudulent AS FLOAT)) * 100.0 / COUNT(Transaction_ID), 2) AS Fraud_Rate_Pct
FROM Fact_Transactions
GROUP BY 
    Payment_Method,
    Product_Category;

-- VIEW 2: ĐÁNH GIÁ SỨC MẠNH CỦA CÁC FEATURE RỦI RO
-- Trả lời câu hỏi: Nếu vi phạm cùng lúc nhiều quy tắc, tỷ lệ gian lận là bao nhiêu?
CREATE VIEW vw_Risk_Rules_Conversion AS
SELECT 
    Is_Address_Mismatch,
    High_Risk_New_Account,
    Time_Risk_Zone,
    COUNT(*) AS Total_Orders,
    SUM(CAST(Is_Fraudulent AS INT)) AS Fraud_Orders,
    ROUND(SUM(CAST(Is_Fraudulent AS FLOAT)) * 100.0 / COUNT(*), 2) AS Fraud_Conversion_Rate
FROM Fact_Transactions
GROUP BY 
    Is_Address_Mismatch,
    High_Risk_New_Account,
    Time_Risk_Zone;

-- VIEW 3: TRUY VẾT HÀNH VI BẤT THƯỜNG (DÙNG WINDOW FUNCTION)
-- Nhận diện thủ đoạn: Test thẻ giá trị nhỏ, sau đó quẹt ngay một đơn khổng lồ.
CREATE VIEW vw_Suspicious_Behavior_Lag AS
WITH Customer_History AS (
    SELECT 
        Customer_ID,
        Transaction_Date,
        Transaction_Amount,
        Is_Fraudulent,
        LAG(Transaction_Amount, 1) OVER(
            PARTITION BY Customer_ID 
            ORDER BY Transaction_Date
        ) AS Previous_Amount
    FROM Fact_Transactions
)
SELECT 
    Customer_ID,
    Transaction_Date,
    Previous_Amount,
    Transaction_Amount AS Current_Amount,
    (Transaction_Amount - Previous_Amount) AS Spike_Value,
    Is_Fraudulent
FROM Customer_History
WHERE Previous_Amount IS NOT NULL 
  AND (Transaction_Amount - Previous_Amount) > 500  -- Ngưỡng chênh lệch: $500
  AND Is_Fraudulent = 1;