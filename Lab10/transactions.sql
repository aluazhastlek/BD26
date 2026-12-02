--3. Practical Tasks
--3.1 Setup: Create Test Database
CREATE TABLE accounts (
 id SERIAL PRIMARY KEY,
 name VARCHAR(100) NOT NULL,
 balance DECIMAL(10, 2) DEFAULT 0.00
);
CREATE TABLE products (
 id SERIAL PRIMARY KEY,
 shop VARCHAR(100) NOT NULL,
 product VARCHAR(100) NOT NULL,
 price DECIMAL(10, 2) NOT NULL
);
-- Insert test data
INSERT INTO accounts (name, balance) VALUES
 ('Alice', 1000.00),
 ('Bob', 500.00),
 ('Wally', 750.00);
INSERT INTO products (shop, product, price) VALUES
 ('Joe''s Shop', 'Coke', 2.50),
 ('Joe''s Shop', 'Pepsi', 3.00);

--3.2 Task 1: Basic Transaction with COMMIT
BEGIN;
UPDATE accounts SET balance = balance - 100.00
 WHERE name = 'Alice';
UPDATE accounts SET balance = balance + 100.00
 WHERE name = 'Bob';
COMMIT;
--Answers:
--Question1: Alice's balance - 900, Bob's - 600
--Question2: A single transaction ensures atomicity. Both updates succeed or both are rolled back.
--Question3: Without a transaction, money could be deducted from Alice without being credited to Bob.

--3.2: Using ROLLBACK
BEGIN;
UPDATE accounts
SET balance = balance - 500.00
WHERE name = 'Alice';
SELECT * FROM accounts
WHERE name = 'Alice';
ROLLBACK;
SELECT * FROM accounts
WHERE name = 'Alice';
-- a) Alice's balance before ROLLBACK was 400.
-- b) After ROLLBACK, her balance is 900.
-- c) ROLLBACK is used to undo incorrect operations, failed transactions, or invalid changes.

-- 3.3: Working with SAVEPOINTs
BEGIN;
UPDATE accounts
SET balance = balance - 100.00
WHERE name = 'Alice';
SAVEPOINT my_savepoint;
UPDATE accounts
SET balance = balance + 100.00
WHERE name = 'Bob';
ROLLBACK TO my_savepoint;
UPDATE accounts
SET balance = balance + 100.00
WHERE name = 'Wally';
COMMIT;
SELECT * FROM accounts;
-- a) Alice: 800, Bob: 600, Wally: 850.
-- b) Bob was temporarily credited, but the update was undone by ROLLBACK TO SAVEPOINT.
-- c) SAVEPOINT allows partial rollback without undoing the entire transaction.

--3.4: Isolation Level Demonstration
--Scenario A: READ COMMITTED
--terminal 1
BEGIN TRANSACTION ISOLATION LEVEL READ COMMITTED;
SELECT * FROM products
WHERE shop = 'Joe''s Shop';

SELECT * FROM products
WHERE shop = 'Joe''s Shop';
COMMIT;

--Scenario A: READ COMMITTED
-- The first SELECT returned Coke and Pepsi.
-- The second SELECT returned Fanta.
-- READ COMMITTED allows a transaction to see changes committed by another transaction.

--Scenario B — SERIALIZABLE.
DELETE FROM products
WHERE shop = 'Joe''s Shop';

INSERT INTO products (shop, product, price)
VALUES
    ('Joe''s Shop', 'Coke', 2.50),
    ('Joe''s Shop', 'Pepsi', 3.00);

BEGIN TRANSACTION ISOLATION LEVEL SERIALIZABLE;
SELECT * FROM products
WHERE shop = 'Joe''s Shop';

--after terminal2 execution
SELECT * FROM products
WHERE shop = 'Joe''s Shop';
COMMIT;

-- a) In Scenario A, Terminal 1 sees Coke and Pepsi before Terminal 2 commits, and Fanta after it commits.
-- b) In Scenario B, Terminal 1 sees Coke and Pepsi both before and after Terminal 2 commits.
-- c) READ COMMITTED uses a new snapshot for each query, while SERIALIZABLE maintains a consistent snapshot
-- throughout the transaction and prevents serialization anomalies.

--3.5: Phantom Read Demonstration
BEGIN TRANSACTION ISOLATION LEVEL REPEATABLE READ;
SELECT MAX(price), MIN(price)
FROM products
WHERE shop = 'Joe''s Shop';

SELECT MAX(price), MIN(price)
FROM products
WHERE shop = 'Joe''s Shop';
COMMIT;

SELECT MAX(price), MIN(price)
FROM products
WHERE shop = 'Joe''s Shop';

-- a) No, Terminal 1 does not see the newly inserted product during the transaction.
-- b) A phantom read occurs when repeating a query returns a different set of matching rows.
-- c) SERIALIZABLE prevents phantom reads. In PostgreSQL, REPEATABLE READ also prevents them.

--3.6: Dirty Read Demonstration
BEGIN TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

SELECT * FROM products
WHERE shop = 'Joe''s Shop';

--after terminal2
SELECT * FROM products
WHERE shop = 'Joe''s Shop';

--after rollback
SELECT * FROM products
WHERE shop = 'Joe''s Shop';

COMMIT;

