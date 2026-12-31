module SessionsHelper
  attr_accessor :remember_token

  # Returns true if the user is logged in, false otherwise.
  def logged_in?
    !session[:logged_in].nil?
  end

  def new_token
    SecureRandom.urlsafe_base64
  end

  def digest(string)
    cost = ActiveModel::SecurePassword.min_cost ? BCrypt::Engine::MIN_COST :
                                                  BCrypt::Engine.cost   
    BCrypt::Password.create(string, cost: cost)
  end

  def remember
    self.remember_token = new_token
    session[:remember_digest] = digest(remember_token)
  end

  def log_in(options = {})
    options[:forwarding_url] ||= root_path
  end

  def log_out
    session.delete(:logged_in)
    session.delete(:remember_digest)
  end

  # Stores the URL the user is trying to access.
  def store_location
    session[:forwarding_url] = request.url if request.get?
  end

  def authenticate(password, expected_password: admin_password)
    raise RuntimeError, "System password not set" if expected_password.nil?
    if ActiveSupport::SecurityUtils.secure_compare(password.to_s, expected_password.to_s)
      session[:logged_in] = true
      remember
      true
    else
      false
    end
  end

  def get_sort_key
    session[:sort_key] ||= :composed_in
  end

  def get_scope
    session[:scope] ||= :recorded
  end

  private

  def admin_password
    Rails.application.config.x.admin_password
  end
end
