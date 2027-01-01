class SessionsController < ApplicationController
  def create
    if authenticate(session_params[:password])
      forwarding_url = session.delete(:forwarding_url)
      Rails.logger.info "[AUTH] forwarding_url=#{forwarding_url.inspect} session_keys=#{session.keys.inspect}"
      redirect_to safe_forwarding_url(forwarding_url) || dashboard_path,
                  notice: "Logged in."
    else
      flash.now[:alert] = "Invalid password."
      render :new, status: :unprocessable_content
    end
  end

  def destroy
    session.delete(:logged_in)
    session.delete(:remember_digest)
    session.delete(:forwarding_url)
    reset_session
    redirect_to root_path, status: :see_other, notice: "Logged out."
  end

  private

  def session_params
    params.require(:session).permit(:password, :forwarding_url)
  end

  def safe_forwarding_url(url)
    return nil if url.blank?

    uri = URI.parse(url)
    return url if uri.relative? && url.start_with?("/") && !url.start_with?("//")

    if uri.host == request.host && (uri.port.nil? || uri.port == request.port)
      url
    end
  rescue URI::InvalidURIError
    nil
  end
end
