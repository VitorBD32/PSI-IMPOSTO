module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_authentication
    helper_method :current_user
  end

  def current_user
    return @current_user if defined?(@current_user)

    @current_user = authenticated_user
  end

  def require_authentication
    return if current_user

    session[:return_to] = request.fullpath if request.get? || request.head?
    redirect_to login_path, alert: "Entre para ver os dados da sua conta."
  end

  def begin_session(user)
    destination = url_from(session[:return_to].to_s) || root_path
    reset_session
    session[:user_id] = user.id
    session[:session_token] = user.session_token
    destination
  end

  private
    def authenticated_user
      user = User.find_by(id: session[:user_id])
      return if user.nil? || user.session_token.blank?

      token = session[:session_token].to_s
      return if token.bytesize != user.session_token.bytesize
      return unless ActiveSupport::SecurityUtils.secure_compare(token, user.session_token)

      user
    end
end
