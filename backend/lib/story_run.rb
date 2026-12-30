# Undo for the demonstration user story (docs: Blood Bank user story, "Undo" section).
#
#   rails story:start    → keeps a copy of every table as it is NOW
#   … play the story in the app, always with the same story users …
#   rails story:status   → shows what the story added or changed (changes nothing)
#   rails story:undo     → puts every table back exactly as it was at story:start
#
# How it works: the copy lives in its own database schema ("story_backup"), next to the real tables.
# Undo runs in ONE transaction: put the copy back, compare every table with the copy, and only then save.
# If anything is different, the whole undo is cancelled and the data stays as it was.
# Id counters go back too, so the next run gives the same request and unit numbers.
#
# Development and test only. The app itself can still never change or delete audit rows (FR-43):
# this is a reset tool for the synthetic demo database, not a feature of the system.
module StoryRun
  BACKUP = "story_backup".freeze
  SKIP = %w[schema_migrations ar_internal_metadata].freeze

  # The accounts the story CREATES. The same three every time, so they must not exist before a run.
  STORY_EMAILS = %w[story.donor@bbms.test story.sponsor@bbms.test story.technician@bbms.test].freeze
  # The accounts the story USES (made by rails db:seed)
  SEED_EMAILS = %w[admin@bbms.test campmanager@bbms.test officer@bbms.test bankmanager@bbms.test
                   technician@bbms.test requester@bbms.test].freeze

  Error = Class.new(StandardError)

  module_function

  def started?
    db.select_value("SELECT 1 FROM information_schema.schemata WHERE schema_name = '#{BACKUP}'").present?
  end

  # Problems that would stop the story half-way. Empty list = ready.
  def problems
    missing = SEED_EMAILS - User.where(email: SEED_EMAILS, active: true).pluck(:email)
    left_over = User.where(email: STORY_EMAILS).order(:email).pluck(:email)
    list = []
    list << "These accounts are missing or disabled: #{missing.join(', ')}. Run: rails db:seed" if missing.any?
    list << "These story accounts already exist: #{left_over.join(', ')}. The story was played without story:start." if left_over.any?
    list << "No active rule set. Log in as Admin and activate one in Rule settings." unless RuleSet.active_set
    list
  end

  def start!
    guard!
    raise Error, "A story is already running. Finish it with: rails story:undo" if started?

    db.transaction do
      db.execute("CREATE SCHEMA #{BACKUP}")
      tables.each { |t| db.execute("CREATE TABLE #{BACKUP}.#{q(t)} AS TABLE public.#{q(t)}") }
      db.execute("CREATE TABLE #{BACKUP}.id_counters (table_name text, last_value bigint, is_called boolean)")
      tables.each do |t|
        counter = counter_of(t)
        db.execute("INSERT INTO #{BACKUP}.id_counters SELECT #{db.quote(t)}, last_value, is_called FROM #{counter}") if counter
      end
    end
    tables.size
  end

  # { "users" => { added: 3, changed: 1, removed: 0 }, ... } — only tables that are different from the copy
  def differences
    raise Error, "No story is running. Start one with: rails story:start" unless started?

    tables.each_with_object({}) do |t, result|
      now = "public.#{q(t)}"
      before = "#{BACKUP}.#{q(t)}"
      row = db.select_one(<<~SQL)
        SELECT count(*) FILTER (WHERE b.id IS NULL) AS added,
               count(*) FILTER (WHERE n.id IS NULL) AS removed,
               count(*) FILTER (WHERE n.id IS NOT NULL AND b.id IS NOT NULL AND to_jsonb(n) <> to_jsonb(b)) AS changed
        FROM #{now} n FULL JOIN #{before} b ON b.id = n.id
      SQL
      counts = { added: row["added"].to_i, changed: row["changed"].to_i, removed: row["removed"].to_i }
      result[t] = counts if counts.values.any?(&:positive?)
    end
  end

  # Returns what was undone (the differences before the undo)
  def undo!
    guard!
    undone = differences
    db.transaction do
      db.execute("SET LOCAL lock_timeout = '15s'") # do not wait for ever if the app is busy
      db.execute("TRUNCATE #{tables.map { |t| "public.#{q(t)}" }.join(', ')}")
      parents_first.each do |t|
        columns = db.columns(t).map { |c| q(c.name) }.join(", ")
        db.execute("INSERT INTO public.#{q(t)} (#{columns}) SELECT #{columns} FROM #{BACKUP}.#{q(t)}")
      end
      db.select_rows("SELECT table_name, last_value, is_called FROM #{BACKUP}.id_counters").each do |(t, last, called)|
        db.execute("SELECT setval(#{db.quote(counter_of(t))}, #{last.to_i}, #{db.quote(called)})")
      end
      left = differences
      raise Error, "Undo stopped, nothing was changed. Still different: #{left.keys.join(', ')}" if left.any?

      db.execute("DROP SCHEMA #{BACKUP} CASCADE")
    end
    undone
  end

  # ------------------------------------------------------------------ helpers
  def guard!
    raise Error, "The story tool is for development only." if Rails.env.production?
  end

  def db = ActiveRecord::Base.lease_connection

  def q(name) = db.quote_table_name(name)

  # Every table of the app (each has an id column)
  def tables
    db.select_values(<<~SQL) - SKIP
      SELECT t.table_name::text FROM information_schema.tables t
      JOIN information_schema.columns c ON c.table_schema = t.table_schema AND c.table_name = t.table_name AND c.column_name = 'id'
      WHERE t.table_schema = 'public' AND t.table_type = 'BASE TABLE' ORDER BY t.table_name
    SQL
  end

  def counter_of(table)
    db.select_value("SELECT pg_get_serial_sequence(#{db.quote("public.#{table}")}, 'id')")
  end

  # Foreign keys: users before donors, donors before donations … so every row finds its parent
  def parents_first
    links = db.select_rows(<<~SQL)
      SELECT child.relname::text, parent.relname::text FROM pg_constraint k
      JOIN pg_class child ON child.oid = k.conrelid JOIN pg_class parent ON parent.oid = k.confrelid
      WHERE k.contype = 'f' AND k.connamespace = 'public'::regnamespace
    SQL
    waiting = tables
    ordered = []
    until waiting.empty?
      ready = waiting.reject { |t| links.any? { |child, parent| child == t && parent != t && waiting.include?(parent) } }
      raise Error, "These tables point at each other: #{waiting.join(', ')}" if ready.empty?

      ordered.concat(ready)
      waiting -= ready
    end
    ordered
  end
end
