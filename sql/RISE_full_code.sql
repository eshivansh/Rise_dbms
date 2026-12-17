-- RISE - Educational Demo Stock Trading and AI Learning Platform
-- Shivansh Singla, 2510992681, G11
-- Full SQL code of Phase 3 and Phase 4 (Phase 1 and 2 had no SQL)
-- Run with: mysql -u root -p --force < RISE_full_code.sql

-- ======================================================================
-- PHASE 3:
-- ======================================================================

DROP DATABASE IF EXISTS rise_db;
CREATE DATABASE rise_db;
USE rise_db;

CREATE TABLE App_User (
    User_ID INT AUTO_INCREMENT PRIMARY KEY,
    First_Name VARCHAR(50) NOT NULL,
    Last_Name VARCHAR(50),
    Email VARCHAR(100) NOT NULL,
    Password_Hash VARCHAR(255) NOT NULL,
    Registration_Date DATE NOT NULL DEFAULT (CURRENT_DATE),
    Account_Status VARCHAR(10) NOT NULL DEFAULT 'Active',
    CONSTRAINT uq_user_email UNIQUE (Email),
    CONSTRAINT chk_user_status CHECK (Account_Status IN ('Active', 'Suspended', 'Inactive'))
);

CREATE TABLE Demo_Account (
    Demo_Account_ID INT AUTO_INCREMENT PRIMARY KEY,
    User_ID INT NOT NULL,
    Initial_Cash DECIMAL(12,2) NOT NULL,
    Available_Cash DECIMAL(12,2) NOT NULL,
    Created_Date DATE NOT NULL,
    Account_Status VARCHAR(10) NOT NULL DEFAULT 'Active',
    CONSTRAINT uq_demo_user UNIQUE (User_ID),
    CONSTRAINT fk_demo_user FOREIGN KEY (User_ID) REFERENCES App_User(User_ID) ON DELETE CASCADE,
    CONSTRAINT chk_demo_initial CHECK (Initial_Cash >= 0),
    CONSTRAINT chk_demo_cash CHECK (Available_Cash >= 0),
    CONSTRAINT chk_demo_status CHECK (Account_Status IN ('Active', 'Reset', 'Closed'))
);

CREATE TABLE Stock (
    Stock_ID INT AUTO_INCREMENT PRIMARY KEY,
    Ticker_Symbol VARCHAR(15) NOT NULL,
    Company_Name VARCHAR(100) NOT NULL,
    Exchange VARCHAR(10) NOT NULL,
    Current_Price DECIMAL(10,2) NOT NULL,
    Price_Change_Percent DECIMAL(6,2),
    Sector VARCHAR(50),
    Active_Status BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT uq_stock_ticker UNIQUE (Ticker_Symbol, Exchange),
    CONSTRAINT chk_stock_price CHECK (Current_Price >= 0)
);

CREATE TABLE Watchlist_Entry (
    Watchlist_Entry_ID INT AUTO_INCREMENT PRIMARY KEY,
    User_ID INT NOT NULL,
    Stock_ID INT NOT NULL,
    Date_Added DATE NOT NULL,
    Alert_Preference VARCHAR(10) NOT NULL DEFAULT 'None',
    CONSTRAINT uq_watch_user_stock UNIQUE (User_ID, Stock_ID),
    CONSTRAINT fk_watch_user FOREIGN KEY (User_ID) REFERENCES App_User(User_ID) ON DELETE CASCADE,
    CONSTRAINT fk_watch_stock FOREIGN KEY (Stock_ID) REFERENCES Stock(Stock_ID) ON DELETE RESTRICT
);

CREATE TABLE Trade_Order (
    Order_ID INT AUTO_INCREMENT PRIMARY KEY,
    Demo_Account_ID INT NOT NULL,
    Stock_ID INT NOT NULL,
    Side VARCHAR(4) NOT NULL,
    Quantity INT NOT NULL,
    Execution_Price DECIMAL(10,2) NOT NULL,
    Ordered_At DATETIME NOT NULL,
    Order_Status VARCHAR(10) NOT NULL,
    Rejection_Reason VARCHAR(200),
    CONSTRAINT fk_order_account FOREIGN KEY (Demo_Account_ID) REFERENCES Demo_Account(Demo_Account_ID) ON DELETE CASCADE,
    CONSTRAINT fk_order_stock FOREIGN KEY (Stock_ID) REFERENCES Stock(Stock_ID) ON DELETE RESTRICT,
    CONSTRAINT chk_order_side CHECK (Side IN ('Buy', 'Sell')),
    CONSTRAINT chk_order_qty CHECK (Quantity > 0),
    CONSTRAINT chk_order_price CHECK (Execution_Price >= 0),
    CONSTRAINT chk_order_status CHECK (Order_Status IN ('Executed', 'Rejected', 'Cancelled')),
    CONSTRAINT chk_order_reason CHECK (Order_Status <> 'Rejected' OR Rejection_Reason IS NOT NULL)
);

CREATE TABLE Holding (
    Holding_ID INT AUTO_INCREMENT PRIMARY KEY,
    Demo_Account_ID INT NOT NULL,
    Stock_ID INT NOT NULL,
    Quantity_Held INT NOT NULL,
    Average_Buy_Price DECIMAL(10,2) NOT NULL,
    Last_Updated DATETIME NOT NULL,
    CONSTRAINT uq_holding_account_stock UNIQUE (Demo_Account_ID, Stock_ID),
    CONSTRAINT fk_holding_account FOREIGN KEY (Demo_Account_ID) REFERENCES Demo_Account(Demo_Account_ID) ON DELETE CASCADE,
    CONSTRAINT fk_holding_stock FOREIGN KEY (Stock_ID) REFERENCES Stock(Stock_ID) ON DELETE RESTRICT,
    CONSTRAINT chk_holding_qty CHECK (Quantity_Held > 0),
    CONSTRAINT chk_holding_price CHECK (Average_Buy_Price >= 0)
);

