require 'rails_helper'

RSpec.describe "Sessions", type: :request do
  around(:each) do |example|
    original_admin_password = Rails.application.config.x.admin_password
    Rails.application.config.x.admin_password = 'password'
    example.run
  ensure
    Rails.application.config.x.admin_password = original_admin_password
  end

  describe "handling unauthorized users" do
    it "redirects someone who has not yet logged in" do
      get new_genre_path
      expect(response).to have_http_status(:redirect)
      post genres_path
      expect(response).to have_http_status(:redirect)
      get new_work_path
      expect(response).to have_http_status(:redirect)
      get edit_work_path({ :id => 1 })
      expect(response).to have_http_status(:redirect)
    end
  end

  describe "POST /create" do
    it "raises when no admin password is configured" do
      Rails.application.config.x.admin_password = nil
      expect {
        post sessions_create_path, params: { session: { password: "password" } }
      }.to raise_error(RuntimeError, /System password not set/)
    end

    it "returns http success" do
      post sessions_create_path, params: {
        session: { password: "password",
                 forwarding_url: "/genres/edit" }
      }
      expect(response).to have_http_status(:redirect)
      expect(session[:logged_in]).to_not be nil
      expect(session[:remember_digest]).to_not be nil
    end

    it "login with invalid information" do
      post sessions_create_path, params: { session: { email: "", password: "" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(flash.empty?).to be false
    end

    it "login with valid information redirects to forwarding_url once, then logs out" do
      get new_genre_path
      expect(response).to redirect_to(sessions_new_path)
      expect(session[:forwarding_url]).to eq(new_genre_url)

      follow_redirect!
      expect(response.body).to match(/Log In/)

      post sessions_create_path, params: {
        session: { password: 'password' }
      }
      expect(session[:logged_in]).to_not be nil
      expect(session[:remember_digest]).to_not be nil
      expect(session[:forwarding_url]).to be nil
      expect(response).to redirect_to(new_genre_url)

      get sessions_destroy_path
      expect(session[:remember_digest]).to be nil
      expect(response).to have_http_status(:redirect)
    end
  end

  describe "GET /destroy" do
    it "returns http redirect" do
      get sessions_destroy_path
      expect(session[:remember_digest]).to be nil
      expect(response).to have_http_status(:redirect)
    end
  end
end
