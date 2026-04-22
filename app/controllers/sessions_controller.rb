# Kontroler logowania / wylogowania.
# Autentykacja przez API helpdesk — nie mamy lokalnych haseł.
# Po zalogowaniu tworzymy sesję Rails (cookie, 7 dni).
class SessionsController < ApplicationController
  skip_before_action :require_login, only: [:new, :create]

  # GET /login
  def new
    redirect_to conversations_path if logged_in?
  end

  # POST /login
  def create
    result = Auth::HelpdeskAuthenticator.new(
      params[:email],
      params[:password]
    ).authenticate

    if result.success?
      session[:user_id] = result.user.id
      redirect_to conversations_path, notice: "Zalogowano pomyślnie."
    else
      flash.now[:alert] = result.error
      render :new, status: :unprocessable_entity
    end
  end

  # DELETE /logout
  def destroy
    session.delete(:user_id)
    redirect_to login_path, notice: "Wylogowano."
  end
end
