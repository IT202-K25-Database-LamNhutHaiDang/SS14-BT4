-- PHẦN 1: KHỞI TẠO DATABASE

DROP DATABASE IF EXISTS RikkeiClinicDB;

CREATE DATABASE RikkeiClinicDB;

USE RikkeiClinicDB;

-- PHẦN 2: TẠO CẤU TRÚC BẢNG

CREATE TABLE Patients (
    patient_id INT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL
);

CREATE TABLE Wallets (
    patient_id INT PRIMARY KEY,

    balance DECIMAL(18,2) NOT NULL DEFAULT 0,

    FOREIGN KEY (patient_id)
        REFERENCES Patients(patient_id)
);

CREATE TABLE Patient_Invoices (
    patient_id INT PRIMARY KEY,

    total_due DECIMAL(18,2) NOT NULL DEFAULT 0,

    FOREIGN KEY (patient_id)
        REFERENCES Patients(patient_id)
);

-- PHẦN 3: DỮ LIỆU MẪU

INSERT INTO Patients VALUES
(1, 'Nguyen Van An'),
(2, 'Tran Thi Binh');

INSERT INTO Wallets VALUES
(1, 500000),
(2, 30000);

INSERT INTO Patient_Invoices VALUES
(1, 200000),
(2, 100000);

-- PHẦN 4: PHÂN TÍCH INPUT / OUTPUT

/*
INPUT:
------------------------------------------------

1. p_patient_id
   -> mã bệnh nhân

2. p_payment_amount
   -> số tiền thanh toán

=> sử dụng tham số IN
vì dữ liệu được truyền vào procedure.


OUTPUT:
------------------------------------------------

1. p_message
   -> thông báo trạng thái xử lý

Ví dụ:
- 'Thanh toan thanh cong'
- 'Loi: So du vi khong du'
- 'Loi: So tien thanh toan khong hop le'

=> sử dụng tham số OUT
để trả dữ liệu ngược ra ngoài.
*/

-- PHẦN 5: ĐỀ XUẤT 2 CHIẾN LƯỢC

/*
CHIẾN LƯỢC 1

Ý tưởng:
- Chạy trực tiếp các lệnh UPDATE
- Chỉ dùng Exception Handler của Database

Ví dụ:
UPDATE Wallets ...
UPDATE Patient_Invoices ...

Nếu có lỗi SQL:
=> rollback transaction


ƯU ĐIỂM:
------------------------------------------------
- Code ngắn
- Dễ triển khai
- Ít bước xử lý


NHƯỢC ĐIỂM:
------------------------------------------------
- Không kiểm tra logic nghiệp vụ
- Có thể gây âm ví
- Không kiểm tra dữ liệu âm
- Không chủ động ngăn dữ liệu sai
- Rủi ro tài chính cao


CHIẾN LƯỢC 2

Ý tưởng:
- Truy xuất dữ liệu trước
- Kiểm tra:
    + số tiền có hợp lệ không
    + số dư ví có đủ không

Chỉ khi dữ liệu hợp lệ:
=> mới cho phép UPDATE

Nếu vi phạm:
=> rollback ngay
=> trả thông báo lỗi


ƯU ĐIỂM:
------------------------------------------------
- Chủ động kiểm soát dữ liệu
- Không bị âm ví
- Dữ liệu luôn đồng bộ
- Đảm bảo an toàn tài chính
- Dễ kiểm soát nghiệp vụ


NHƯỢC ĐIỂM:
------------------------------------------------
- Code dài hơn
- Nhiều bước xử lý hơn
*/

-- PHẦN 6: SO SÁNH VÀ LỰA CHỌN

/*
+-------------------------+------------------+------------------+
| TIÊU CHÍ                | CHIẾN LƯỢC 1     | CHIẾN LƯỢC 2     |
+-------------------------+------------------+------------------+
| Kiểm tra số dư ví       | Không            | Có               |
| Kiểm tra số tiền âm     | Không            | Có               |
| Chủ động rollback       | Thấp             | Cao              |
| Độ an toàn dữ liệu      | Trung bình       | Cao              |
| Rủi ro thất thoát tiền  | Cao              | Thấp             |
| Phù hợp hệ thống tài chính | Không tối ưu  | Rất phù hợp      |
+-------------------------+------------------+------------------+


KẾT LUẬN:
------------------------------------------------
Lựa chọn CHIẾN LƯỢC 2 để triển khai.

Lý do:
- Kiểm soát dữ liệu chủ động
- Đảm bảo tính toàn vẹn dữ liệu
- Không phát sinh âm ví
- Hạn chế tối đa rủi ro tài chính
*/

-- PHẦN 7: THIẾT KẾ LUỒNG XỬ LÝ