CREATE TABLE Trading_Plan (
    Plan_ID INT AUTO_INCREMENT PRIMARY KEY,
    User_ID INT NOT NULL,
    Risk_Profile VARCHAR(12) NOT NULL,
    Time_Horizon VARCHAR(20),
    Trading_Style VARCHAR(30),
    Entry_Trigger VARCHAR(200),
    Stop_Rule VARCHAR(200),
    Updated_At DATETIME NOT NULL,
    CONSTRAINT uq_plan_user UNIQUE (User_ID),
    CONSTRAINT fk_plan_user FOREIGN KEY (User_ID) REFERENCES App_User(User_ID) ON DELETE CASCADE,
    CONSTRAINT chk_plan_risk CHECK (Risk_Profile IN ('Conservative', 'Balanced', 'Aggressive'))
);

CREATE TABLE AI_Advice (
    Advice_ID INT AUTO_INCREMENT PRIMARY KEY,
    User_ID INT NOT NULL,
    Stock_ID INT NOT NULL,
    Question_Text TEXT NOT NULL,
    Response_Text TEXT,
    Requested_At DATETIME NOT NULL,
    Advice_Status VARCHAR(10) NOT NULL DEFAULT 'Pending',
    CONSTRAINT fk_advice_user FOREIGN KEY (User_ID) REFERENCES App_User(User_ID) ON DELETE CASCADE,
    CONSTRAINT fk_advice_stock FOREIGN KEY (Stock_ID) REFERENCES Stock(Stock_ID) ON DELETE RESTRICT
);

CREATE TABLE Prediction (
    Prediction_ID INT AUTO_INCREMENT PRIMARY KEY,
    Stock_ID INT NOT NULL,
    Direction VARCHAR(4) NOT NULL,
    Confidence_Percent INT NOT NULL,
    Rationale VARCHAR(500),
    Generated_At DATETIME NOT NULL,
    Engine_Source VARCHAR(10) NOT NULL,
    CONSTRAINT fk_prediction_stock FOREIGN KEY (Stock_ID) REFERENCES Stock(Stock_ID) ON DELETE RESTRICT,
    CONSTRAINT chk_prediction_dir CHECK (Direction IN ('UP', 'DOWN')),
    CONSTRAINT chk_prediction_conf CHECK (Confidence_Percent BETWEEN 50 AND 90)
);

CREATE TABLE Bot_Account (
    Bot_Account_ID INT AUTO_INCREMENT PRIMARY KEY,
    User_ID INT NOT NULL,
    Available_Cash DECIMAL(12,2) NOT NULL,
    Minimum_Confidence INT NOT NULL,
    Bot_Status VARCHAR(8) NOT NULL DEFAULT 'Stopped',
    Created_At DATETIME NOT NULL,
    CONSTRAINT uq_bot_user UNIQUE (User_ID),
    CONSTRAINT fk_bot_user FOREIGN KEY (User_ID) REFERENCES App_User(User_ID) ON DELETE CASCADE,
    CONSTRAINT chk_bot_cash CHECK (Available_Cash >= 0),
    CONSTRAINT chk_bot_conf CHECK (Minimum_Confidence BETWEEN 50 AND 90),
    CONSTRAINT chk_bot_status CHECK (Bot_Status IN ('Running', 'Stopped'))
);

CREATE TABLE Bot_Trade (
    Bot_Trade_ID INT AUTO_INCREMENT PRIMARY KEY,
    Bot_Account_ID INT NOT NULL,
    Prediction_ID INT NOT NULL,
    Side VARCHAR(4) NOT NULL,
    Quantity INT NOT NULL DEFAULT 1,
    Trade_Price DECIMAL(10,2) NOT NULL,
    Decision_Time DATETIME NOT NULL,
    Outcome VARCHAR(20) NOT NULL,
    Log_Text TEXT NOT NULL,
    CONSTRAINT fk_bottrade_bot FOREIGN KEY (Bot_Account_ID) REFERENCES Bot_Account(Bot_Account_ID) ON DELETE CASCADE,
    CONSTRAINT fk_bottrade_prediction FOREIGN KEY (Prediction_ID) REFERENCES Prediction(Prediction_ID) ON DELETE RESTRICT,
    CONSTRAINT chk_bottrade_side CHECK (Side IN ('Buy', 'Sell')),
    CONSTRAINT chk_bottrade_qty CHECK (Quantity = 1),
    CONSTRAINT chk_bottrade_price CHECK (Trade_Price >= 0)
);

CREATE TABLE Mission_Progress (
    Mission_Progress_ID INT AUTO_INCREMENT PRIMARY KEY,
    User_ID INT NOT NULL,
    Mission_Type VARCHAR(15) NOT NULL,
    Mission_Date DATE NOT NULL,
    Completed_At DATETIME NOT NULL,
    XP_Awarded INT NOT NULL,
    CONSTRAINT uq_mission_once UNIQUE (User_ID, Mission_Type, Mission_Date),
    CONSTRAINT fk_mission_user FOREIGN KEY (User_ID) REFERENCES App_User(User_ID) ON DELETE CASCADE,
    CONSTRAINT chk_mission_type CHECK (Mission_Type IN ('Visit', 'Chart Study', 'Demo Trade', 'AI Question')),
    CONSTRAINT chk_mission_xp CHECK (XP_Awarded >= 0)
);

