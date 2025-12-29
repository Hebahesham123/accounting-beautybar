-- COMPLETE AND FIXED SETUP SCRIPT FOR ACCOUNTING SYSTEM PRO
-- This script sets up the entire database from scratch, matching exactly what the code expects.
-- Run this once in your Supabase SQL Editor.

-- ========================================================================
-- STEP 0: CLEANUP (WARNING: This deletes existing data)
-- ========================================================================
DROP TABLE IF EXISTS audit_trail CASCADE;
DROP TABLE IF EXISTS journal_entry_lines CASCADE;
DROP TABLE IF EXISTS journal_entries CASCADE;
DROP TABLE IF EXISTS opening_balances CASCADE;
DROP TABLE IF EXISTS accounting_periods CASCADE;
DROP TABLE IF EXISTS accounts CASCADE;
DROP TABLE IF EXISTS account_types CASCADE;
DROP TABLE IF EXISTS users CASCADE;
DROP TABLE IF EXISTS projects CASCADE;
DROP TABLE IF EXISTS purchase_orders CASCADE;

-- ========================================================================
-- STEP 1: USERS TABLE (WITH PIN)
-- ========================================================================
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) UNIQUE NOT NULL,
    name VARCHAR(255) NOT NULL,
    role VARCHAR(50) DEFAULT 'user' CHECK (role IN ('admin', 'accountant', 'user')),
    pin VARCHAR(10),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ========================================================================
