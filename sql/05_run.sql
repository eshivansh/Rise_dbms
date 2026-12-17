-- shot 1: cursor 1
CALL portfolio_report();

-- shot 2: cursor 2
CALL run_bot(2, @bought);
SELECT Bot_Trade_ID, Prediction_ID, Trade_Price, Outcome, Log_Text FROM Bot_Trade WHERE Bot_Account_ID = 2;
CALL run_bot(3, @bought);
CALL run_bot(9, @bought);

-- shot 3: procedure 1
CALL place_order(1, 3, 'Buy', 10, @m1);
CALL place_order(1, 1, 'Sell', 5, @m2);
CALL place_order(1, 3, 'Sell', 50, @m3);
CALL place_order(4, 2, 'Buy', 100, @m4);
SELECT @m1, @m2, @m3, @m4;
CALL place_order(5, 3, 'Buy', 1, @m5);
SELECT d.Available_Cash, h.Stock_ID, h.Quantity_Held, h.Average_Buy_Price
FROM Demo_Account d JOIN Holding h ON h.Demo_Account_ID = d.Demo_Account_ID WHERE d.Demo_Account_ID = 1;

-- shot 4: procedure 2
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

-- shot 5: function 1
SELECT Demo_Account_ID, Initial_Cash, Available_Cash,
       portfolio_value(Demo_Account_ID) AS Total_Value,
       portfolio_value(Demo_Account_ID) - Initial_Cash AS Overall_PL
FROM Demo_Account;
SELECT portfolio_value(99) AS Unknown_Account;

-- shot 6: function 2
SELECT h.Holding_ID, s.Ticker_Symbol, h.Average_Buy_Price, s.Current_Price,
       holding_return_pct(h.Holding_ID) AS Return_Pct
FROM Holding h JOIN Stock s ON s.Stock_ID = h.Stock_ID;
SELECT holding_return_pct(99);

-- shot 7: trigger 1
INSERT INTO Trade_Order (Demo_Account_ID, Stock_ID, Side, Quantity, Execution_Price, Ordered_At, Order_Status)
VALUES (5, 2, 'Buy', 2, 3421.10, NOW(), 'Executed');
INSERT INTO Trade_Order (Demo_Account_ID, Stock_ID, Side, Quantity, Execution_Price, Ordered_At, Order_Status)
VALUES (4, 5, 'Buy', 3, NULL, NOW(), 'Cancelled');
SELECT Order_ID, Demo_Account_ID, Stock_ID, Execution_Price, Order_Status
FROM Trade_Order ORDER BY Order_ID DESC LIMIT 1;

-- shot 8: trigger 2
UPDATE Stock SET Current_Price = 1440.00 WHERE Stock_ID = 3;
SELECT Stock_ID, Ticker_Symbol, Current_Price, Price_Change_Percent FROM Stock WHERE Stock_ID = 3;
SELECT * FROM Stock_Price_Log;
UPDATE Stock SET Current_Price = 2500.00 WHERE Stock_ID = 3;
UPDATE Stock SET Current_Price = 0 WHERE Stock_ID = 5;