-- ======================================================================
-- PHASE 3:
-- ======================================================================

INSERT INTO App_User (First_Name, Last_Name, Email, Password_Hash, Registration_Date, Account_Status) VALUES
('Aarav', 'Mehta', 'aarav.mehta@example.com', '$2b$10$Qe7mK1pZ8wT3vR5nL2cYhOa9sUfD4gH6jK8lM0nP2qR4sT6uV8wXy', '2026-08-01', 'Active'),
('Diya', 'Sharma', 'diya.sharma@example.com', '$2b$10$Lx2nB7cV9mK4jH1gF6dS3aQ8wE5rT0yU2iO4pA6sD8fG0hJ2kL4zX', '2026-08-03', 'Active'),
('Kabir', 'Singh', 'kabir.singh@example.com', '$2b$10$Hd5fG8jK2lZ4xC6vB9nM1qW3eR7tY0uI5oP8aS2dF4gH6jK9lZ1xC', '2026-08-10', 'Active'),
('Meera', 'Iyer', 'meera.iyer@example.com', '$2b$10$Pw9oI7uY5tR3eW1qA8sD6fG4hJ2kL0zX5cV7bN9mQ1wE3rT5yU7iO', '2026-09-02', 'Active'),
('Rohan', NULL, 'rohan.k@example.com', '$2b$10$Za3xS5dC7fV9gB1hN3jM5kL7qW9eR1tY3uI5oP7aS9dF1gH3jK5lZ', '2026-09-15', 'Inactive');

INSERT INTO Demo_Account (User_ID, Initial_Cash, Available_Cash, Created_Date, Account_Status) VALUES
(1, 100000.00, 64525.00, '2026-08-01', 'Active'),
(2, 100000.00, 83050.00, '2026-08-03', 'Active'),
(3, 100000.00, 79750.00, '2026-08-10', 'Active'),
(4, 100000.00, 100000.00, '2026-09-02', 'Active'),
(5, 100000.00, 100000.00, '2026-09-15', 'Closed');

INSERT INTO Stock (Ticker_Symbol, Company_Name, Exchange, Current_Price, Price_Change_Percent, Sector, Active_Status) VALUES
('RELIANCE', 'Reliance Industries', 'NSE', 1385.40, 0.85, 'Energy', TRUE),
('TCS', 'Tata Consultancy Services', 'NSE', 3421.10, -0.42, 'IT', TRUE),
('INFY', 'Infosys', 'NSE', 1512.75, 1.10, 'IT', TRUE),
('HDFCBANK', 'HDFC Bank', 'NSE', 1690.20, 0.35, 'Banking', TRUE),
('ITC', 'ITC', 'NSE', 412.60, -0.18, 'FMCG', TRUE),
('RELIANCE', 'Reliance Industries', 'BSE', 1385.10, 0.82, 'Energy', TRUE);

INSERT INTO Watchlist_Entry (User_ID, Stock_ID, Date_Added, Alert_Preference) VALUES
(1, 2, '2026-08-02', 'Price Up'),
(1, 4, '2026-08-05', 'None'),
(2, 3, '2026-08-04', 'Both'),
(2, 1, '2026-08-06', 'Price Down'),
(3, 2, '2026-08-12', 'None'),
(4, 5, '2026-09-03', 'Price Up');

INSERT INTO Trade_Order (Demo_Account_ID, Stock_ID, Side, Quantity, Execution_Price, Ordered_At, Order_Status, Rejection_Reason) VALUES
(1, 1, 'Buy', 10, 1350.00, '2026-09-01 10:15:00', 'Executed', NULL),
(1, 3, 'Buy', 20, 1480.00, '2026-09-03 11:00:00', 'Executed', NULL),
(1, 3, 'Sell', 5, 1525.00, '2026-09-20 14:30:00', 'Executed', NULL),
(2, 2, 'Buy', 5, 3390.00, '2026-09-05 09:45:00', 'Executed', NULL),
(2, 4, 'Buy', 100, 1700.00, '2026-09-06 10:05:00', 'Rejected', 'Total value is more than available cash'),
(3, 5, 'Buy', 50, 405.00, '2026-09-08 12:20:00', 'Executed', NULL),
(3, 5, 'Sell', 60, 410.00, '2026-09-18 13:10:00', 'Rejected', 'Quantity is more than shares held'),
(4, 4, 'Buy', 8, 1675.00, '2026-09-10 15:00:00', 'Cancelled', NULL);

INSERT INTO Holding (Demo_Account_ID, Stock_ID, Quantity_Held, Average_Buy_Price, Last_Updated) VALUES
(1, 1, 10, 1350.00, '2026-09-01 10:15:00'),
(1, 3, 15, 1480.00, '2026-09-20 14:30:00'),
(2, 2, 5, 3390.00, '2026-09-05 09:45:00'),
(3, 5, 50, 405.00, '2026-09-08 12:20:00');

INSERT INTO Trading_Plan (User_ID, Risk_Profile, Time_Horizon, Trading_Style, Entry_Trigger, Stop_Rule, Updated_At) VALUES
(1, 'Balanced', '6 months', 'Swing', 'Buy after two green days', 'Sell if down 5%', '2026-08-02 18:00:00'),
(2, 'Conservative', '1 year', 'Long term', 'Buy large caps on dips', 'Sell if down 8%', '2026-08-04 19:30:00'),
(3, 'Aggressive', '1 month', 'Momentum', 'Buy on volume breakout', 'Sell if down 3%', '2026-08-11 20:15:00');

