# frozen_string_literal: true

require "test_helper"
require "support/database"
require "minitest/mock"

class ScopedAdminCustomerPolicy
  attr_reader :context, :record
  def initialize(context, record)
    @context, @record = context, record
  end
  def index? = true
  def show? = record.account_id == context.tenant.id
  def create? = context.actor.id == 1 && record.new_record? && record.account_id == context.tenant.id
  def update? = context.actor.id == 1 && show?
  def destroy? = update?
  def readable_fields = %i[id name]
  def writable_fields = context.actor.id == 1 ? [ :name ] : []
  def searchable_fields = [ :name ]
  def sortable_fields = []
  def assistant? = true
  def share_reports? = context.actor.id == 1 && record == Customer
  def run_recipe?(slug) = context.actor.id == 1 && record == Customer && slug == "customer_check"

  class Scope
    def initialize(context, relation)
      @context, @relation = context, relation
    end
    def resolve = @relation.where(account_id: @context.tenant.id)
  end
end

class PunditCustomerAdmin < RailsAiAdmin::Resource
  model "Customer"
  key :pundit_customers
  policy "ScopedAdminCustomerPolicy"
  title :name
  fields do
    id :id
    text :name, searchable: :prefix, sortable: true
  end
end

class ScopeLessPolicy
  def initialize(context, record); end
  def index? = true
end
class ScopeLessAdmin < PunditCustomerAdmin
  model "Customer"
  key :scope_less_customers
  policy "ScopeLessPolicy"
end
class InheritedScopePolicy < ScopedAdminCustomerPolicy
end
class InheritedScopeAdmin < PunditCustomerAdmin
  policy "InheritedScopePolicy"
end

