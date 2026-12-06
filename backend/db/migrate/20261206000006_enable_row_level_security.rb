# Supabase exposes every table in the public schema through its REST/GraphQL
# Data API (callable with the project's public "anon" key). Enabling row level
# security with NO policies blocks that path completely, so data is reachable
# only through the Rails API, which enforces roles and institution scope (FR-03).
#
# Rails connects as the table owner, which bypasses RLS, so the app is unaffected.
# Harmless on a plain PostgreSQL server. Every new table needs the same treatment:
# test/models/row_level_security_test.rb fails if one is missing.
class EnableRowLevelSecurity < ActiveRecord::Migration[8.1]
  def up
    public_tables.each { |t| execute "ALTER TABLE #{quote_table_name(t)} ENABLE ROW LEVEL SECURITY" }
  end

  def down
    public_tables.each { |t| execute "ALTER TABLE #{quote_table_name(t)} DISABLE ROW LEVEL SECURITY" }
  end

  private

  def public_tables
    select_values("SELECT tablename FROM pg_tables WHERE schemaname = 'public'")
  end
end
