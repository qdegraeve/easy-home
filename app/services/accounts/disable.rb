module Accounts
  # Disables an account from the admin panel (ADR 0025): it can no longer sign in, its sessions end (and its phones
  # with them, so it receives nothing), and its address stays taken. Its places in the households stay. An admin does
  # not disable their own account.
  class Disable
    include Dry::Monads[:result]

    def call(user:, by:)
      return Failure[:self, user] if user == by

      user.transaction do
        user.update!(disabled_at: Time.current)
        user.sessions.destroy_all
      end
      Success(user)
    end
  end
end