INSERT INTO AI_Advice (User_ID, Stock_ID, Question_Text, Response_Text, Requested_At, Advice_Status) VALUES
(1, 3, 'Why did Infosys go up today?', 'IT stocks moved up after a strong rupee day. This is learning guidance, not financial advice.', '2026-09-03 10:40:00', 'Answered'),
(2, 2, 'Is TCS a good long term pick?', 'Look at earnings growth and debt before deciding. This is learning guidance, not financial advice.', '2026-09-04 21:10:00', 'Answered'),
(3, 5, 'What does a stop loss mean for ITC?', NULL, '2026-09-08 12:05:00', 'Pending'),
(1, 1, 'How is average buy price calculated?', 'It is total amount paid divided by shares held. This is learning guidance, not financial advice.', '2026-09-02 09:00:00', 'Answered');

INSERT INTO Prediction (Stock_ID, Direction, Confidence_Percent, Rationale, Generated_At, Engine_Source) VALUES
(1, 'UP', 78, 'Price above 20 day average with rising volume', '2026-10-01 09:00:00', 'AI'),
(2, 'DOWN', 62, 'Lower highs for three sessions', '2026-10-01 09:00:00', 'Rule'),
(3, 'UP', 85, 'Breakout after results', '2026-10-02 09:00:00', 'AI'),
(5, 'DOWN', 55, 'Weak sector trend', '2026-10-02 09:00:00', 'Rule'),
(4, 'UP', 71, 'Support held twice', '2026-10-03 09:00:00', 'AI');

INSERT INTO Bot_Account (User_ID, Available_Cash, Minimum_Confidence, Bot_Status, Created_At) VALUES
(1, 47115.00, 75, 'Running', '2026-09-25 08:00:00'),
(2, 46806.00, 70, 'Running', '2026-09-26 08:00:00'),
(3, 50000.00, 80, 'Stopped', '2026-09-28 08:00:00');

INSERT INTO Bot_Trade (Bot_Account_ID, Prediction_ID, Side, Quantity, Trade_Price, Decision_Time, Outcome, Log_Text) VALUES
(1, 1, 'Buy', 1, 1380.00, '2026-10-01 09:05:00', 'Executed', 'Confidence 78 >= minimum 75, bought 1 share'),
(1, 3, 'Buy', 1, 1505.00, '2026-10-02 09:05:00', 'Executed', 'Confidence 85 >= minimum 75, bought 1 share'),
(2, 5, 'Buy', 1, 1688.00, '2026-10-03 09:05:00', 'Executed', 'Confidence 71 >= minimum 70, bought 1 share'),
(2, 3, 'Buy', 1, 1506.00, '2026-10-02 09:06:00', 'Executed', 'Confidence 85 >= minimum 70, bought 1 share');

INSERT INTO Mission_Progress (User_ID, Mission_Type, Mission_Date, Completed_At, XP_Awarded) VALUES
(1, 'Visit', '2026-11-01', '2026-11-01 08:10:00', 10),
(1, 'Chart Study', '2026-11-01', '2026-11-01 08:25:00', 20),
(1, 'Visit', '2026-11-02', '2026-11-02 07:55:00', 10),
(1, 'Visit', '2026-11-03', '2026-11-03 08:02:00', 10),
(2, 'Demo Trade', '2026-11-02', '2026-11-02 11:30:00', 30),
(2, 'Visit', '2026-11-02', '2026-11-02 11:00:00', 10),
(3, 'AI Question', '2026-11-03', '2026-11-03 21:15:00', 15);

-- ======================================================================
-- PHASE 3:
-- ======================================================================

-- 1. tables created and rows in each
SHOW TABLES;
SELECT 'App_User' AS Table_Name, COUNT(*) AS Total_Rows FROM App_User UNION ALL SELECT 'Demo_Account', COUNT(*) FROM Demo_Account
UNION ALL SELECT 'Stock', COUNT(*) FROM Stock UNION ALL SELECT 'Watchlist_Entry', COUNT(*) FROM Watchlist_Entry
UNION ALL SELECT 'Trade_Order', COUNT(*) FROM Trade_Order UNION ALL SELECT 'Holding', COUNT(*) FROM Holding
UNION ALL SELECT 'Trading_Plan', COUNT(*) FROM Trading_Plan UNION ALL SELECT 'AI_Advice', COUNT(*) FROM AI_Advice
UNION ALL SELECT 'Prediction', COUNT(*) FROM Prediction UNION ALL SELECT 'Bot_Account', COUNT(*) FROM Bot_Account
UNION ALL SELECT 'Bot_Trade', COUNT(*) FROM Bot_Trade UNION ALL SELECT 'Mission_Progress', COUNT(*) FROM Mission_Progress;

-- 2. structure of two tables
DESCRIBE Trade_Order;
DESCRIBE Holding;

-- 3. foreign keys and their delete rules
SELECT TABLE_NAME, CONSTRAINT_NAME, REFERENCED_TABLE_NAME, DELETE_RULE
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'rise_db'
ORDER BY TABLE_NAME;

-- 4. constraint tests, part 1 (each statement should fail)
INSERT INTO App_User (User_ID, First_Name, Email, Password_Hash) VALUES (1, 'Test', 'test@example.com', 'x');
INSERT INTO App_User (First_Name, Email, Password_Hash) VALUES ('Copy', 'aarav.mehta@example.com', 'x');
INSERT INTO Trade_Order (Demo_Account_ID, Stock_ID, Side, Quantity, Execution_Price, Ordered_At, Order_Status) VALUES (99, 1, 'Buy', 1, 100.00, NOW(), 'Executed');
INSERT INTO Watchlist_Entry (User_ID, Stock_ID, Date_Added) VALUES (1, 2, CURRENT_DATE);

