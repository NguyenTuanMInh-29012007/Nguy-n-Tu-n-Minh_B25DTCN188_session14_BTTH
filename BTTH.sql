use rikkeiclinicdb;


DELIMITER //
CREATE PROCEDURE ProcessEquipmentPurchase(
	IN p_patient_id INT,
    IN p_product_id INT,
    IN p_quantity INT
)
BEGIN
	DECLARE Total_amount DECIMAL(18,2);
	DECLARE v_price DECIMAL(18,2);
    DECLARE v_balance DECIMAL(18,2);
    DECLARE v_stock INT;
    DECLARE v_status VARCHAR(20);
    
    -- TRANSACTION
	START TRANSACTION; 
    
    -- lấy dữ liệu
    SELECT price, stock INTO v_price, v_stock
    FROM products
    WHERE product_id = p_product_id;
    
    SELECT balance, status INTO v_balance, v_status
    FROM Wallets
    WHERE patient_id = p_patient_id;
    
    -- 
    IF p_quantity > v_stock THEN 
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Thất bại: Kho không đủ sản phẩm';
	END IF;
    
	-- tính thành tiền
    SET total_amount = p_quantity * v_price;
    
    IF total_amount > v_balance THEN 
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Thất bại: Số dư ví không đủ';
	END IF;
    
    
    -- kiểm tra trạng thái
    IF v_status = 'Inactive' THEN 
		SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Thất bại: Ví đang bị khóa';
	END IF;
    
    
    -- trừ số lượng mua
	UPDATE Products
    SET stock = stock - p_quantity
    WHERE product_id = p_product_id;
    
    -- trừ thành tiền vào số dư ví của bệnh nhân
	UPDATE wallets
    SET balance = balance - total_amount
    WHERE patient_id = p_patient_id;
        
    COMMIT;
    
    SELECT 'Thành công: Đã xử lý đơn hàng';
    
END //
DELIMITER ;

-- 1. test hành công
CALL ProcessEquipmentPurchase(1, 1, 1);

-- 2.Lỗi out of stock
CALL ProcessEquipmentPurchase(1, 1, 30);

-- 3. Lỗi  Insufficient funds
CALL ProcessEquipmentPurchase(1, 1, 5);

-- 4. Lỗi Locked Account
CALL ProcessEquipmentPurchase(3, 1, 1);

SELECT * FROM products;
SELECT * FROM wallets;
