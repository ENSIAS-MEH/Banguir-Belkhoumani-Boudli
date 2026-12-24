-- TheWallet database schema (PostgreSQL 18). All amounts are in MAD.
-- WARNING: running this script again deletes all data in these tables.

DROP TABLE IF EXISTS report_advice, report_category_totals, monthly_reports,
                    budgets, transactions, recurring_items, categories, users;

CREATE TABLE users (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name          VARCHAR(100) NOT NULL,
    email         VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL
);

-- Shared list of categories, the same for every user.
CREATE TABLE categories (
    id   BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name VARCHAR(50) NOT NULL,
    type VARCHAR(7)  NOT NULL CHECK (type IN ('INCOME', 'EXPENSE')),
    UNIQUE (name, type),
    UNIQUE (id, type)              -- target of the composite foreign keys below
);

-- Monthly salary, rent, subscriptions.
CREATE TABLE recurring_items (
    id          BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id     BIGINT        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    category_id BIGINT        NOT NULL,
    label       VARCHAR(100)  NOT NULL,
    amount      NUMERIC(12,2) NOT NULL CHECK (amount > 0),
    type        VARCHAR(7)    NOT NULL CHECK (type IN ('INCOME', 'EXPENSE')),
    payment_day SMALLINT      NOT NULL CHECK (payment_day BETWEEN 1 AND 31),
    active      BOOLEAN       NOT NULL DEFAULT TRUE,
    FOREIGN KEY (category_id, type) REFERENCES categories (id, type),
    UNIQUE (id, user_id)
);

CREATE TABLE transactions (
    id                BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id           BIGINT        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    category_id       BIGINT        NOT NULL,
    recurring_item_id BIGINT,                     -- empty for a one-off entry
    label             VARCHAR(100)  NOT NULL,
    amount            NUMERIC(12,2) NOT NULL CHECK (amount > 0),
    tx_date           DATE          NOT NULL,
    type              VARCHAR(7)    NOT NULL CHECK (type IN ('INCOME', 'EXPENSE')),
    FOREIGN KEY (category_id, type) REFERENCES categories (id, type),
    -- a transaction can only come from a recurring item of the same user
    FOREIGN KEY (recurring_item_id, user_id) REFERENCES recurring_items (id, user_id)
);

CREATE INDEX idx_transactions_user_date ON transactions (user_id, tx_date);

-- A recurring item is recorded at most once per month.
CREATE UNIQUE INDEX uq_transactions_recurring_month
    ON transactions (recurring_item_id,
                    (EXTRACT(YEAR FROM tx_date)),
                    (EXTRACT(MONTH FROM tx_date)));

CREATE TABLE budgets (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id       BIGINT        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    category_id   BIGINT        NOT NULL,
    category_type VARCHAR(7)    NOT NULL DEFAULT 'EXPENSE' CHECK (category_type = 'EXPENSE'),
    monthly_limit NUMERIC(12,2) NOT NULL CHECK (monthly_limit > 0),
    FOREIGN KEY (category_id, category_type) REFERENCES categories (id, type),
    UNIQUE (user_id, category_id)
);

-- A snapshot of a finished month: it does not change if old entries are edited.
CREATE TABLE monthly_reports (
    id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id         BIGINT        NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    report_month    DATE          NOT NULL CHECK (EXTRACT(DAY FROM report_month) = 1),
    total_income    NUMERIC(12,2) NOT NULL,
    total_expense   NUMERIC(12,2) NOT NULL,
    closing_balance NUMERIC(12,2) NOT NULL,
    UNIQUE (user_id, report_month)
);

CREATE TABLE report_category_totals (
    report_id   BIGINT        NOT NULL REFERENCES monthly_reports (id) ON DELETE CASCADE,
    category_id BIGINT        NOT NULL REFERENCES categories (id),
    amount      NUMERIC(12,2) NOT NULL,
    PRIMARY KEY (report_id, category_id)
);

CREATE TABLE report_advice (
    report_id BIGINT       NOT NULL REFERENCES monthly_reports (id) ON DELETE CASCADE,
    position  SMALLINT     NOT NULL,
    message   VARCHAR(500) NOT NULL,
    PRIMARY KEY (report_id, position)
);