-- 5. constraint tests, part 2 (each statement should fail)
UPDATE Demo_Account SET Available_Cash = -500 WHERE Demo_Account_ID = 1;
INSERT INTO Prediction (Stock_ID, Direction, Confidence_Percent, Generated_At, Engine_Source) VALUES (1, 'UP', 95, NOW(), 'AI');
INSERT INTO Trade_Order (Demo_Account_ID, Stock_ID, Side, Quantity, Execution_Price, Ordered_At, Order_Status) VALUES (1, 1, 'Buy', 5, 1385.40, NOW(), 'Rejected');
DELETE FROM Stock WHERE Stock_ID = 1;

-- 6. portfolio of each learner (Holding, Demo_Account, App_User, Stock)
SELECT u.First_Name, s.Ticker_Symbol, h.Quantity_Held, h.Average_Buy_Price, s.Current_Price,
       h.Quantity_Held * s.Current_Price AS Current_Value,
       ROUND((s.Current_Price - h.Average_Buy_Price) * h.Quantity_Held, 2) AS Profit_Loss
FROM Holding h
JOIN Demo_Account d ON d.Demo_Account_ID = h.Demo_Account_ID
JOIN App_User u ON u.User_ID = d.User_ID
JOIN Stock s ON s.Stock_ID = h.Stock_ID
ORDER BY u.First_Name, s.Ticker_Symbol;

-- order history with Total_Value worked out in the query
SELECT o.Order_ID, u.First_Name, s.Ticker_Symbol, o.Side, o.Quantity, o.Execution_Price,
       o.Quantity * o.Execution_Price AS Total_Value, o.Order_Status
FROM Trade_Order o
JOIN Demo_Account d ON d.Demo_Account_ID = o.Demo_Account_ID
JOIN App_User u ON u.User_ID = d.User_ID
JOIN Stock s ON s.Stock_ID = o.Stock_ID
ORDER BY o.Order_ID;

-- 7. bot trades with the prediction behind them
SELECT bt.Bot_Trade_ID, u.First_Name, s.Ticker_Symbol, p.Direction, p.Confidence_Percent,
       b.Minimum_Confidence, bt.Side, bt.Trade_Price
FROM Bot_Trade bt
JOIN Bot_Account b ON b.Bot_Account_ID = bt.Bot_Account_ID
JOIN App_User u ON u.User_ID = b.User_ID
JOIN Prediction p ON p.Prediction_ID = bt.Prediction_ID
JOIN Stock s ON s.Stock_ID = p.Stock_ID
ORDER BY bt.Bot_Trade_ID;

-- XP leaderboard
SELECT u.First_Name, COUNT(*) AS Missions_Done, SUM(m.XP_Awarded) AS Total_XP
FROM Mission_Progress m
JOIN App_User u ON u.User_ID = m.User_ID
GROUP BY u.User_ID, u.First_Name
ORDER BY Total_XP DESC;

-- 8. watchlist with current price
SELECT u.First_Name, s.Ticker_Symbol, s.Exchange, s.Current_Price, w.Alert_Preference
FROM Watchlist_Entry w
JOIN App_User u ON u.User_ID = w.User_ID
JOIN Stock s ON s.Stock_ID = w.Stock_ID
ORDER BY u.First_Name;

-- 9. lossless join check (rows before and after joining back)
SELECT 'Trade_Order' AS Base_Table,
       (SELECT COUNT(*) FROM Trade_Order) AS Rows_In_Table,
       (SELECT COUNT(*) FROM Trade_Order o
          JOIN Demo_Account d ON d.Demo_Account_ID = o.Demo_Account_ID
          JOIN App_User u ON u.User_ID = d.User_ID
          JOIN Stock s ON s.Stock_ID = o.Stock_ID) AS Rows_After_Join
UNION ALL
SELECT 'Holding', (SELECT COUNT(*) FROM Holding),
       (SELECT COUNT(*) FROM Holding h
          JOIN Demo_Account d ON d.Demo_Account_ID = h.Demo_Account_ID
          JOIN Stock s ON s.Stock_ID = h.Stock_ID)
UNION ALL
SELECT 'Bot_Trade', (SELECT COUNT(*) FROM Bot_Trade),
       (SELECT COUNT(*) FROM Bot_Trade bt
          JOIN Bot_Account b ON b.Bot_Account_ID = bt.Bot_Account_ID
          JOIN Prediction p ON p.Prediction_ID = bt.Prediction_ID
          JOIN Stock s ON s.Stock_ID = p.Stock_ID)
UNION ALL
SELECT 'AI_Advice', (SELECT COUNT(*) FROM AI_Advice),
       (SELECT COUNT(*) FROM AI_Advice a
          JOIN App_User u ON u.User_ID = a.User_ID
          JOIN Stock s ON s.Stock_ID = a.Stock_ID);

-- 10. every determinant is a primary key or unique key (dependency preservation)
SELECT tc.TABLE_NAME, tc.CONSTRAINT_TYPE,
       GROUP_CONCAT(k.COLUMN_NAME ORDER BY k.ORDINAL_POSITION) AS Key_Columns
FROM information_schema.TABLE_CONSTRAINTS tc
JOIN information_schema.KEY_COLUMN_USAGE k
  ON k.CONSTRAINT_SCHEMA = tc.CONSTRAINT_SCHEMA
 AND k.TABLE_NAME = tc.TABLE_NAME
 AND k.CONSTRAINT_NAME = tc.CONSTRAINT_NAME
WHERE tc.CONSTRAINT_SCHEMA = 'rise_db'
  AND tc.CONSTRAINT_TYPE IN ('PRIMARY KEY', 'UNIQUE')
GROUP BY tc.TABLE_NAME, tc.CONSTRAINT_NAME, tc.CONSTRAINT_TYPE
ORDER BY tc.TABLE_NAME, tc.CONSTRAINT_TYPE;