/*
BƯỚC 1:
Khởi tạo transaction
=> START TRANSACTION


BƯỚC 2:
Kiểm tra số tiền thanh toán:
- phải lớn hơn 0


BƯỚC 3:
Truy xuất số dư ví hiện tại


BƯỚC 4:
Đối chiếu số dư:
- nếu số dư < số tiền thanh toán
=> rollback
=> trả thông báo lỗi


BƯỚC 5:
Nếu hợp lệ:
- trừ tiền trong ví
- giảm công nợ viện phí


BƯỚC 6:
Xác nhận transaction
=> COMMIT


BƯỚC 7:
Trả thông báo thành công


CÁC MỐC GIAO DỊCH:
------------------------------------------------

START TRANSACTION:
=> trước toàn bộ xử lý

ROLLBACK:
=> khi dữ liệu không hợp lệ
=> hoặc có lỗi hệ thống

COMMIT:
=> sau khi cả 2 UPDATE thành công
*/

-- PHẦN 8: TRIỂN KHAI STORED PROCEDURE

DELIMITER //

CREATE PROCEDURE ProcessWalletPayment(
    IN p_patient_id INT,
    IN p_payment_amount DECIMAL(18,2),

    OUT p_message VARCHAR(255)
)
BEGIN

    -- KHAI BÁO BIẾN

    DECLARE v_wallet_balance DECIMAL(18,2);

    -- HANDLER:
    -- rollback nếu có lỗi SQL

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN

        ROLLBACK;

        SET p_message =
        'Loi: He thong gap su co';

    END;

    -- KHỞI TẠO TRANSACTION

    START TRANSACTION;

    -- KIỂM TRA SỐ TIỀN HỢP LỆ

    IF p_payment_amount <= 0 THEN

        ROLLBACK;

        SET p_message =
        'Loi: So tien thanh toan khong hop le';

    ELSE

        -- LẤY SỐ DƯ VÍ

        SELECT balance
        INTO v_wallet_balance
        FROM Wallets
        WHERE patient_id = p_patient_id;

        -- KIỂM TRA SỐ DƯ

        IF v_wallet_balance < p_payment_amount THEN

            ROLLBACK;

            SET p_message =
            'Loi: So du vi khong du';

        ELSE
            -- THAO TÁC 1:
            -- Trừ tiền ví

            UPDATE Wallets
            SET balance = balance - p_payment_amount
            WHERE patient_id = p_patient_id;

            -- THAO TÁC 2:
            -- Giảm công nợ
            
            UPDATE Patient_Invoices
            SET total_due = total_due - p_payment_amount
            WHERE patient_id = p_patient_id;

            -- XÁC NHẬN GIAO DỊCH

            COMMIT;

            -- THÔNG BÁO THÀNH CÔNG

            SET p_message =
            'Thanh toan thanh cong';

        END IF;

    END IF;

END //

DELIMITER ;

-- PHẦN 9: KIỂM THỬ

-- TEST CASE 1:
-- GIAO DỊCH HỢP LỆ

CALL ProcessWalletPayment(
    1,
    100000,
    @message
);

SELECT @message;


/*
KẾT QUẢ MONG ĐỢI:

Wallets.balance:
500000 -> 400000

Patient_Invoices.total_due:
200000 -> 100000

Thông báo:
'Thanh toan thanh cong'
*/

-- TEST CASE 2:
-- SỐ DƯ KHÔNG ĐỦ

CALL ProcessWalletPayment(
    2,
    50000,
    @message
);

SELECT @message;


/*
KẾT QUẢ MONG ĐỢI:

Wallets.balance:
vẫn là 30000

Patient_Invoices.total_due:
không thay đổi

Thông báo:
'Loi: So du vi khong du'
*/

-- TEST CASE 3:
-- SỐ TIỀN ÂM

CALL ProcessWalletPayment(
    1,
    -50000,
    @message
);

SELECT @message;


/*
KẾT QUẢ MONG ĐỢI:

Không có dữ liệu thay đổi.

Thông báo:
'Loi: So tien thanh toan khong hop le'
*/

-- KIỂM TRA DỮ LIỆU CUỐI

SELECT * FROM Wallets;

SELECT * FROM Patient_Invoices;

-- KẾT LUẬN

/*
Procedure đã đảm bảo:

1. Không cho phép âm ví
2. Không thất thoát tiền
3. Có rollback khi lỗi
4. Có kiểm tra dữ liệu đầu vào
5. Có thông báo trạng thái rõ ràng

Các kỹ thuật sử dụng:

- Transaction
- START TRANSACTION
- COMMIT
- ROLLBACK
- Validation
- IF ELSE
- OUT parameter
- EXIT HANDLER

=> Đảm bảo Atomicity và Consistency
trong nguyên lý ACID.
*/