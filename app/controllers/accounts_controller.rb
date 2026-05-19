class AccountsController < ApplicationController
  allow_unauthenticated_access only: :delete

  def show
  end

  def delete
  end

  def destroy
    current_user.destroy
    cookies.delete(:pingrb_session_id)
    redirect_to new_session_path, notice: "Account deleted.", status: :see_other
  end
end
