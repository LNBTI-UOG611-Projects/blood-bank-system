require "test_helper"

# Supabase's Data API must never reach application tables (see the
# EnableRowLevelSecurity migration). New tables must enable RLS too.
class RowLevelSecurityTest < ActiveSupport::TestCase
  test "every public table has row level security enabled" do
    missing = ApplicationRecord.connection.select_values(<<~SQL)
      SELECT c.relname FROM pg_class c
      JOIN pg_namespace n ON n.oid = c.relnamespace
      WHERE n.nspname = 'public' AND c.relkind = 'r' AND NOT c.relrowsecurity
    SQL
    assert_empty missing, "Enable row level security on: #{missing.join(', ')} (ALTER TABLE … ENABLE ROW LEVEL SECURITY)"
  end
end
