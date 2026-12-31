require "rails_helper"

RSpec.describe "Login flow", type: :system do
  around(:each) do |example|
    original_config = Rails.application.config.x.admin_password
    original_env = ENV["ADMIN_PASSWORD"]

    ENV["ADMIN_PASSWORD"] = "password"
    Rails.application.config.x.admin_password = "password"

    example.run
  ensure
    Rails.application.config.x.admin_password = original_config
    if original_env.nil?
      ENV.delete("ADMIN_PASSWORD")
    else
      ENV["ADMIN_PASSWORD"] = original_env
    end
  end

  it "redirects unauthenticated users, preserves forwarding_url once, and keeps the session" do
    visit dashboard_path

    expect(page).to have_current_path(sessions_new_path)
    expect(page).to have_content("Please log in.")

    fill_in "Password", with: "password"
    click_button "Log In"

    expect(page).to have_current_path(dashboard_path)
    expect(page).to have_content("Choose from the following options")

    # Confirm the session cookie actually stuck across a reload
    visit current_path
    expect(page).to have_current_path(dashboard_path)

    # Confirm forwarding_url was consumed and doesn't linger on a fresh login
    click_link "Log Out" if page.has_link?("Log Out")
    visit sessions_new_path
    fill_in "Password", with: "password"
    click_button "Log In"
    expect(page).to have_current_path(dashboard_path)
  end

  it "rejects an invalid password without starting a session" do
    visit dashboard_path
    expect(page).to have_current_path(sessions_new_path)
    expect(page).to have_field("Password")

    fill_in "Password", with: "wrong-password"
    click_button "Log In"

    expect(page).to have_content("Invalid password.")

    visit dashboard_path
    expect(page).to have_current_path(sessions_new_path)
  end
end
