# The day a task was done, from "Fait hier" or "Un autre jour" (params[:done_on], ISO 8601): nil when not given, today
# then; an unreadable one is refused before anything is done (invalid_done_on?).
module DoneOnParam
  extend ActiveSupport::Concern

  private

  def done_on
    return if params[:done_on].blank?

    Date.iso8601(params[:done_on].to_s)
  rescue Date::Error
    nil
  end

  def invalid_done_on?
    params[:done_on].present? && done_on.nil?
  end
end
