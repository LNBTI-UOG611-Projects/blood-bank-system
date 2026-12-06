# Dumping only the public schema (config.active_record.dump_schemas) makes
# pg_dump emit "CREATE SCHEMA public;", which fails when the schema is loaded
# into a database that already has it. Strip that line after every dump.
Rake::Task["db:schema:dump"].enhance do
  path = Rails.root.join("db/structure.sql")
  if File.exist?(path)
    sql = File.read(path)
    cleaned = sql.gsub(/^CREATE SCHEMA public;\n\n?/, "")
    File.write(path, cleaned) if cleaned != sql
  end
end
