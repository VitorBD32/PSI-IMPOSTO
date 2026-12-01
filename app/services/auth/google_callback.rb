module Auth
  class GoogleCallback
    Result = Data.define(:status, :user, :signup)

    def self.call(auth, current_user: nil)
      new(auth, current_user: current_user).call
    end

    def initialize(auth, current_user: nil)
      @auth = auth
      @current_user = current_user
    end

    def call
      return Result.new(status: :invalid, user: nil, signup: nil) unless usable?

      existing_by_uid = User.find_by(google_uid: uid)
      return Result.new(status: :known, user: existing_by_uid, signup: nil) if existing_by_uid

      existing_by_email = User.find_by(email: email)
      if existing_by_email
        if existing_by_email.google_uid.blank?
          verified_owner = (@current_user&.id == existing_by_email.id)
          existing_by_email.link_google!(uid, verified_owner: verified_owner)
          status = verified_owner ? :linked_keeping_password : :linked_reset_password
          Result.new(status: status, user: existing_by_email, signup: nil)
        else
          Result.new(status: :conflict, user: nil, signup: nil)
        end
      else
        Result.new(status: :new, user: nil, signup: signup_payload)
      end
    end

    private
      def usable?
        @auth.respond_to?(:uid) && uid.present? && email.match?(URI::MailTo::EMAIL_REGEXP) && verified_email?
      end

      def verified_email?
        raw = @auth.dig("extra", "raw_info", "email_verified")
        raw = @auth.info&.email_verified if raw.nil? && @auth.respond_to?(:info)
        ActiveModel::Type::Boolean.new.cast(raw)
      end

      def uid
        @auth&.uid.to_s.first(255)
      end

      def email
        value = @auth.respond_to?(:info) ? @auth.info&.email : nil
        value.to_s.strip.downcase
      end

      def signup_payload
        {
          "uid" => uid,
          "email" => email,
          "name" => safe_name,
          "issued_at" => Time.current.to_i
        }
      end

      def safe_name
        value = @auth.respond_to?(:info) ? @auth.info&.name : nil
        cleaned = value.to_s.gsub(/[[:cntrl:]]/, "").strip
        cleaned = email.split("@").first if cleaned.blank?
        cleaned.first(120)
      end
  end
end
