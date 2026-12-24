-- Sample data. Run once, after schema.sql.

INSERT INTO categories (name, type) VALUES
    ('Salary', 'INCOME'),
    ('Other income', 'INCOME'),
    ('Rent', 'EXPENSE'),
    ('Food', 'EXPENSE'),
    ('Transport', 'EXPENSE'),
    ('Health', 'EXPENSE'),
    ('Subscriptions', 'EXPENSE'),
    ('Other', 'EXPENSE');

-- Demo user. The password hash is a placeholder: this account cannot log in.
INSERT INTO users (name, email, password_hash)
VALUES ('Demo User', 'demo@example.com', 'PLACEHOLDER_NOT_A_REAL_HASH');

INSERT INTO recurring_items (user_id, category_id, label, amount, type, payment_day)
SELECT u.id, c.id, v.label, v.amount, c.type, v.payment_day
FROM (VALUES ('Salary',        'Monthly salary', 8000.00, 1),
             ('Rent',          'Flat rent',      2500.00, 5),
             ('Subscriptions', 'Internet',        249.00, 10))
         AS v(category, label, amount, payment_day)
JOIN categories c ON c.name = v.category
CROSS JOIN users u
WHERE u.email = 'demo@example.com';

-- December entries created from the recurring items.
INSERT INTO transactions (user_id, category_id, recurring_item_id, label, amount, tx_date, type)
SELECT user_id, category_id, id, label, amount, make_date(2026, 12, payment_day), type
FROM recurring_items;

-- One-off entries.
INSERT INTO transactions (user_id, category_id, label, amount, tx_date, type)
SELECT u.id, c.id, v.label, v.amount, v.tx_date, c.type
FROM (VALUES ('Food',      'Groceries', 620.50, DATE '2026-12-08'),
             ('Transport', 'Tram card', 230.00, DATE '2026-12-03'),
             ('Food',      'Restaurant', 180.00, DATE '2026-12-19'))
         AS v(category, label, amount, tx_date)
JOIN categories c ON c.name = v.category
CROSS JOIN users u
WHERE u.email = 'demo@example.com';

INSERT INTO budgets (user_id, category_id, monthly_limit)
SELECT u.id, c.id, 1000.00
FROM users u
JOIN categories c ON c.name = 'Food'
WHERE u.email = 'demo@example.com';