-- ======================================================================
-- PHASE 4:
-- ======================================================================

-- audit table used by trigger 2
DROP TABLE IF EXISTS Stock_Price_Log;
CREATE TABLE Stock_Price_Log (
    Log_ID INT AUTO_INCREMENT PRIMARY KEY,
    Stock_ID INT NOT NULL,
    Old_Price DECIMAL(10,2) NOT NULL,
    New_Price DECIMAL(10,2) NOT NULL,
    Changed_At DATETIME NOT NULL,
    CONSTRAINT fk_pricelog_stock FOREIGN KEY (Stock_ID) REFERENCES Stock(Stock_ID) ON DELETE CASCADE
);

-- function 1, total value of a demo account
DELIMITER $$
DROP FUNCTION IF EXISTS portfolio_value $$
CREATE FUNCTION portfolio_value(p_account INT)
RETURNS DECIMAL(14,2)
READS SQL DATA
BEGIN
    DECLARE v_cash DECIMAL(12,2) DEFAULT NULL;
    DECLARE v_shares DECIMAL(14,2) DEFAULT 0;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_cash = NULL;

    SELECT Available_Cash INTO v_cash FROM Demo_Account WHERE Demo_Account_ID = p_account;
    IF v_cash IS NULL THEN
        RETURN NULL;  -- no such account
    END IF;

    SELECT COALESCE(SUM(h.Quantity_Held * s.Current_Price), 0) INTO v_shares
    FROM Holding h JOIN Stock s ON s.Stock_ID = h.Stock_ID
    WHERE h.Demo_Account_ID = p_account;
    RETURN v_cash + v_shares;
END $$
DELIMITER ;

-- function 2, profit or loss percent of one holding
DELIMITER $$
DROP FUNCTION IF EXISTS holding_return_pct $$
CREATE FUNCTION holding_return_pct(p_holding INT)
RETURNS DECIMAL(8,2)
READS SQL DATA
BEGIN
    DECLARE v_avg DECIMAL(10,2) DEFAULT NULL;
    DECLARE v_price DECIMAL(10,2);
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_avg = NULL;

    SELECT h.Average_Buy_Price, s.Current_Price INTO v_avg, v_price
    FROM Holding h JOIN Stock s ON s.Stock_ID = h.Stock_ID
    WHERE h.Holding_ID = p_holding;
    IF v_avg IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Holding not found';
    END IF;
    IF v_avg = 0 THEN
        RETURN 0;  -- avoids division by zero
    END IF;
    RETURN ROUND((v_price - v_avg) / v_avg * 100, 2);
END $$
DELIMITER ;

-- cursor 1, profit and loss report of every holding
DELIMITER $$
DROP PROCEDURE IF EXISTS portfolio_report $$
CREATE PROCEDURE portfolio_report()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_holding, v_account, v_qty INT;
    DECLARE v_ticker VARCHAR(15);
    DECLARE v_avg, v_price DECIMAL(10,2);
    DECLARE cur_holdings CURSOR FOR
        SELECT h.Holding_ID, h.Demo_Account_ID, s.Ticker_Symbol, h.Quantity_Held,
               h.Average_Buy_Price, s.Current_Price
        FROM Holding h JOIN Stock s ON s.Stock_ID = h.Stock_ID
        ORDER BY h.Demo_Account_ID;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
        SELECT 'Report could not be made' AS Message;

    DROP TEMPORARY TABLE IF EXISTS Report;
    CREATE TEMPORARY TABLE Report (Account INT, Ticker VARCHAR(15), Qty INT,
        Profit_Loss DECIMAL(12,2), Return_Pct DECIMAL(8,2), Result VARCHAR(6));

    OPEN cur_holdings;
    read_loop: LOOP
        FETCH cur_holdings INTO v_holding, v_account, v_ticker, v_qty, v_avg, v_price;
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;
        INSERT INTO Report VALUES (v_account, v_ticker, v_qty, (v_price - v_avg) * v_qty,
            holding_return_pct(v_holding), IF(v_price >= v_avg, 'Profit', 'Loss'));
    END LOOP;
    CLOSE cur_holdings;

    SELECT * FROM Report;
END $$
DELIMITER ;

-- cursor 2, auto trading bot that reads each new prediction
DELIMITER $$
DROP PROCEDURE IF EXISTS run_bot $$
CREATE PROCEDURE run_bot(IN p_bot INT, OUT p_bought INT)
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_pred, v_conf, v_min INT;
    DECLARE v_dir VARCHAR(4);
    DECLARE v_status VARCHAR(8) DEFAULT NULL;
    DECLARE v_price DECIMAL(10,2);
    DECLARE v_cash DECIMAL(12,2);
    DECLARE cur_predictions CURSOR FOR
        SELECT p.Prediction_ID, p.Direction, p.Confidence_Percent, s.Current_Price
        FROM Prediction p JOIN Stock s ON s.Stock_ID = p.Stock_ID
        WHERE p.Prediction_ID NOT IN
            (SELECT Prediction_ID FROM Bot_Trade WHERE Bot_Account_ID = p_bot);
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;  -- undo, then pass the same error to the caller
    END;

    SET p_bought = 0;
    SELECT Available_Cash, Minimum_Confidence, Bot_Status INTO v_cash, v_min, v_status
    FROM Bot_Account WHERE Bot_Account_ID = p_bot;
    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Bot account not found';
    ELSEIF v_status = 'Stopped' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Bot is stopped';
    END IF;

    SET v_done = 0;
    START TRANSACTION;
    OPEN cur_predictions;
    bot_loop: LOOP
        FETCH cur_predictions INTO v_pred, v_dir, v_conf, v_price;
        IF v_done = 1 THEN
            LEAVE bot_loop;
        END IF;
        IF v_dir = 'UP' AND v_conf >= v_min AND v_cash >= v_price THEN
            INSERT INTO Bot_Trade (Bot_Account_ID, Prediction_ID, Side, Quantity,
                                   Trade_Price, Decision_Time, Outcome, Log_Text)
            VALUES (p_bot, v_pred, 'Buy', 1, v_price, NOW(), 'Executed',
                    CONCAT('Confidence ', v_conf, ' >= minimum ', v_min));
            SET v_cash = v_cash - v_price;
            SET p_bought = p_bought + 1;
        END IF;
    END LOOP;
    CLOSE cur_predictions;

    UPDATE Bot_Account SET Available_Cash = v_cash WHERE Bot_Account_ID = p_bot;
    COMMIT;
    SELECT p_bought AS Bought, v_cash AS Cash_Left;
