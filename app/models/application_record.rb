class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  before_create :assign_uuid_v7

  private
    def assign_uuid_v7
      return unless has_attribute?(:id) && id.blank?

      self.id = SecureRandom.uuid_v7
    end
end
