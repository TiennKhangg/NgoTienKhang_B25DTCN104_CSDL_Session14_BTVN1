USE Session_14_BTVN;
CALL PayHospitalFee(1, 500000);
SELECT * 
FROM Wallets
WHERE patient_id = 1;
SELECT * 
FROM Patient_Invoices
WHERE patient_id = 1;
-- Sau khi chạy procedure:
-- + Tiền trong ví đã bị trừ
-- + Nhưng công nợ chưa giảm vì hệ thống gặp lỗi giữa chừng
--
-- Điều này vi phạm tính ATOMICITY trong ACID.
-- Atomicity yêu cầu Transaction phải "ALL hoặc NOTHING":
-- hoặc toàn bộ thao tác thành công, hoặc thất bại toàn bộ.
DROP PROCEDURE IF EXISTS PayHospitalFee;
DELIMITER //
CREATE PROCEDURE PayHospitalFee(
    IN p_patient_id INT,
    IN p_amount DECIMAL(18,2)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'Transaction da bi huy vi co loi he thong!' AS message;
    END;
	START TRANSACTION;
    UPDATE Wallets
    SET balance = balance - p_amount
    WHERE patient_id = p_patient_id;
    SIGNAL SQLSTATE '45000'
    SET MESSAGE_TEXT = 'Loi: He thong gap su co bat ngo!';
    UPDATE Patient_Invoices
    SET total_due = total_due - p_amount
    WHERE patient_id = p_patient_id;
    COMMIT;
END //
DELIMITER ;
CALL PayHospitalFee(1, 500000);
SELECT * 
FROM Wallets
WHERE patient_id = 1;
SELECT * 
FROM Patient_Invoices
WHERE patient_id = 1;
-- Kết quả mong đợi:
-- + Vì xảy ra lỗi nên ROLLBACK sẽ được kích hoạt
-- + Số dư ví KHÔNG bị trừ
-- + Công nợ cũng KHÔNG thay đổi
-- => Đảm bảo tính Atomicity của Transaction