# frozen_string_literal: true

# The same award as AwardCustomerPoints, labelled for the two-person review.
class ReviewedAwardCustomerPoints < RailsAiAdmin::Operation
  description "Request a reviewed points award"
  input { integer :amount, required: true, nullable: false }
  def preflight(context, customer, input) = AwardCustomerPoints.new.preflight(context, customer, input)
  def perform(context, customer, input) = AwardCustomerPoints.new.perform(context, customer, input)
end
