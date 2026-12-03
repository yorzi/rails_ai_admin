# frozen_string_literal: true

require "bundler/setup"
require "digest"
require "json"
require "rubygems/package"
require_relative "../lib/rails_ai_admin/version"

# Run in the release checkout after building and checking the frontend assets.
# The runtime graph is this bundle's platform resolution. The root digest names
# the particular package; hosts can resolve different permitted versions.
root = File.expand_path("..", __dir__)
package = File.join(root, "pkg/rails_ai_admin-#{RailsAiAdmin::VERSION}.gem")
spec = Gem::Package.new(package).spec
abort "Package version differs from checkout" unless spec.name == "rails_ai_admin" && spec.version.to_s == RailsAiAdmin::VERSION
resolved = Bundler.load.specs.to_h { |entry| [ entry.name, entry ] }
components = {}
edges = {}
ref_for = ->(entry) { "pkg:gem/#{entry.name}@#{entry.version}" }
root_ref = ref_for.call(spec)
queue = [ spec ]
until queue.empty?
  entry = queue.shift
  ref = ref_for.call(entry)
  next if edges.key?(ref)
  requirements = entry.runtime_dependencies.map { |dep| resolved.fetch(dep.name) }
  edges[ref] = requirements.map(&ref_for)
  components[ref] = { type: "library", name: entry.name, version: entry.version.to_s, "bom-ref": ref, purl: ref }
  queue.concat(requirements)
end

lock = JSON.parse(File.read(File.join(root, "frontend/package-lock.json"))).fetch("packages")
lock.fetch("").fetch("dependencies").each_key do |name|
  entry = lock.fetch("node_modules/#{name}")
  version = entry.fetch("version")
  ref = "pkg:npm/#{name.sub("@", "%40")}@#{version}"
  components[ref] = { type: "library", name: name, version: version, "bom-ref": ref, purl: ref }
  edges[root_ref] << ref
  # The two embedded Hotwired packages currently have no dependencies.
  abort "Review the transitive asset dependencies of #{name}" if entry.fetch("dependencies", {}).any?
  edges[ref] = []
end

source = File.join(root, "frontend/vendor/rails_tool_views_controller.js")
version = File.open(source, &:readline).match(/Vendored from rails_tool_views ([0-9.]+),/).captures.first
controller_ref = "pkg:gem/rails_tool_views@#{version}#app/assets/javascripts/rails_tool_views_controller.js"
components[controller_ref] = { type: "file", name: "rails_tool_views Stimulus controller", version: version, "bom-ref": controller_ref, purl: controller_ref,
  hashes: [ { alg: "SHA-256", content: Digest::SHA256.file(source).hexdigest } ] }
edges[root_ref] << controller_ref
edges[controller_ref] = []
subject = components.delete(root_ref).merge(hashes: [ { alg: "SHA-256", content: Digest::SHA256.file(package).hexdigest } ])
puts JSON.pretty_generate(bomFormat: "CycloneDX", specVersion: "1.6", version: 1, metadata: { component: subject },
  components: components.sort.map(&:last), dependencies: edges.sort.map { |ref, requires| { ref: ref, dependsOn: requires.uniq.sort } })
