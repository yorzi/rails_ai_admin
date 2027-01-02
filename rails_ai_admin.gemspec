# frozen_string_literal: true

require_relative "lib/rails_ai_admin/version"

Gem::Specification.new do |spec|
  spec.name = "rails_ai_admin"
  spec.version = RailsAiAdmin::VERSION
  spec.authors = [ "Andy Wang" ]
  spec.email = [ "wangyaodi@gmail.com" ]
  spec.summary = "A Rails admin with optional AI proposals, human review and audited changes"
  spec.description = "A self-hosted Rails admin with typed resources, host-defined permissions and an optional assistant that proposes record changes for human approval."
  spec.license = "MIT"
  spec.homepage = "https://github.com/yorzi/rails_ai_admin"
  spec.required_ruby_version = ">= 3.3"
  spec.files = Dir["{app,config,db,lib}/**/*", "README.md", "LICENSE", "SECURITY.md", "CHANGELOG.md", "THIRD_PARTY_NOTICES.md"].select { |path| File.file?(path) }
  spec.require_paths = [ "lib" ]
  spec.metadata["rubygems_mfa_required"] = "true"
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["allowed_push_host"] = "https://unreleased.invalid"
  publishing = spec.metadata["allowed_push_host"] == "https://rubygems.org"
  ref = publishing ? "v#{spec.version}" : "main"
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/#{ref}/CHANGELOG.md"
  spec.metadata["bug_tracker_uri"] = "#{spec.homepage}/issues"
  docs_base = publishing ? "" : "next/"
  spec.metadata["documentation_uri"] = "https://rails-ai-admin.wangyaodi.com/#{docs_base}getting-started/"

  spec.add_dependency "base64", "~> 0.3"
  spec.add_dependency "bigdecimal"
  spec.add_dependency "rails", ">= 7.0.10", "< 8.2"
  spec.add_dependency "after_commit_everywhere", "~> 1.6"
  spec.add_dependency "fugit", "~> 1.14"
  spec.add_dependency "json_schemer", "~> 2.5"
  # allow_duplicate_key (template override headers) arrived in json 2.13.
  spec.add_dependency "json", ">= 2.13", "< 4"
  spec.add_dependency "turbo-rails", "~> 2.0"
  spec.add_dependency "stimulus-rails", "~> 1.3"
end
