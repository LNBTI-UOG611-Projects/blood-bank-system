# The demonstration user story: play it, look at what it changed, then undo everything.
#   rails story:start    — keep a copy of the database (before the story)
#   rails story:status   — what has the story changed so far?
#   rails story:undo     — put the database back exactly as it was
namespace :story do
  show = lambda do |changes|
    changes.each do |table, c|
      puts format("  %-20s added %-4d changed %-4d removed %d", table, c[:added], c[:changed], c[:removed])
    end
  end

  desc "Keep a copy of the database before the demonstration user story"
  task start: :environment do
    problems = StoryRun.problems
    abort "The story cannot start:\n  - #{problems.join("\n  - ")}" if problems.any? && !StoryRun.started?

    count = StoryRun.start!
    stock = BloodUnit.available.where(blood_group: "AB-").count
    puts "Story started. #{count} tables were copied. After the story, run: rails story:undo"
    puts "AB- units available now: #{stock}#{' (the story expects 0, so the first steps will look different)' if stock.positive?}"
  rescue StoryRun::Error => e
    abort e.message
  end

  desc "Show what the demonstration user story has changed so far"
  task status: :environment do
    changes = StoryRun.differences
    puts changes.empty? ? "Nothing has changed since story:start." : "Changed since story:start:"
    show.call(changes)
  rescue StoryRun::Error => e
    abort e.message
  end

  desc "Undo the demonstration user story: every table goes back to how it was at story:start"
  task undo: :environment do
    undone = StoryRun.undo!
    puts undone.empty? ? "There was nothing to undo." : "Undone:"
    show.call(undone)
    puts "Checked: every table is exactly as it was before the story."
  rescue StoryRun::Error => e
    abort e.message
  end
end
