-- RISE Phase 3: normalized tables (BCNF)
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
