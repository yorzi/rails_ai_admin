# frozen_string_literal: true

class AddAccessModeToRailsAiAdminTokens < ActiveRecord::Migration[7.0]
  def up
    # Existing tokens and tokens issued by the previous application version can propose reviews.
    add_column :rails_ai_admin_access_tokens, :access_mode, :string, null: false, default: "propose"
  end

  def down
    execute <<~SQL
      UPDATE rails_ai_admin_access_tokens SET revoked_at = CURRENT_TIMESTAMP
      WHERE access_mode = 'read' AND revoked_at IS NULL
    SQL
    remove_column :rails_ai_admin_access_tokens, :access_mode
  end
end
