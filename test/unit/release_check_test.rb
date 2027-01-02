# frozen_string_literal: true

require "minitest/autorun"
require "fileutils"
require "tmpdir"
require_relative "../../script/support/release_check"

class ReleaseCheckTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)

  def statuses(check) = check.checks.to_h { |entry| [ entry.name, entry.status ] }

  def test_the_tree_is_consistent_in_candidate_ci
    check = ReleaseCheck.new(ROOT, candidate: true)
    assert_empty check.errors.map(&:message)
    result = statuses(check)
    assert_includes %i[closed review], result.fetch("publish_gate")
    %w[version host_pins docs_config changelog package_files metadata].each { |name| assert_equal :ok, result.fetch(name), name }
  end

  def test_a_release_version_requires_synchronized_metadata
    with_version_fixture("1.0.1", released: true, heading: "1.0.1") do |check|
      check.define_singleton_method(:version) { "1.0.2" }
      %i[host_pins_check docs_config_check changelog_check].each do |name|
        assert_equal :error, check.send(name).status, name
      end
    end
  end

  def test_only_numeric_patch_versions_are_accepted
    %w[1.0.1.dev 1.0.1.rc1 1.0.1.pre.1 1.02 1.0.02 invalid].each do |version|
      check = ReleaseCheck.new(ROOT)
      check.define_singleton_method(:version) { version }
      assert_equal :error, statuses(check).fetch("version"), version
    end
  end

  def test_approved_patch_release_requires_an_open_push_host
    with_version_fixture("1.0.20", released: true, heading: "1.0.20 (2027-01-02)") do |check|
      %i[version_check host_pins_check docs_config_check changelog_check].each do |name|
        assert_equal :ok, check.send(name).status, name
      end
      assert_equal :review, check.send(:publish_gate_check).status
    end
    with_version_fixture("1.0.20", released: true, heading: "1.0.20", blocked: true) do |check, root|
      assert_equal :error, check.send(:publish_gate_check).status
      assert_equal :closed, ReleaseCheck.new(root, candidate: true).send(:publish_gate_check).status
    end
  end

  def test_unreleased_patch_requires_a_closed_push_host
    with_version_fixture("1.0.1", released: false, heading: "Unreleased", blocked: true) do |check|
      assert_equal :ok, check.send(:docs_config_check).status
      assert_equal :ok, check.send(:changelog_check).status
      assert_equal :closed, check.send(:publish_gate_check).status
    end
    with_version_fixture("1.0.1", released: false, heading: "Unreleased") do |check, root|
      assert_equal :error, check.send(:publish_gate_check).status
      assert_equal :error, ReleaseCheck.new(root, candidate: true).send(:publish_gate_check).status
    end
  end

  def test_release_flag_and_first_changelog_heading_must_agree
    with_version_fixture("1.0.1", released: false, heading: "1.0.1") do |check|
      assert_equal :error, check.send(:changelog_check).status
    end
    with_version_fixture("1.0.1", released: true, heading: "Unreleased\n\n## 1.0.1") do |check|
      assert_equal :error, check.send(:changelog_check).status
    end
    with_version_fixture("1.0.1", released: "false", heading: "Unreleased") do |check|
      assert_equal :error, check.send(:docs_config_check).status
      assert_equal :error, check.send(:publish_gate_check).status
    end
  end

  def test_packaged_host_rails_pins_must_satisfy_the_runtime_floor
    with_version_fixture("1.0.1", released: true, heading: "1.0.1") do |check, root|
      path = File.join(root, ReleaseCheck::HOST_GEMFILES.first)
      File.write(path, File.read(path).sub('"8.1.4.1"', '"8.1.4"'))
      result = check.send(:host_pins_check)
      assert_equal :error, result.status
      assert_match(/Rails pins/, result.message)
    end
  end

  private

  def with_version_fixture(version, released:, heading:, blocked: false)
    Dir.mktmpdir("raa-release-check") do |root|
      paths = [ "lib/rails_ai_admin", "docs/site", "spec_hosts/session_sqlite", "spec_hosts/devise_postgres" ]
      paths.each { |path| FileUtils.mkdir_p(File.join(root, path)) }
      File.write(File.join(root, "lib/rails_ai_admin/version.rb"), %(VERSION = "#{version}"\n))
      File.write(File.join(root, "docs/site/_config.yml"), { "version" => version, "released" => released }.to_yaml)
      File.write(File.join(root, "CHANGELOG.md"), "# Changes\n\n## #{heading}\n")
      ReleaseCheck::HOST_GEMFILES.each { |path| File.write(File.join(root, path), %(gem "rails_ai_admin", "#{version}"\ngem "rails", "8.1.4.1"\n)) }
      host = blocked ? ReleaseCheck::BLOCKED_PUSH_HOST : "https://rubygems.org"
      File.write(File.join(root, "rails_ai_admin.gemspec"), <<~RUBY)
        Gem::Specification.new do |spec|
          spec.name = "rails_ai_admin"
          spec.version = "#{version}"
          spec.add_dependency "rails", ">= 8.1.4.1", "< 8.2"
          spec.metadata["allowed_push_host"] = "#{host}"
        end
      RUBY
      yield ReleaseCheck.new(root), root
    end
  end
end