class PunditAdapterTest < Minitest::Test
  include DatabaseHelpers
  def setup
    reset_database
    @adapter = RailsAiAdmin::Authorization::PunditAdapter.new
  end

  def test_action_and_scope_use_explicit_resource_policy
    scoped = @adapter.scope(context: context, resource: PunditCustomerAdmin, relation: Customer.all)
    assert_equal [ @customer.id ], scoped.pluck(:id)
    assert @adapter.allowed?(context: context, action: :update, resource: PunditCustomerAdmin, record: @customer)
    assert @adapter.allowed?(context: context, action: :create, resource: PunditCustomerAdmin)
    refute @adapter.allowed?(context: context(actor: 2), action: :update, resource: PunditCustomerAdmin, record: @customer)
    refute @adapter.allowed?(context: context, action: :show, resource: PunditCustomerAdmin, record: @other)
    refute @adapter.allowed?(context: context, action: :unknown, resource: PunditCustomerAdmin)
  end

  def test_missing_policy_never_falls_back_to_model_policy
    assert_empty @adapter.scope(context: context, resource: TestResource, relation: Customer.all)
    refute @adapter.allowed?(context: context, action: :index, resource: TestResource)
    assert_empty @adapter.fields(context: context, resource: TestResource, action: :read)
    refute @adapter.select_records?(context: context, resource: TestResource)
    refute @adapter.select_records?(context: context, resource: PunditCustomerAdmin)
  end

  def test_field_capabilities_are_separate_and_default_to_empty
    assert_equal %i[id name], @adapter.fields(context: context, resource: PunditCustomerAdmin, action: :read, record: @customer)
    assert_equal [ :name ], @adapter.fields(context: context, resource: PunditCustomerAdmin, action: :search)
    assert_empty @adapter.fields(context: context, resource: PunditCustomerAdmin, action: :sort)
    assert_empty @adapter.fields(context: context(actor: 2), resource: PunditCustomerAdmin, action: :write, record: @customer)
    assert_empty @adapter.fields(context: context, resource: PunditCustomerAdmin, action: :export)
  end
  def test_scope_never_inherits_an_unrelated_object_constant
    previous = Object.const_get(:Scope, false) if Object.const_defined?(:Scope, false)
    Object.send(:remove_const, :Scope) if previous
    trap = Class.new do
      def initialize(context, relation)
        @relation = relation
      end
      def resolve = @relation
    end
    Object.const_set(:Scope, trap)
    assert_empty @adapter.scope(context: context, resource: ScopeLessAdmin, relation: Customer.all)
  ensure
    Object.send(:remove_const, :Scope) if Object.const_defined?(:Scope, false)
    Object.const_set(:Scope, previous) if previous
  end

  def test_scope_may_be_explicitly_inherited_from_a_parent_policy
    assert_equal [ @customer.id ], @adapter.scope(context: context, resource: InheritedScopeAdmin, relation: Customer.all).pluck(:id)
  end
  def test_optional_presentation_policy_is_additive_and_receives_the_view
    assert_nil @adapter.presentation_fields(context: context, resource: PunditCustomerAdmin, view: :edit, record: @customer)
    assert_empty @adapter.presentation_fields(context: context, resource: TestResource, view: :edit)
    policy = ScopedAdminCustomerPolicy.new(context, @customer)
    policy.define_singleton_method(:presentation_fields) { |view| view == :edit ? [ :name ] : [] }
    ScopedAdminCustomerPolicy.stub(:new, policy) do
      assert_equal [ :name ], @adapter.presentation_fields(context: context, resource: PunditCustomerAdmin, view: :edit, record: @customer)
      assert_empty @adapter.presentation_fields(context: context, resource: PunditCustomerAdmin, view: :index, record: @customer)
      policy.singleton_class.send(:private, :presentation_fields)
      assert_raises(RailsAiAdmin::ConfigurationError) { @adapter.presentation_fields(context: context, resource: PunditCustomerAdmin, view: :edit, record: @customer) }
    end
  end

  def test_report_sharing_uses_the_current_resource_policy
    with_pundit_resources do
      options = { resource: PunditCustomerAdmin, name: "Customer count", ast: { "kind" => "metric" }, shared: true, pinned: false }
      report = RailsAiAdmin::Presentation::SavedQueries.save!(context: context, **options)
      assert report.reload.shared?
      assert_raises(RailsAiAdmin::AccessDenied) do
        RailsAiAdmin::Presentation::SavedQueries.save!(context: context(actor: 2), **options)
      end
    end
  end

  def test_recipe_checks_the_slug_for_both_owner_and_principal
    with_pundit_resources do
      options = { owner: context, principal: context, slug: "customer_check", resource: :pundit_customers,
        name: "Check customers", instructions: "Review customer count", plan: { template: "order_monitor" } }
      recipe = RailsAiAdmin::Recipes.configure!(**options)
      assert recipe.persisted?
      assert_raises(RailsAiAdmin::AccessDenied) { RailsAiAdmin::Recipes.configure!(**options, slug: "other_check") }
      assert_raises(RailsAiAdmin::AccessDenied) { RailsAiAdmin::Recipes.configure!(**options, principal: context(actor: 2)) }
      assert_equal context.actor_ref, recipe.reload.principal_ref
    end
  end

  def test_optional_workflow_grants_require_explicit_public_true_predicates
    [ TestResource, ScopeLessAdmin ].each do |resource|
      refute @adapter.share_reports?(context: context, resource: resource)
      refute @adapter.run_recipe?(context: context, resource: resource, slug: "customer_check")
    end
    policy = ScopedAdminCustomerPolicy.new(context, Customer)
    ScopedAdminCustomerPolicy.stub(:new, policy) do
      policy.define_singleton_method(:share_reports?) { "allowed" }
      policy.define_singleton_method(:run_recipe?) { |_slug| raise Pundit::NotAuthorizedError }
      refute @adapter.share_reports?(context: context, resource: PunditCustomerAdmin)
      refute @adapter.run_recipe?(context: context, resource: PunditCustomerAdmin, slug: "customer_check")
      policy.singleton_class.send(:private, :share_reports?, :run_recipe?)
      refute @adapter.share_reports?(context: context, resource: PunditCustomerAdmin)
      refute @adapter.run_recipe?(context: context, resource: PunditCustomerAdmin, slug: "customer_check")
    end
  end

  # [adapter method, its arguments, the policy predicate and what it receives]
  def workflow_grants
    op = { operation: :award }
    record = { record: @customer }
    [ [ :select_records?, {}, :select_records?, [] ], [ :export_records?, {}, :export_records?, [] ], [ :import_records?, {}, :import_records?, [] ],
      [ :view_audit_log?, {}, :view_audit_log?, [] ], [ :view_history?, record, :view_history?, [] ], [ :assistant?, {}, :assistant?, [] ],
      [ :run_quality_rule?, { rule: :duplicates }, :run_quality_rule?, [ :duplicates ] ],
      [ :cancel_operation?, op, :cancel_operation?, [ :award ] ], [ :read_operation_receipt?, op.merge(record), :read_operation_receipt?, [ :award ] ],
      [ :approve_operation?, op.merge(record, proposed_by_actor_ref: "person:2"), :approve_operation?, [ :award, "person:2" ] ],
      [ :undo_operation?, op.merge(record), :undo_operation?, [ :award ] ],
      [ :deliver_work?, op.merge(record, work_kind: :mail), :deliver_operation_work?, [ :award, "mail" ] ],
      [ :change_association?, record.merge(field: :tags, action: :attach, target_id: "7"), :change_association?, [ :tags, :attach, "7" ] ] ]
  end

  def test_each_workflow_grant_follows_exactly_one_public_predicate
    bare = Class.new(ScopedAdminCustomerPolicy) { undef_method :assistant?, :share_reports?, :run_recipe? }
    workflow_grants.each do |method, options, predicate, expected|
      call = ->(resource = PunditCustomerAdmin) { @adapter.public_send(method, context: context, resource: resource, **options) }
      refute call.call(TestResource), "#{method} without a mapped policy"
      { true => true, "yes" => false, nil => false, false => false }.each do |answer, granted|
        received = nil
        policy = bare.new(context, @customer)
        refute ScopedAdminCustomerPolicy.stub(:new, policy) { call.call }, "#{method} without #{predicate}"
        policy.define_singleton_method(predicate) { |*arguments| received = arguments; answer }
        result = ScopedAdminCustomerPolicy.stub(:new, policy) { call.call }
        assert_equal granted, result == true, "#{method} when #{predicate} returns #{answer.inspect}"
        assert_equal expected, received, method
      end
      failing = bare.new(context, @customer)
      failing.define_singleton_method(predicate) { |*| raise "private detail" }
      error = assert_raises(RailsAiAdmin::ConfigurationError, method.to_s) { ScopedAdminCustomerPolicy.stub(:new, failing) { call.call } }
      refute_includes error.message, "private detail"
    end
  end

  def test_operation_fields_named_scopes_and_the_task_inbox_follow_the_policy
    policy = ScopedAdminCustomerPolicy.new(context, @customer)
    with_pundit_resources do
      ScopedAdminCustomerPolicy.stub(:new, policy) do
        assert_empty @adapter.operation_fields(context: context, resource: PunditCustomerAdmin, operation: :award)
        assert_empty @adapter.named_scopes(context: context, resource: PunditCustomerAdmin)
        refute @adapter.view_tasks?(context: context)
        policy.define_singleton_method(:permitted_operation_fields) { |operation| operation == :award ? [ :amount ] : [] }
        policy.define_singleton_method(:permitted_named_scopes) { [ :active ] }
        policy.define_singleton_method(:view_tasks?) { true }
        assert_equal [ :amount ], @adapter.operation_fields(context: context, resource: PunditCustomerAdmin, operation: :award)
        assert_empty @adapter.operation_fields(context: context, resource: PunditCustomerAdmin, operation: :other)
        assert_equal [ :active ], @adapter.named_scopes(context: context, resource: PunditCustomerAdmin)
        assert @adapter.view_tasks?(context: context)
      end
      assert_empty @adapter.operation_fields(context: context, resource: TestResource, operation: :award)
      assert_empty @adapter.named_scopes(context: context, resource: TestResource)
    end
  end

  def test_mapping_diagnostics_do_not_grant_access
    assert @adapter.configured?(PunditCustomerAdmin)
    assert @adapter.configured?(InheritedScopeAdmin)
    refute @adapter.configured?(ScopeLessAdmin)
    refute @adapter.configured?(TestResource)
  end

  def test_object_predicates_and_truthy_non_booleans_never_grant_access
    operation_resource = Class.new(RailsAiAdmin::Resource) do
      model "Customer"
      key :pundit_ops
      policy "ScopedAdminCustomerPolicy"
      title :name
      fields do
        id :id
        text :name
      end
      operation :present, handler: "ReviewContractOperation"
    end
    refute @adapter.allowed?(context: context, action: :present, resource: operation_resource, record: @customer)

    truthy_policy = Class.new(ScopedAdminCustomerPolicy) do
      def index? = "not a boolean"
    end
    policy_name = "TruthyReturnTestPolicy"
    Object.const_set(policy_name, truthy_policy)
    truthy_resource = Class.new(RailsAiAdmin::Resource) do
      model "Customer"
      key :truthy_customers
      policy policy_name
      title :name
      fields do
        id :id
        text :name
      end
    end
    refute @adapter.allowed?(context: context, action: :index, resource: truthy_resource)
  ensure
    Object.send(:remove_const, policy_name) if policy_name && Object.const_defined?(policy_name, false)
  end

  private

  def with_pundit_resources(&block)
    config = RailsAiAdmin::Configuration.new
    config.authorization_adapter = "RailsAiAdmin::Authorization::PunditAdapter"
    registry = RailsAiAdmin::Registry.new([ "PunditCustomerAdmin" ])
    RailsAiAdmin.stub(:configuration, config) { RailsAiAdmin.stub(:registry, registry, &block) }
  end
end
