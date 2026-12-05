# frozen_string_literal: true

module RailsAiAdmin
  RAILS_PATCH_FLOORS = { "7.0" => "7.0.10", "7.1" => "7.1.6", "7.2" => "7.2.4", "8.1" => "8.1.4.1" }.freeze
  VERSION = "1.0.0.pre.2.dev"

  def self.rails_version_problem(version)
    series = version.segments.first(2).join(".")
    floor = RAILS_PATCH_FLOORS[series]
    return "Rails #{version} is outside the supported series (#{RAILS_PATCH_FLOORS.keys.join(', ')})." unless floor
    "Rails #{series} requires patch #{floor} or newer." if version < Gem::Version.new(floor)
  end
end
