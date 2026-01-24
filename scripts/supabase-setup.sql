-- Combined initialization SQL for the Accounting System Pro on Supabase.
-- Run the entire file once in the Supabase SQL editor to build the schema,
-- extend the users table with PIN support, and seed the default users.

-- ========================================================================
-- Step 1: schema creation
-- ========================================================================

-- Create the main tables for the accounting system

-- Users table for authentication and permissions
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) UNIQUE NOT NULL,
    name VARCHAR(255) NOT NULL,
    role VARCHAR(50) DEFAULT 'user' CHECK (role IN ('admin', 'accountant', 'user')),
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Chart of Accounts with hierarchical structure
CREATE TABLE IF NOT EXISTS accounts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(20) UNIQUE NOT NULL,
    name VARCHAR(255) NOT NULL,
    account_type VARCHAR(50) NOT NULL CHECK (account_type IN ('Asset', 'Liability', 'Equity', 'Revenue', 'Expense')),
    parent_account_id UUID REFERENCES accounts(id),
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    level INTEGER DEFAULT 1,
    lft INTEGER,
    rgt INTEGER,
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Accounting periods
CREATE TABLE IF NOT EXISTS accounting_periods (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    is_locked BOOLEAN DEFAULT false,
    created_at TIMESTAMP DEFAULT NOW()
);

-- Journal entries header
CREATE TABLE IF NOT EXISTS journal_entries (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    entry_number VARCHAR(50) UNIQUE NOT NULL,
    entry_date DATE NOT NULL,
    description TEXT NOT NULL,
    reference VARCHAR(100),
    total_debit DECIMAL(15,2) DEFAULT 0,
    total_credit DECIMAL(15,2) DEFAULT 0,
    is_balanced BOOLEAN DEFAULT false,
    period_id UUID REFERENCES accounting_periods(id),
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP DEFAULT NOW(),
    updated_at TIMESTAMP DEFAULT NOW()
);

-- Journal entry lines (detail)
CREATE TABLE IF NOT EXISTS journal_entry_lines (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    journal_entry_id UUID REFERENCES journal_entries(id) ON DELETE CASCADE,
    account_id UUID REFERENCES accounts(id),
    description TEXT,
    debit_amount DECIMAL(15,2) DEFAULT 0,
    credit_amount DECIMAL(15,2) DEFAULT 0,
    line_number INTEGER,
    created_at TIMESTAMP DEFAULT NOW()
);

-- Opening balances
CREATE TABLE IF NOT EXISTS opening_balances (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    account_id UUID REFERENCES accounts(id),
    period_id UUID REFERENCES accounting_periods(id),
    balance DECIMAL(15,2) DEFAULT 0,
    balance_type VARCHAR(10) CHECK (balance_type IN ('debit', 'credit')),
    created_at TIMESTAMP DEFAULT NOW(),
    UNIQUE(account_id, period_id)
);

-- Audit trail
CREATE TABLE IF NOT EXISTS audit_trail (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    table_name VARCHAR(100) NOT NULL,
    record_id UUID NOT NULL,
    action VARCHAR(20) NOT NULL CHECK (action IN ('INSERT', 'UPDATE', 'DELETE')),
    old_values JSONB,
    new_values JSONB,
    changed_by UUID REFERENCES users(id),
    changed_at TIMESTAMP DEFAULT NOW()
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_accounts_parent ON accounts(parent_account_id);
CREATE INDEX IF NOT EXISTS idx_accounts_type ON accounts(account_type);
CREATE INDEX IF NOT EXISTS idx_accounts_lft_rgt ON accounts(lft, rgt);
CREATE INDEX IF NOT EXISTS idx_journal_entries_date ON journal_entries(entry_date);
CREATE INDEX IF NOT EXISTS idx_journal_entry_lines_account ON journal_entry_lines(account_id);
CREATE INDEX IF NOT EXISTS idx_journal_entry_lines_entry ON journal_entry_lines(journal_entry_id);

-- ========================================================================
-- Step 2: add PIN column to the users table
-- ========================================================================

-- Add PIN column if it doesn't exist
DO $$ 
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' 
        AND column_name = 'pin'
    ) THEN
        ALTER TABLE users ADD COLUMN pin VARCHAR(10);
        COMMENT ON COLUMN users.pin IS 'PIN code for user authentication (4-10 digits)';
    END IF;
END $$;

-- Update existing users with PINs if they don't have one
UPDATE users SET pin = '1234' WHERE email = 'admin@gmail.com' AND pin IS NULL;
UPDATE users SET pin = '5678' WHERE email = 'accountant@gmail.com' AND pin IS NULL;
UPDATE users SET pin = '9012' WHERE email = 'user@gmail.com' AND pin IS NULL;

-- Also update old example.com emails if they exist
UPDATE users SET pin = '1234' WHERE email = 'admin@example.com' AND pin IS NULL;
UPDATE users SET pin = '5678' WHERE email = 'accountant@example.com' AND pin IS NULL;
UPDATE users SET pin = '9012' WHERE email = 'test1@example.com' AND pin IS NULL;

-- ========================================================================
-- Step 3: reset/create the default users (admin, accountant, user)
-- WARNING: the following block deletes existing records from the users table
-- ========================================================================

-- Step 1: Delete all existing users
DELETE FROM users;

-- Step 2: Ensure PIN column exists
DO $$ 
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM information_schema.columns 
        WHERE table_name = 'users' 
        AND column_name = 'pin'
    ) THEN
        ALTER TABLE users ADD COLUMN pin VARCHAR(10);
        COMMENT ON COLUMN users.pin IS 'PIN code for user authentication (4-10 digits)';
    END IF;
END $$;

-- Step 3: Create Admin User (Full Access - Can edit users and set permissions)
INSERT INTO users (id, name, email, role, pin, created_at, updated_at) VALUES
('00000000-0000-0000-0000-000000000001', 'Admin', 'admin@gmail.com', 'admin', '1234', NOW(), NOW());

-- Step 4: Create Accountant1 User (Can view and edit accounting data)
INSERT INTO users (id, name, email, role, pin, created_at, updated_at) VALUES
('00000000-0000-0000-0000-000000000002', 'Accountant1', 'accountant@gmail.com', 'accountant', '5678', NOW(), NOW());

-- Step 5: Create Regular User (View Only - Cannot edit)
INSERT INTO users (id, name, email, role, pin, created_at, updated_at) VALUES
('00000000-0000-0000-0000-000000000003', 'User', 'user@gmail.com', 'user', '9012', NOW(), NOW());

-- Step 6: Verify all users were created successfully
SELECT 
  id, 
  name, 
  email, 
  role, 
  CASE WHEN pin IS NOT NULL THEN '***' || RIGHT(pin, 1) ELSE 'No PIN' END as pin_preview,
  created_at,
  updated_at
FROM users 
ORDER BY 
  CASE role 
    WHEN 'admin' THEN 1 
    WHEN 'accountant' THEN 2 
    WHEN 'user' THEN 3 
  END, 
  name;

-- Step 7: Show summary
SELECT 
  role,
  COUNT(*) as user_count,
  STRING_AGG(name, ', ') as user_names
FROM users
GROUP BY role
ORDER BY 
  CASE role 
    WHEN 'admin' THEN 1 
    WHEN 'accountant' THEN 2 
    WHEN 'user' THEN 3 
  END;


