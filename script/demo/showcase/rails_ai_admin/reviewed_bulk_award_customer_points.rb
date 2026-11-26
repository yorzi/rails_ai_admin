# frozen_string_literal: true

# The queued bulk award, labelled for the two-person review recipes propose.
class ReviewedBulkAwardCustomerPoints < RailsAiAdmin::Operation
  description "Request reviewed awards for selected customers"
  lease_duration 5
  execution_window 120
  max_duration 1
  input { integer :amount, required: true, nullable: false }
  def preflight(context, customer, input) = AwardCustomerPoints.new.preflight(context, customer, input)
  def perform(context, customer, input) = AwardCustomerPoints.new.perform(context, customer, input)
end