END $$
DELIMITER ;

-- procedure 1, place a buy or sell order on a demo account
DELIMITER $$
DROP PROCEDURE IF EXISTS place_order $$
CREATE PROCEDURE place_order(IN p_account INT, IN p_stock INT, IN p_side VARCHAR(4),
                             IN p_qty INT, OUT p_message VARCHAR(200))
BEGIN
    DECLARE v_price DECIMAL(10,2) DEFAULT NULL;
    DECLARE v_cash DECIMAL(12,2) DEFAULT NULL;
    DECLARE v_held INT DEFAULT 0;
    DECLARE v_order INT;
    DECLARE v_status VARCHAR(10) DEFAULT 'Executed';
    DECLARE v_reason VARCHAR(200) DEFAULT NULL;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SELECT Current_Price INTO v_price FROM Stock WHERE Stock_ID = p_stock;
    SELECT Available_Cash INTO v_cash FROM Demo_Account WHERE Demo_Account_ID = p_account;
    IF v_price IS NULL OR v_cash IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Stock or demo account not found';
    END IF;
    SELECT COALESCE(SUM(Quantity_Held), 0) INTO v_held
    FROM Holding WHERE Demo_Account_ID = p_account AND Stock_ID = p_stock;

    IF p_side = 'Buy' AND p_qty * v_price > v_cash THEN
        SET v_status = 'Rejected', v_reason = 'Not enough cash';
    ELSEIF p_side = 'Sell' AND p_qty > v_held THEN
        SET v_status = 'Rejected', v_reason = 'Not enough shares';
    END IF;

    START TRANSACTION;
    INSERT INTO Trade_Order (Demo_Account_ID, Stock_ID, Side, Quantity, Execution_Price,
                             Ordered_At, Order_Status, Rejection_Reason)
    VALUES (p_account, p_stock, p_side, p_qty, v_price, NOW(), v_status, v_reason);
    SET v_order = LAST_INSERT_ID();

    IF v_status = 'Executed' AND p_side = 'Buy' THEN
        UPDATE Demo_Account SET Available_Cash = Available_Cash - p_qty * v_price
        WHERE Demo_Account_ID = p_account;
        IF v_held = 0 THEN
            INSERT INTO Holding (Demo_Account_ID, Stock_ID, Quantity_Held, Average_Buy_Price, Last_Updated)
            VALUES (p_account, p_stock, p_qty, v_price, NOW());
        ELSE
            UPDATE Holding
            SET Average_Buy_Price = ROUND((Quantity_Held * Average_Buy_Price + p_qty * v_price)
                                          / (Quantity_Held + p_qty), 2),
                Quantity_Held = Quantity_Held + p_qty, Last_Updated = NOW()
            WHERE Demo_Account_ID = p_account AND Stock_ID = p_stock;
        END IF;
    ELSEIF v_status = 'Executed' THEN
        UPDATE Demo_Account SET Available_Cash = Available_Cash + p_qty * v_price
        WHERE Demo_Account_ID = p_account;
        IF p_qty = v_held THEN
            DELETE FROM Holding WHERE Demo_Account_ID = p_account AND Stock_ID = p_stock;
        ELSE
            UPDATE Holding SET Quantity_Held = Quantity_Held - p_qty, Last_Updated = NOW()
            WHERE Demo_Account_ID = p_account AND Stock_ID = p_stock;
        END IF;
    END IF;
    COMMIT;
    SET p_message = CONCAT('Order ', v_order, ' ', v_status, COALESCE(CONCAT(': ', v_reason), ''));
END $$
DELIMITER ;

-- procedure 2, mark a daily mission as done and give XP
DELIMITER $$
DROP PROCEDURE IF EXISTS complete_mission $$
CREATE PROCEDURE complete_mission(IN p_user INT, IN p_type VARCHAR(15),
                                  OUT p_xp INT, OUT p_message VARCHAR(100))
BEGIN
    DECLARE EXIT HANDLER FOR 1062
        SET p_xp = 0, p_message = 'Mission already done today';
    DECLARE EXIT HANDLER FOR 1452
        SET p_xp = 0, p_message = 'User does not exist';
    DECLARE EXIT HANDLER FOR 3819
        SET p_xp = 0, p_message = 'Wrong mission type';

    SET p_xp = CASE p_type
        WHEN 'Visit' THEN 10
        WHEN 'Chart Study' THEN 20
        WHEN 'AI Question' THEN 15
        WHEN 'Demo Trade' THEN 30
        ELSE 0 END;
    INSERT INTO Mission_Progress (User_ID, Mission_Type, Mission_Date, Completed_At, XP_Awarded)
    VALUES (p_user, p_type, CURRENT_DATE, NOW(), p_xp);
    SET p_message = CONCAT('Mission done, +', p_xp, ' XP');
