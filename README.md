# 🛡️ E-commerce Shield: Fraud Risk Analytics / Lá chắn Thương mại điện tử: Phân tích Rủi ro gian lận

## 📌 1. Project Overview / Tổng quan Dự án
**[EN]** This project applies a comprehensive ELT (Extract, Load, Transform) data pipeline to identify and visualize fraudulent transactions on an e-commerce platform. The goal is to build an automated risk monitoring system that helps the Risk Operations team detect anomalous behavior, thereby minimizing Gross Merchandise Value (GMV) at risk.

**[VN]** Dự án ứng dụng quy trình phân tích dữ liệu toàn diện (ELT) nhằm nhận diện và trực quan hóa các giao dịch gian lận trên nền tảng thương mại điện tử. Mục tiêu là thiết kế một hệ thống giám sát rủi ro tự động, giúp đội ngũ Vận hành (Risk Ops) phát hiện các hành vi bất thường, từ đó giảm thiểu thất thoát dòng tiền (GMV at Risk).

**Tech Stack:**
* **Python (Pandas, Numpy):** Data Cleaning & Feature Engineering.
* **SQL Server (T-SQL):** Data Modeling (Star Schema) & Ad-hoc Analysis.
* **Power BI:** DAX, Data Visualization (Interative Dashboard) & UI/UX Dashboard Design.

---

## 🛠️ 2. Workflow / Quy trình Thực hiện

### Step 1: Feature Engineering (Python)
**[EN]** The raw dataset lacked explicit fraud identifiers. Using Python, three critical risk features (Red Flags) were engineered to serve as the foundation for the risk scoring model:
**[VN]** Dữ liệu thô ban đầu thiếu các đặc trưng nhận diện gian lận. Tôi đã sử dụng Python để kiến tạo 3 biến rủi ro quan trọng (Red Flags) làm nền tảng chấm điểm:

1. **`Is_Address_Mismatch`**: Detects discrepancies between shipping and billing addresses (indicator of stolen cards) / *Phát hiện sự chênh lệch giữa địa chỉ giao hàng và thanh toán (dấu hiệu trộm thẻ).*
2. **`High_Risk_New_Account`**: Flags accounts younger than 2 days making large transactions / *Đánh dấu tài khoản mới tạo nhưng lập tức giao dịch giá trị lớn.*
3. **`Time_Risk_Zone`**: Categorizes high-risk transaction hours (Midnight to 4 AM) / *Phân loại khung giờ giao dịch rạng sáng.*

### Step 2: Data Warehouse Design (SQL Server)
**[EN]** To optimize query performance for Power BI, the flat table was transformed into a **Star Schema** consisting of one Fact table (`Fact_Transactions`) and three Dimension tables (`Dim_Customer`, `Dim_Device`, `Dim_Location`).
**[VN]** Thay vì xử lý trên một bảng phẳng khổng lồ, dữ liệu được mô hình hóa thành **Star Schema** với 1 bảng Sự kiện (Fact) và 3 bảng Chiều (Dimension) để tối ưu tốc độ load cho Power BI.

---

## 🔍 3. Ad-hoc Analysis (SQL Server Views)
**[EN]** Beyond the dashboard, static T-SQL Views were created directly in the database for rapid querying and operational alerting.
**[VN]** Các truy vấn tĩnh (Views) được thiết lập trực tiếp trên Cơ sở dữ liệu để phục vụ việc trích xuất số liệu nhanh cho đội Vận hành.

<details>
<summary><b>View 1: Risk Feature Conversion / Đánh giá Sức mạnh Biến rủi ro</b> (Click to expand code)</summary>

```sql
CREATE VIEW vw_Risk_Rules_Conversion AS
SELECT 
    Is_Address_Mismatch,
    High_Risk_New_Account,
    COUNT(*) AS Total_Orders,
    ROUND(SUM(CAST(Is_Fraudulent AS FLOAT)) * 100.0 / COUNT(*), 2) AS Fraud_Conversion_Rate
FROM Fact_Transactions
GROUP BY Is_Address_Mismatch, High_Risk_New_Account;
```

