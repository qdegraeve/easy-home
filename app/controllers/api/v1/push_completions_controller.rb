module Api
  module V1
    # The "Fait" button of a reminder (ADR 0021), called by the app in the background, possibly closed: no session, no
    # cookie, hence no CSRF. The token of the notification says who does which occurrence; the right to do it is
    # checked again now (a guest whose access ended, a member removed), and doing it twice changes nothing.
    class PushCompletionsController < ActionController::API
      rate_limit(
        to: 20,
        within: 3.minutes,
        with: -> { render json: { status: "rate_limited" }, status: :too_many_requests }
      )

      def create
        occurrence, user = TaskOccurrence.from_completion_token(params[:token])
        return render(json: { status: "expired" }, status: :gone) unless occurrence

        # "Today" is the day of the household of the task (ADR 0033), for the right to do it as for the completion.
        Time.use_zone(occurrence.task.household.time_zone) { complete(occurrence, user) }
      end

      private

      def complete(occurrence, user)
        return render(json: { status: "forbidden" }, status: :forbidden) unless allowed?(user, occurrence)

        result = Tasks::Complete.new.call(occurrence:, user:, source: :notification)
        return render(json: { status: "done" }) if result.success?

        done = done_today(occurrence.task)
        return render(json: { status: "already_done", by: done.completed_by&.name }.compact) if done

        # No longer to do at all: missed, task stopped.
        render json: { status: "closed" }, status: :conflict
      end

      # Not a disabled account (ADR 0025): its phones were signed out, an old notification may remain.
      def allowed?(user, occurrence)
        !user.disabled? && TaskOccurrencePolicy.new(user, occurrence).complete?
      end

      # Done in between, by someone (their name) or by the rain (no name).
      def done_today(task)
        task.occurrences.done.where(completed_at: Time.zone.today.all_day).includes(:completed_by).first
      end
    end
  end
end
