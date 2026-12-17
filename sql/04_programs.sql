-- RISE Phase 4: cursors, procedures, functions and triggers
USE rise_db;

-- part 1: audit table used by trigger 2
DROP TABLE IF EXISTS Stock_Price_Log;
CREATE TABLE Stock_Price_Log (
    Log_ID INT AUTO_INCREMENT PRIMARY KEY,
    Stock_ID INT NOT NULL,
    Old_Price DECIMAL(10,2) NOT NULL,
    New_Price DECIMAL(10,2) NOT NULL,
    Changed_At DATETIME NOT NULL,
    CONSTRAINT fk_pricelog_stock FOREIGN KEY (Stock_ID) REFERENCES Stock(Stock_ID) ON DELETE CASCADE
);

-- part 2: function 1, total value of a demo account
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

-- part 3: function 2, profit or loss percent of one holding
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

-- part 4: cursor 1, profit and loss report of every holding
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

-- part 5: cursor 2, auto trading bot that reads each new prediction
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

-- part 6: procedure 1, place a buy or sell order on a demo account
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

-- part 7: procedure 2, mark a daily mission as done and give XP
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

-- part 8: trigger 1, checks every new order before it is saved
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

-- part 9: trigger 2, checks a price change and keeps a log of it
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