**Insight:** Đo lường chính xác xác suất một đơn hàng bị đánh dấu là lừa đảo khi vi phạm cùng lúc nhiều quy tắc. Khi một giao dịch hội tụ đủ 2 yếu tố: Tài khoản mới tạo VÀ Lệch địa chỉ giao hàng, tỷ lệ chuyển đổi rủi ro tăng vọt.
</details>

<details>
<summary><b>View 2: Card Testing Behavior / Phát hiện Hành vi Test thẻ (Velocity Fraud)</b> (Click to expand code)</summary>

```sql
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
```

**Insight:** Ứng dụng Window Function (hàm LAG) để phát hiện thủ đoạn kẻ gian: Kẻ lừa đảo thường test thẻ với số tiền rất nhỏ, sau đó ngay lập tức quẹt một đơn hàng lớn (chênh lệch >$500). Truy xuất thành công danh sách này để đưa vào Blacklist khóa thẻ tự động.
</details>

<details>
<summary><b>View 3: Overview of Risk / Toàn cảnh Rủi ro theo Phương thức và Ngành hàng)</b> (Click to expand code)</summary>

```sql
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
```

**Insight:** Cung cấp ma trận tỷ lệ gian lận chéo. Khách hàng sử dụng Credit Card (Thẻ tín dụng) để mua hàng Electronics (Điện tử) thường có tỷ lệ rủi ro cao nhất do tính thanh khoản của mặt hàng này trên thị trường chợ đen.
</details>

---

## 📊 4. Dashboard Insights / Phân tích Giao diện (Power BI)
![E-Commerce Fraud Risk Dashboard](dash&images/fraud_dash.jpg)

**[EN]** The dashboard utilizes an F-Pattern layout and a consistent purple color palette to guide the user's eye efficiently from high-level metrics down to granular, actionable data.
**[VN]** Dashboard được thiết kế theo bố cục chữ F kết hợp dải màu tím đồng nhất, dẫn dắt ánh nhìn từ các chỉ số vĩ mô xuống các báo cáo vi mô có tính thực thi cao.

**Key Findings from the Dashboard:**

* **Top-level KPIs (Sức khỏe hệ thống):** Out of **1 Million total transactions** analyzed, generating **333.90M in Total GMV**, the system identified **40M as GMV at Risk**, reflecting an overall **Fraud Rate of 5%**.
(Trong tổng số 1 triệu giao dịch với 333.90 triệu USD doanh thu GMV, hệ thống phát hiện 40 triệu USD dòng tiền đang gặp rủi ro, tương đương mức báo động tỷ lệ gian lận 5%).

* **GMV Distribution (Cơ cấu dòng tiền):** Fraudulent transactions (True) account for **12.11%** (40.44M) of the specific distribution analyzed, highlighting a significant financial leak that requires immediate tightening of security rules.
(Các giao dịch bị gắn cờ gian lận chiếm tới 12.11% tổng giá trị phân bổ trên biểu đồ khuyên, cho thấy lỗ hổng tài chính đáng kể cần được siết chặt ngay lập tức).

* **Vulnerability by Device & Time (Phân tích rủi ro thiết bị & thời gian):** **Mobile** devices dominate the fraud landscape, particularly during the **Late Night** time zone (indicated by the darkest purple bar). This validates the importance of the **`Time_Risk_Zone`** feature engineered during the Python phase.
(Thiết bị Mobile bị lợi dụng nhiều nhất để trục lợi, đặc biệt là vào khung giờ Rạng sáng. Điều này chứng minh độ chính xác của biến rủi ro thời gian đã tạo ở bước Feature Engineering).

* **Actionable Watchlist (Truy vết tội phạm):** A detailed table providing the exact Customer IDs, transaction dates/hours, and locations (e.g., Jamesmouth, Lake Albert) of flagged activities, allowing the Risk Ops team to immediately freeze suspicious accounts.
(Bảng ma trận ở đáy cung cấp chi tiết ID khách hàng, thời gian và địa điểm vi phạm, giúp đội Vận hành có thể tra cứu và đóng băng tài khoản lừa đảo trong thời gian thực).

---
Developed by Tram Bui/Bùi Thị Phước Trâm