-- a) No, Terminal 1 did not see the uncommitted changes. PostgreSQL treats READ UNCOMMITTED as READ COMMITTED.
-- b) A dirty read occurs when a transaction reads uncommitted changes from another transaction.
-- c) Dirty reads can lead to incorrect decisions based on changes that may later be rolled back.

--4. Independent Exercises
-- Exercise 1: Transfer with sufficient funds
BEGIN;
DO $$
BEGIN
    UPDATE accounts
    SET balance = balance - 200
    WHERE name = 'Bob'
    AND balance >= 200;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Insufficient funds';
    END IF;

    UPDATE accounts
    SET balance = balance + 200
    WHERE name = 'Wally';

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Recipient not found';
    END IF;
END;
$$;
COMMIT;
SELECT * FROM accounts;

-- Exercise 2: Multiple SAVEPOINTs

BEGIN;

INSERT INTO products (shop, product, price)
VALUES ('Joe''s Shop', 'Water', 1.50);

SAVEPOINT sp1;

UPDATE products
SET price = 2.00
WHERE product = 'Water';

SAVEPOINT sp2;

DELETE FROM products
WHERE product = 'Water';

ROLLBACK TO sp1;

COMMIT;

SELECT * FROM products;

-- Water remains in the table with its original price of 1.50. Both UPDATE and DELETE operations were rolled back.

-- Exercise 3: READ COMMITTED
--terminal 1
UPDATE accounts
SET balance = 500
WHERE name = 'Bob';

BEGIN ISOLATION LEVEL READ COMMITTED;

SELECT balance FROM accounts
WHERE name = 'Bob';

UPDATE accounts
SET balance = balance - 400
WHERE name = 'Bob';

COMMIT;

-- Exercise 3: SERIALIZABLE
UPDATE accounts
SET balance = 500
WHERE name = 'Bob';

BEGIN ISOLATION LEVEL SERIALIZABLE;

SELECT balance FROM accounts
WHERE name = 'Bob';

UPDATE accounts
SET balance = balance - 400
WHERE name = 'Bob';
COMMIT;

-- READ COMMITTED allows both withdrawals, resulting in a negative balance of -300.
-- SERIALIZABLE detects the concurrent update conflict and aborts the second transaction. The final balance is 100.
-- A conditional UPDATE with balance >= 400 can prevent insufficient-funds withdrawals.

-- Exercise 4: Sally and Joe
--Scenario A — Inconsistent Results
DELETE FROM products
WHERE shop = 'Joe''s Shop';

INSERT INTO products (shop, product, price)
VALUES
    ('Joe''s Shop', 'Coke', 2.50),
    ('Joe''s Shop', 'Pepsi', 3.00);

SELECT MAX(price)
FROM products
WHERE shop = 'Joe''s Shop';

--after terminal2
SELECT MIN(price)
FROM products
WHERE shop = 'Joe''s Shop';

--Scenario B — Solution
DELETE FROM products
WHERE shop = 'Joe''s Shop';

INSERT INTO products (shop, product, price)
VALUES
    ('Joe''s Shop', 'Coke', 2.50),
    ('Joe''s Shop', 'Pepsi', 3.00);

BEGIN ISOLATION LEVEL REPEATABLE READ;

SELECT MAX(price)
FROM products
WHERE shop = 'Joe''s Shop';

SELECT MIN(price)
FROM products
WHERE shop = 'Joe''s Shop';

COMMIT;

-- MAX = 3.00, MIN = 2.50.
-- The problem occurs because MAX and MIN are calculated using different snapshots.
-- REPEATABLE READ maintains a consistent snapshot and prevents this inconsistency.

-- SELF-ASSESSMENT QUESTIONS

-- 1. ACID Properties
-- Atomicity: All operations succeed or all fail.
-- Consistency: Database rules are preserved.
-- Isolation: Concurrent transactions are controlled.
-- Durability: Committed changes survive system failures.

-- 2. COMMIT vs ROLLBACK
-- COMMIT saves changes.
-- ROLLBACK undoes uncommitted changes.

-- 3. SAVEPOINT
-- SAVEPOINT allows partial rollback within a transaction.

-- 4. Isolation Levels
-- READ UNCOMMITTED: Allows dirty reads in standard SQL.
-- READ COMMITTED: Prevents dirty reads.
-- REPEATABLE READ: Prevents non-repeatable reads.
-- SERIALIZABLE: Prevents serialization anomalies.
-- PostgreSQL also prevents dirty reads under READ UNCOMMITTED
-- and phantom reads under REPEATABLE READ.

-- 5. Dirty Read
-- Reading uncommitted changes from another transaction.

-- 6. Non-repeatable Read
-- Reading the same row twice and receiving different values because another transaction committed an update.

-- 7. Phantom Read
-- Repeating a query and receiving a different set of rows.

-- 8. READ COMMITTED vs SERIALIZABLE
-- READ COMMITTED provides better concurrency in many cases and fewer serialization failures.

-- 9. Transaction Consistency
-- Transactions group related operations and allow incorrect or incomplete changes to be rolled back.

-- 10. System Failure
-- Uncommitted changes are discarded during recovery.
-- Committed changes are preserved.

-- CONCLUSION
-- During this lab, I learned how transactions, savepoints, and isolation levels maintain database consistency
-- and control concurrent operations.