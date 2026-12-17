-- RISE Phase 3: verification queries
USE rise_db;

-- shot 1: tables created and rows in each
SHOW TABLES;
SELECT 'App_User' AS Table_Name, COUNT(*) AS Total_Rows FROM App_User UNION ALL SELECT 'Demo_Account', COUNT(*) FROM Demo_Account
UNION ALL SELECT 'Stock', COUNT(*) FROM Stock UNION ALL SELECT 'Watchlist_Entry', COUNT(*) FROM Watchlist_Entry
UNION ALL SELECT 'Trade_Order', COUNT(*) FROM Trade_Order UNION ALL SELECT 'Holding', COUNT(*) FROM Holding
UNION ALL SELECT 'Trading_Plan', COUNT(*) FROM Trading_Plan UNION ALL SELECT 'AI_Advice', COUNT(*) FROM AI_Advice
UNION ALL SELECT 'Prediction', COUNT(*) FROM Prediction UNION ALL SELECT 'Bot_Account', COUNT(*) FROM Bot_Account
UNION ALL SELECT 'Bot_Trade', COUNT(*) FROM Bot_Trade UNION ALL SELECT 'Mission_Progress', COUNT(*) FROM Mission_Progress;

-- shot 2: structure of two tables
DESCRIBE Trade_Order;
DESCRIBE Holding;

-- shot 3: foreign keys and their delete rules
SELECT TABLE_NAME, CONSTRAINT_NAME, REFERENCED_TABLE_NAME, DELETE_RULE
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'rise_db'
ORDER BY TABLE_NAME;

-- shot 4: constraint tests, part 1 (each statement should fail)
INSERT INTO App_User (User_ID, First_Name, Email, Password_Hash) VALUES (1, 'Test', 'test@example.com', 'x');
INSERT INTO App_User (First_Name, Email, Password_Hash) VALUES ('Copy', 'aarav.mehta@example.com', 'x');
INSERT INTO Trade_Order (Demo_Account_ID, Stock_ID, Side, Quantity, Execution_Price, Ordered_At, Order_Status) VALUES (99, 1, 'Buy', 1, 100.00, NOW(), 'Executed');
INSERT INTO Watchlist_Entry (User_ID, Stock_ID, Date_Added) VALUES (1, 2, CURRENT_DATE);

-- shot 5: constraint tests, part 2 (each statement should fail)
UPDATE Demo_Account SET Available_Cash = -500 WHERE Demo_Account_ID = 1;
INSERT INTO Prediction (Stock_ID, Direction, Confidence_Percent, Generated_At, Engine_Source) VALUES (1, 'UP', 95, NOW(), 'AI');
INSERT INTO Trade_Order (Demo_Account_ID, Stock_ID, Side, Quantity, Execution_Price, Ordered_At, Order_Status) VALUES (1, 1, 'Buy', 5, 1385.40, NOW(), 'Rejected');
DELETE FROM Stock WHERE Stock_ID = 1;

-- shot 6: portfolio of each learner (Holding, Demo_Account, App_User, Stock)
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

-- shot 7: bot trades with the prediction behind them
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

-- shot 8: watchlist with current price
SELECT u.First_Name, s.Ticker_Symbol, s.Exchange, s.Current_Price, w.Alert_Preference
FROM Watchlist_Entry w
JOIN App_User u ON u.User_ID = w.User_ID
JOIN Stock s ON s.Stock_ID = w.Stock_ID
ORDER BY u.First_Name;

-- shot 9: lossless join check (rows before and after joining back)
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

-- shot 10: every determinant is a primary key or unique key (dependency preservation)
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
