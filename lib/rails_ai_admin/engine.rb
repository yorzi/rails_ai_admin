# frozen_string_literal: true

module RailsAiAdmin
  # Mountable Rails engine. AI integrations remain unloaded during this slice.
  class Engine < ::Rails::Engine
    isolate_namespace RailsAiAdmin

    initializer "rails_ai_admin.runtime" do
      # Rails main prereleases are exercised separately by the advisory job.
      issue = RailsAiAdmin.rails_version_problem(Rails.gem_version)
      raise ConfigurationError, issue if issue && !Rails.gem_version.prerelease?
      if Rails::VERSION::MAJOR == 7 && Gem::Version.new(JSON::VERSION) >= Gem::Version.new("3")
        raise ConfigurationError, 'Rails 7 needs gem "json", ">= 2.13", "< 3" in the host Gemfile.'
      end
    end

    initializer "rails_ai_admin.request_logging" do |app|
      app.middleware.insert_before Rails::Rack::Logger, RequestLogFilter
    end

    initializer "rails_ai_admin.assets" do |app|
      if app.config.respond_to?(:assets)
        app.config.assets.paths << root.join("app/assets/builds").to_s
        if app.config.assets.respond_to?(:precompile)
          app.config.assets.precompile += %w[rails_ai_admin.css rails_ai_admin.js]
        end
      end
    end

    config.to_prepare { RailsAiAdmin.prepare! }
    config.after_initialize { RailsAiAdmin.configuration.finalize! }
  end
end
