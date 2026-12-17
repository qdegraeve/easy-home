# Be sure to restart your server when you modify this file.

# Configure parameters to be partially matched (e.g. passw matches password) and filtered from the log file.
# Use this to limit dissemination of sensitive information.
# See the ActiveSupport::ParameterFilter documentation for supported notations and behaviors.
Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :_key, :crypt, :salt, :certificate, :otp, :ssn, :cvv, :cvc,
  "household_info.value", # a code, a password (Infos pratiques)
  # What is typed to find an address goes to Google, never to the log (ADR 0030). Exact keys: ":q" would also filter
  # "quantity". The session token of the search is not a secret but links the requests of one search together.
  /\Aq\z/,
  /\Asession\z/
]
