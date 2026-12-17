-- RISE Phase 3: sample records
USE rise_db;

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