-- STEP 2: CHART OF ACCOUNTS (TYPES & ACCOUNTS)
-- ========================================================================
CREATE TABLE account_types (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT,
    normal_balance VARCHAR(10) NOT NULL CHECK (normal_balance IN ('debit', 'credit')),
    is_system BOOLEAN DEFAULT false,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE accounts (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(20) NOT NULL UNIQUE,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    account_type_id UUID REFERENCES account_types(id) ON DELETE RESTRICT,
    parent_account_id UUID REFERENCES accounts(id) ON DELETE SET NULL,
    level INTEGER DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    is_header BOOLEAN DEFAULT false,
    cash_flow_category VARCHAR(20) CHECK (cash_flow_category IN ('operating', 'investing', 'financing')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ========================================================================
-- STEP 3: ACCOUNTING PERIODS, JOURNALS, PROJECTS & POs
-- ========================================================================
CREATE TABLE accounting_periods (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    is_locked BOOLEAN DEFAULT false,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE projects (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL UNIQUE,
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE purchase_orders (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    po_number VARCHAR(50) NOT NULL UNIQUE,
    amount DECIMAL(15, 2) NOT NULL CHECK (amount >= 0),
    description TEXT,
    image_data TEXT, -- Base64 encoded image
    status VARCHAR(20) DEFAULT 'pending' CHECK (status IN ('pending', 'first_approved', 'approved', 'rejected', 'supply_done')),
    rejection_reason TEXT,
    approved_by_1 UUID REFERENCES users(id) ON DELETE SET NULL,
    approved_at_1 TIMESTAMP WITH TIME ZONE,
    approved_by_2 UUID REFERENCES users(id) ON DELETE SET NULL,
    approved_at_2 TIMESTAMP WITH TIME ZONE,
    rejected_by UUID REFERENCES users(id) ON DELETE SET NULL,
    rejected_at TIMESTAMP WITH TIME ZONE,
    created_by UUID REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE journal_entries (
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
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE journal_entry_lines (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    journal_entry_id UUID REFERENCES journal_entries(id) ON DELETE CASCADE,
    account_id UUID REFERENCES accounts(id),
    project_id UUID REFERENCES projects(id) ON DELETE SET NULL,
    description TEXT,
    debit_amount DECIMAL(15,2) DEFAULT 0,
    credit_amount DECIMAL(15,2) DEFAULT 0,
    line_number INTEGER,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- ========================================================================
-- STEP 4: SEED DATA
-- ========================================================================

-- Default Users
INSERT INTO users (id, name, email, role, pin) VALUES
('00000000-0000-0000-0000-000000000001', 'Admin', 'admin@gmail.com', 'admin', '1234'),
('00000000-0000-0000-0000-000000000002', 'Accountant', 'accountant@gmail.com', 'accountant', '5678'),
('00000000-0000-0000-0000-000000000003', 'User', 'user@gmail.com', 'user', '9012');

-- Account Types
INSERT INTO account_types (id, name, description, normal_balance, is_system) VALUES
('11111111-1111-1111-1111-111111111111', 'Assets', 'Resources owned', 'debit', true),
('22222222-2222-2222-2222-222222222222', 'Liabilities', 'Debts owed', 'credit', true),
('33333333-3333-3333-3333-333333333333', 'Equity', 'Owner interest', 'credit', true),
('44444444-4444-4444-4444-444444444444', 'Revenue', 'Income earned', 'credit', true),
('55555555-5555-5555-5555-555555555555', 'Expenses', 'Costs incurred', 'debit', true);

-- Basic Accounts (Headers)
INSERT INTO accounts (id, code, name, description, account_type_id, is_header) VALUES
('10000000-1000-1000-1000-100000000001', '1000', 'ASSETS', 'Total Assets', '11111111-1111-1111-1111-111111111111', true),
('20000000-2000-2000-2000-200000000001', '2000', 'LIABILITIES', 'Total Liabilities', '22222222-2222-2222-2222-222222222222', true),
('30000000-3000-3000-3000-300000000001', '3000', 'EQUITY', 'Total Equity', '33333333-3333-3333-3333-333333333333', true),
('40000000-4000-4000-4000-400000000001', '4000', 'REVENUE', 'Total Revenue', '44444444-4444-4444-4444-444444444444', true),
('50000000-5000-5000-5000-500000000001', '5000', 'EXPENSES', 'Total Expenses', '55555555-5555-5555-5555-555555555555', true);

-- Default Projects
INSERT INTO projects (id, name, description, is_active) VALUES
('00000000-0000-0000-0000-000000000001', 'Project A', 'Main production project', true),
('00000000-0000-0000-0000-000000000002', 'Project B', 'Marketing campaign', true),
('00000000-0000-0000-0000-000000000003', 'Project C', 'Internal research', true);

-- Some Operational Accounts
INSERT INTO accounts (code, name, description, account_type_id, parent_account_id, cash_flow_category) VALUES
('1100', 'Cash at Bank', 'Primary bank account', '11111111-1111-1111-1111-111111111111', '10000000-1000-1000-1000-100000000001', 'operating'),
('4100', 'Service Revenue', 'Income from services', '44444444-4444-4444-4444-444444444444', '40000000-4000-4000-4000-400000000001', NULL),
('5100', 'Rent Expense', 'Office rent', '55555555-5555-5555-5555-555555555555', '50000000-5000-5000-5000-500000000001', 'operating');

-- ========================================================================
-- STEP 5: INDEXES & POLICIES (RLS)
-- ========================================================================
CREATE INDEX idx_accounts_code ON accounts(code);
CREATE INDEX idx_accounts_type ON accounts(account_type_id);
CREATE INDEX idx_journal_entries_date ON journal_entries(entry_date);

-- Enable RLS and add "Allow All" policies for now (as app handles auth via API)
ALTER TABLE accounts ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Public Read" ON accounts FOR SELECT USING (true);
CREATE POLICY "Public Insert" ON accounts FOR INSERT WITH CHECK (true);
CREATE POLICY "Public Update" ON accounts FOR UPDATE USING (true);

ALTER TABLE account_types ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Public Read Types" ON account_types FOR SELECT USING (true);

ALTER TABLE users ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Public Read Users" ON users FOR SELECT USING (true);

ALTER TABLE journal_entries ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Public All Journals" ON journal_entries FOR ALL USING (true);

ALTER TABLE journal_entry_lines ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Public All Journal Lines" ON journal_entry_lines FOR ALL USING (true);

ALTER TABLE projects ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Public Read Projects" ON projects FOR SELECT USING (true);
CREATE POLICY "Public Manage Projects" ON projects FOR ALL USING (true);

ALTER TABLE purchase_orders ENABLE ROW LEVEL SECURITY;
CREATE POLICY "Public All POs" ON purchase_orders FOR ALL USING (true);

-- ========================================================================
-- DONE! Your database is now ready and matches the code's expectations.
-- ========================================================================