END $$
DELIMITER ;

-- trigger 1, checks every new order before it is saved
DELIMITER $$
DROP TRIGGER IF EXISTS trg_order_before_insert $$
CREATE TRIGGER trg_order_before_insert
BEFORE INSERT ON Trade_Order
FOR EACH ROW
BEGIN
    DECLARE v_status VARCHAR(10);

    SELECT Account_Status INTO v_status FROM Demo_Account
    WHERE Demo_Account_ID = NEW.Demo_Account_ID;
    IF v_status = 'Closed' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Orders are not allowed on a closed demo account';
    END IF;
    IF NEW.Execution_Price IS NULL THEN
        SET NEW.Execution_Price = (SELECT Current_Price FROM Stock WHERE Stock_ID = NEW.Stock_ID);
    END IF;
END $$
DELIMITER ;

-- trigger 2, checks a price change and keeps a log of it
DELIMITER $$
DROP TRIGGER IF EXISTS trg_stock_before_update $$
CREATE TRIGGER trg_stock_before_update
BEFORE UPDATE ON Stock
FOR EACH ROW
BEGIN
    IF NEW.Current_Price <= 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Price must be more than zero';
    END IF;
    IF ABS(NEW.Current_Price - OLD.Current_Price) > OLD.Current_Price * 0.20 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Price change is more than the 20% daily limit';
    END IF;
    IF NEW.Current_Price <> OLD.Current_Price THEN
        SET NEW.Price_Change_Percent =
            ROUND((NEW.Current_Price - OLD.Current_Price) / OLD.Current_Price * 100, 2);
        INSERT INTO Stock_Price_Log (Stock_ID, Old_Price, New_Price, Changed_At)
        VALUES (OLD.Stock_ID, OLD.Current_Price, NEW.Current_Price, NOW());
    END IF;
END $$
DELIMITER ;

-- ======================================================================
-- PHASE 4
-- ======================================================================

-- 1. cursor 1
CALL portfolio_report();

-- 2. cursor 2
CALL run_bot(2, @bought);
SELECT Bot_Trade_ID, Prediction_ID, Trade_Price, Outcome, Log_Text FROM Bot_Trade WHERE Bot_Account_ID = 2;
CALL run_bot(3, @bought);
CALL run_bot(9, @bought);

-- 3. procedure 1
CALL place_order(1, 3, 'Buy', 10, @m1);
CALL place_order(1, 1, 'Sell', 5, @m2);
CALL place_order(1, 3, 'Sell', 50, @m3);
CALL place_order(4, 2, 'Buy', 100, @m4);
SELECT @m1, @m2, @m3, @m4;
CALL place_order(5, 3, 'Buy', 1, @m5);
SELECT d.Available_Cash, h.Stock_ID, h.Quantity_Held, h.Average_Buy_Price
FROM Demo_Account d JOIN Holding h ON h.Demo_Account_ID = d.Demo_Account_ID WHERE d.Demo_Account_ID = 1;

-- 4. procedure 2
CALL complete_mission(4, 'Visit', @x1, @m1);
CALL complete_mission(4, 'Chart Study', @x2, @m2);
CALL complete_mission(4, 'Visit', @x3, @m3);
CALL complete_mission(99, 'Visit', @x4, @m4);
CALL complete_mission(4, 'Dance', @x5, @m5);
SELECT 'User 4 Visit' AS Test, @x1 AS XP, @m1 AS Message
UNION ALL SELECT 'User 4 Chart Study', @x2, @m2
UNION ALL SELECT 'User 4 Visit again', @x3, @m3
UNION ALL SELECT 'User 99 Visit', @x4, @m4
UNION ALL SELECT 'User 4 Dance', @x5, @m5;

-- 5. function 1
SELECT Demo_Account_ID, Initial_Cash, Available_Cash,
       portfolio_value(Demo_Account_ID) AS Total_Value,
       portfolio_value(Demo_Account_ID) - Initial_Cash AS Overall_PL
FROM Demo_Account;
SELECT portfolio_value(99) AS Unknown_Account;

-- 6. function 2
SELECT h.Holding_ID, s.Ticker_Symbol, h.Average_Buy_Price, s.Current_Price,
       holding_return_pct(h.Holding_ID) AS Return_Pct
FROM Holding h JOIN Stock s ON s.Stock_ID = h.Stock_ID;
SELECT holding_return_pct(99);

-- 7. trigger 1
INSERT INTO Trade_Order (Demo_Account_ID, Stock_ID, Side, Quantity, Execution_Price, Ordered_At, Order_Status)
VALUES (5, 2, 'Buy', 2, 3421.10, NOW(), 'Executed');
INSERT INTO Trade_Order (Demo_Account_ID, Stock_ID, Side, Quantity, Execution_Price, Ordered_At, Order_Status)
VALUES (4, 5, 'Buy', 3, NULL, NOW(), 'Cancelled');
SELECT Order_ID, Demo_Account_ID, Stock_ID, Execution_Price, Order_Status
FROM Trade_Order ORDER BY Order_ID DESC LIMIT 1;

-- 8. trigger 2
UPDATE Stock SET Current_Price = 1440.00 WHERE Stock_ID = 3;
SELECT Stock_ID, Ticker_Symbol, Current_Price, Price_Change_Percent FROM Stock WHERE Stock_ID = 3;
SELECT * FROM Stock_Price_Log;
UPDATE Stock SET Current_Price = 2500.00 WHERE Stock_ID = 3;
UPDATE Stock SET Current_Price = 0 WHERE Stock_ID = 5;
