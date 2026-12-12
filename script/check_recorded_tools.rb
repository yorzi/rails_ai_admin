# frozen_string_literal: true

# Offline release check. A filtered run cannot establish coverage of the whole archive.
require "tmpdir"
dir = Dir.mktmpdir("raa-recorded-tools-")
at_exit { FileUtils.remove_entry_secure(dir) }
ENV["RAA_TEST_DATABASE_URL"] = "sqlite3:#{dir}/test.sqlite3"
ENV["RAA_RECORD"] = ENV["RAA_REGRADE"] = "0"
ENV.delete("OPENROUTER_API_KEY")

$LOAD_PATH.unshift(File.expand_path("../test", __dir__))
require "contract/assistant_eval_recorded_test"
require "integration/openrouter_recorded_test"

Minitest.after_run do
  files = Dir.glob("openrouter/**/*.yml", base: RecordedProvider::CASSETTES)
  missing = files.map { |file| file.delete_suffix(".yml") } - RecordedProvider.replayed.to_a
  warn "\nOpenRouter tool definitions: #{RecordedProvider.replayed.size} replayed, #{missing.size} missing."
  missing.each { |path| warn "Not replayed: #{path}" }
  abort "Incomplete replay coverage" if files.empty? || missing.any?
  puts "All #{files.size} recordings match current tool definitions."
end
