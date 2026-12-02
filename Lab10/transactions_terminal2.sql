--terminal 2
BEGIN;
DELETE FROM products
WHERE shop = 'Joe''s Shop';
INSERT INTO products (shop, product, price)
VALUES ('Joe''s Shop', 'Fanta', 3.50);
COMMIT;

--3.5: Phantom Read Demonstration
BEGIN;
INSERT INTO products (shop, product, price)
VALUES ('Joe''s Shop', 'Sprite', 4.00);
COMMIT;

--3.6: Dirty Read Demonstration
BEGIN;

UPDATE products
SET price = 99.99
WHERE product = 'Fanta';

ROLLBACK;

--TASK4
--terminal 2
BEGIN ISOLATION LEVEL READ COMMITTED;

SELECT balance FROM accounts
WHERE name = 'Bob';

UPDATE accounts
SET balance = balance - 400
WHERE name = 'Bob';

COMMIT;

SELECT * FROM accounts
WHERE name = 'Bob';

--SERIALIZABLE
BEGIN ISOLATION LEVEL SERIALIZABLE;

SELECT balance FROM accounts
WHERE name = 'Bob';

UPDATE accounts
SET balance = balance - 400
WHERE name = 'Bob';

ROLLBACK;
SELECT * FROM accounts
WHERE name = 'Bob';

---- Exercise 4: Sally and Joe
--Scenario A — Inconsistent Results
BEGIN;

DELETE FROM products
WHERE shop = 'Joe''s Shop';

INSERT INTO products (shop, product, price)
VALUES ('Joe''s Shop', 'Fanta', 3.50);

COMMIT;

--Scenario B — Solution
BEGIN;

DELETE FROM products
WHERE shop = 'Joe''s Shop';

INSERT INTO products (shop, product, price)
VALUES ('Joe''s Shop', 'Fanta', 3.50);

COMMIT;